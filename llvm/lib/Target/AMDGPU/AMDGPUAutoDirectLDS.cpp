//===- AMDGPUAutoDirectLDS.cpp - Safe staged-to-direct LDS fusion ---------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//

#include "AMDGPU.h"
#include "AMDGPUDirectLDSLayout.h"
#include "AMDGPUDirectLDSProfitability.h"
#include "AMDGPUSubtarget.h"
#include "AMDGPUTargetMachine.h"
#include "GCNSubtarget.h"
#include "Utils/AMDGPUBaseInfo.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/ADT/SmallPtrSet.h"
#include "llvm/ADT/SmallVector.h"
#include "llvm/Analysis/AliasAnalysis.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/PostDominators.h"
#include "llvm/Analysis/ScalarEvolution.h"
#include "llvm/Analysis/ScalarEvolutionExpressions.h"
#include "llvm/Analysis/UniformityAnalysis.h"
#include "llvm/Analysis/ValueTracking.h"
#include "llvm/IR/CFG.h"
#include "llvm/IR/ConstantRange.h"
#include "llvm/IR/Constants.h"
#include "llvm/IR/DerivedTypes.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/Function.h"
#include "llvm/IR/GetElementPtrTypeIterator.h"
#include "llvm/IR/IRBuilder.h"
#include "llvm/IR/InstIterator.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/IntrinsicInst.h"
#include "llvm/IR/IntrinsicsAMDGPU.h"
#include "llvm/IR/LegacyPassManager.h"
#include "llvm/IR/Module.h"
#include "llvm/IR/PatternMatch.h"
#include "llvm/InitializePasses.h"
#include "llvm/Pass.h"
#include "llvm/Support/CommandLine.h"
#include "llvm/Support/Debug.h"
#include <array>

using namespace llvm;
using namespace llvm::AMDGPU;
using namespace llvm::PatternMatch;

#define DEBUG_TYPE "amdgpu-auto-direct-lds"

static cl::opt<bool> DirectLDSDiagnostic(
    "amdgpu-direct-lds-cfg-v2-diagnostic", cl::Hidden, cl::init(false),
    cl::desc("Report diagnostic-only multi-wave direct LDS candidates"));

static cl::opt<bool> DirectLDSCFGV2Atomic(
    "amdgpu-direct-lds-cfg-v2-atomic", cl::Hidden, cl::init(false),
    cl::desc("Enable experimental atomic cfg_v2 direct LDS lowering"));

static cl::opt<bool> DirectLDSCFGV2AllowUnknownCost(
    "amdgpu-direct-lds-cfg-v2-allow-unknown-cost", cl::Hidden, cl::init(false),
    cl::desc("Explicitly experiment with an otherwise legal cfg_v2 plan of "
             "unknown cost"));

namespace {

class AMDGPUAutoDirectLDSLegacy : public FunctionPass {
public:
  static char ID;
  explicit AMDGPUAutoDirectLDSLegacy(const AMDGPUTargetMachine &TM)
      : FunctionPass(ID), TM(TM) {}
  bool runOnFunction(Function &F) override;
  void getAnalysisUsage(AnalysisUsage &AU) const override {
    AU.addRequired<LoopInfoWrapperPass>();
    AU.addRequired<ScalarEvolutionWrapperPass>();
    AU.addRequired<UniformityInfoWrapperPass>();
    AU.setPreservesCFG();
  }

private:
  const AMDGPUTargetMachine &TM;
};

class AMDGPUCFGV2PublicationLegacy : public FunctionPass {
  const AMDGPUTargetMachine &TM;

public:
  static char ID;
  explicit AMDGPUCFGV2PublicationLegacy(const AMDGPUTargetMachine &TM)
      : FunctionPass(ID), TM(TM) {}
  bool runOnFunction(Function &F) override;
  void getAnalysisUsage(AnalysisUsage &AU) const override {
    AU.addRequired<ScalarEvolutionWrapperPass>();
    AU.addRequired<UniformityInfoWrapperPass>();
    AU.addRequired<AAResultsWrapperPass>();
    AU.setPreservesCFG();
  }
};

struct Candidate {
  BasicBlock *Body = nullptr;
  LoadInst *Producer = nullptr;
  GlobalVariable *LDS = nullptr;
  Value *GlobalBase = nullptr;
  SmallVector<StoreInst *, 4> Stores;
  SmallVector<LoadInst *, 4> Consumers;
  SmallVector<unsigned, 4> Payloads;
  uint64_t TripCount = 0;
  Loop *CandidateLoop = nullptr;
};

static std::optional<int64_t> evalInt(Value *V, unsigned Lane,
                                      Value *Scalar = nullptr,
                                      int64_t ScalarValue = 0) {
  if (V == Scalar)
    return ScalarValue;
  if (auto *C = dyn_cast<ConstantInt>(V))
    return C->getSExtValue();
  if (auto *II = dyn_cast<IntrinsicInst>(V)) {
    if (II->getIntrinsicID() == Intrinsic::amdgcn_workitem_id_x)
      return Lane;
    return std::nullopt;
  }
  auto *I = dyn_cast<Instruction>(V);
  if (!I)
    return std::nullopt;
  if (auto *Cast = dyn_cast<CastInst>(I)) {
    auto X = evalInt(Cast->getOperand(0), Lane, Scalar, ScalarValue);
    if (!X)
      return std::nullopt;
    unsigned Bits = Cast->getType()->getIntegerBitWidth();
    return APInt(Bits, *X, true).getSExtValue();
  }
  if (auto *BO = dyn_cast<BinaryOperator>(I)) {
    auto A = evalInt(BO->getOperand(0), Lane, Scalar, ScalarValue);
    auto B = evalInt(BO->getOperand(1), Lane, Scalar, ScalarValue);
    if (!A || !B)
      return std::nullopt;
    switch (BO->getOpcode()) {
    case Instruction::Add:
      return *A + *B;
    case Instruction::Sub:
      return *A - *B;
    case Instruction::Mul:
      return *A * *B;
    case Instruction::Shl:
      return uint64_t(*A) << *B;
    case Instruction::LShr:
      return uint64_t(*A) >> *B;
    case Instruction::And:
      return uint64_t(*A) & uint64_t(*B);
    case Instruction::Or:
      return uint64_t(*A) | uint64_t(*B);
    default:
      return std::nullopt;
    }
  }
  return std::nullopt;
}

static std::optional<int64_t> evalPointerOffset(Value *Ptr, const Value *Base,
                                                unsigned Lane,
                                                const DataLayout &DL,
                                                Value *Scalar = nullptr,
                                                int64_t ScalarValue = 0) {
  if (Ptr == Base)
    return 0;
  auto *GEP = dyn_cast<GetElementPtrInst>(Ptr);
  if (!GEP)
    return std::nullopt;
  auto Result = evalPointerOffset(GEP->getPointerOperand(), Base, Lane, DL,
                                  Scalar, ScalarValue);
  if (!Result)
    return std::nullopt;
  auto GTI = gep_type_begin(GEP);
  for (Value *Index : GEP->indices()) {
    if (StructType *ST = GTI.getStructTypeOrNull()) {
      auto *CI = dyn_cast<ConstantInt>(Index);
      if (!CI)
        return std::nullopt;
      *Result += DL.getStructLayout(ST)->getElementOffset(CI->getZExtValue());
    } else {
      auto N = evalInt(Index, Lane, Scalar, ScalarValue);
      if (!N)
        return std::nullopt;
      TypeSize Size = DL.getTypeAllocSize(GTI.getIndexedType());
      if (Size.isScalable())
        return std::nullopt;
      *Result += *N * int64_t(Size.getFixedValue());
    }
    ++GTI;
  }
  return Result;
}

struct CFGV2Access {
  Instruction *I = nullptr;
  int64_t RegionBase = 0;
  unsigned Group = 0;
  unsigned Payload = 0;
};

// Derive the base of one four-wave producer region from the access expression.
// The target layout supplies only the lane and payload placement. No absolute
// LDS coordinate is part of this proof.
static bool deriveCFGV2Address(Value *Ptr, const GlobalVariable *LDS,
                               const DataLayout &DL,
                               const DirectLDSLayout &Layout,
                               unsigned WaveCount, int64_t &RegionBase,
                               unsigned &Payload, int64_t &MinOffset,
                               int64_t &MaxOffset, int ExpectedPayload = -1) {
  const uint64_t WaveRegionBytes = Layout.getFootprintBytes();
  for (unsigned P = 0; P != Layout.getPayloadWords(); ++P) {
    if (ExpectedPayload >= 0 && P != unsigned(ExpectedPayload))
      continue;
    std::optional<int64_t> Base;
    int64_t Min = INT64_MAX, Max = INT64_MIN;
    bool Match = true;
    for (unsigned TID = 0; TID != WaveCount * Layout.getWaveSize(); ++TID) {
      auto Actual = evalPointerOffset(Ptr, LDS, TID, DL);
      auto Direct = Layout.getByteOffset(TID % Layout.getWaveSize(), P);
      if (!Actual || !Direct) {
        Match = false;
        break;
      }
      int64_t ThisBase =
          *Actual -
          int64_t(TID / Layout.getWaveSize()) * int64_t(WaveRegionBytes) -
          int64_t(*Direct);
      if (Base && *Base != ThisBase) {
        Match = false;
        break;
      }
      Base = ThisBase;
      Min = std::min(Min, *Actual);
      Max = std::max(Max, *Actual);
    }
    if (Match && Base) {
      RegionBase = *Base;
      Payload = P;
      MinOffset = Min;
      MaxOffset = Max;
      return true;
    }
  }
  return false;
}

static LoadInst *getX4Producer(Value *V, unsigned &Payload) {
  auto *EE = dyn_cast<ExtractElementInst>(V);
  if (!EE)
    return nullptr;
  auto *Index = dyn_cast<ConstantInt>(EE->getIndexOperand());
  auto *LI = dyn_cast<LoadInst>(EE->getVectorOperand());
  if (!Index || !LI || Index->getZExtValue() >= 4)
    return nullptr;
  auto *VT = dyn_cast<FixedVectorType>(LI->getType());
  if (!VT || VT->getNumElements() != 4 ||
      !VT->getElementType()->isIntegerTy(32) ||
      LI->getPointerAddressSpace() != 1)
    return nullptr;
  Payload = Index->getZExtValue();
  return LI;
}

static std::optional<unsigned> getCFGV2AffineStage(LoadInst &, LoadInst &,
                                                   Value *, ScalarEvolution &,
                                                   UniformityInfo &,
                                                   DominatorTree &);

static bool
analyzeCFGV2(Function &F, ScalarEvolution &SE, UniformityInfo &UI,
             DominatorTree &DT, PostDominatorTree &PDT, bool EmitReport,
             SmallVectorImpl<LoadInst *> *AtomicProducers = nullptr,
             SmallVectorImpl<std::string> *RejectionReasons = nullptr) {
  (void)SE;
  const DataLayout &DL = F.getDataLayout();
  StringRef Target = F.getFnAttribute("target-cpu").getValueAsString();
  constexpr unsigned WaveSize = 64;
  auto Layout = DirectLDSLayout::create(Target, WaveSize, 16);
  const auto WorkgroupRange = AMDGPU::getIntegerPairAttribute(
      F, "amdgpu-flat-work-group-size", {0, 0}, true);
  const unsigned Workgroup = WorkgroupRange.second;
  const unsigned WaveCount =
      Workgroup && Workgroup % WaveSize == 0 ? Workgroup / WaveSize : 0;
  const unsigned X4Width = Layout ? Layout->getWidthBytes() : 0;
  const unsigned PayloadCount = Layout ? Layout->getPayloadWords() : 0;
  const unsigned RegionSize = Layout ? Layout->getFootprintBytes() : 0;
  const uint64_t GroupSpan = uint64_t(WaveCount) * RegionSize;

  SmallVector<LoadInst *, 24> Producers;
  SmallVector<CFGV2Access, 96> Stores;
  SmallVector<CFGV2Access, 96> Consumers;
  SmallVector<Instruction *, 8> Barriers;
  SmallVector<Instruction *, 256> Ordered;
  SmallVector<std::string, 8> Reasons;
  DenseMap<const Instruction *, unsigned> Ordinal;
  GlobalVariable *LDS = nullptr;
  unsigned ExtraProducers = 0, ExtraStores = 0, ExtraConsumers = 0;
  unsigned ExtraReads = 0, Aliases = 0, Escapes = 0, UnsupportedFlags = 0;
  bool DivergentBase = false, MalformedCFG = false;
  bool InBounds = true;

  auto AddLDSAccess = [&](Instruction &I, Value *Ptr, bool IsStore) {
    auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Ptr));
    if (!GV) {
      ++Aliases;
      return;
    }
    if (!LDS)
      LDS = GV;
    if (GV != LDS) {
      ++Aliases;
      return;
    }
    if (!IsStore) {
      Consumers.push_back({&I, 0, 0, 0});
      return;
    }
    unsigned SourcePayload;
    LoadInst *Producer =
        getX4Producer(cast<StoreInst>(&I)->getValueOperand(), SourcePayload);
    int64_t Base, Min, Max;
    unsigned Payload;
    if (!Producer || !Layout || WaveCount != 4 ||
        !deriveCFGV2Address(Ptr, LDS, DL, *Layout, WaveCount, Base, Payload,
                            Min, Max, SourcePayload)) {
      ++ExtraStores;
      return;
    }
    TypeSize ObjectSize = DL.getTypeAllocSize(LDS->getValueType());
    if (ObjectSize.isScalable() || Min < 0 ||
        uint64_t(Max) + 4 > ObjectSize.getFixedValue())
      InBounds = false;
    Stores.push_back({&I, Base, 0, Payload});
  };

  for (Instruction &I : instructions(F)) {
    Ordinal[&I] = Ordered.size();
    Ordered.push_back(&I);
    if (auto *II = dyn_cast<IntrinsicInst>(&I))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_s_barrier) {
        Barriers.push_back(&I);
        continue;
      }
    if (auto *LI = dyn_cast<LoadInst>(&I)) {
      if (LI->isVolatile() || LI->isAtomic() ||
          LI->getMetadata(LLVMContext::MD_nontemporal))
        ++UnsupportedFlags;
      if (auto *VT = dyn_cast<FixedVectorType>(LI->getType());
          VT && VT->getNumElements() == 4 &&
          VT->getElementType()->isIntegerTy(32) &&
          LI->getPointerAddressSpace() == 1) {
        Producers.push_back(LI);
        Value *Base = getUnderlyingObject(LI->getPointerOperand());
        if (UI.isDivergentAtDef(Base))
          DivergentBase = true;
        continue;
      }
      if (LI->getPointerAddressSpace() == 3) {
        AddLDSAccess(I, LI->getPointerOperand(), false);
        continue;
      }
      // Kernel argument loads are ABI materialization, not candidate memory.
      if (LI->getPointerAddressSpace() != 4 && LI->mayReadFromMemory())
        ++ExtraReads;
    }
    if (auto *SI = dyn_cast<StoreInst>(&I)) {
      if (SI->isVolatile() || SI->isAtomic() ||
          SI->getMetadata(LLVMContext::MD_nontemporal))
        ++UnsupportedFlags;
      if (SI->getPointerAddressSpace() == 3)
        AddLDSAccess(I, SI->getPointerOperand(), true);
    }
  }

  if (LDS) {
    SmallVector<Value *, 32> Worklist{LDS};
    SmallPtrSet<Value *, 32> Seen;
    while (!Worklist.empty()) {
      Value *V = Worklist.pop_back_val();
      if (!Seen.insert(V).second)
        continue;
      for (User *U : V->users()) {
        if (isa<GetElementPtrInst>(U) || isa<BitCastInst>(U) ||
            isa<AddrSpaceCastInst>(U) || isa<ConstantExpr>(U)) {
          Worklist.push_back(cast<Value>(U));
          continue;
        }
        if (auto *LI = dyn_cast<LoadInst>(U))
          if (LI->getPointerOperand() == V)
            continue;
        if (auto *SI = dyn_cast<StoreInst>(U))
          if (SI->getPointerOperand() == V)
            continue;
        ++Escapes;
      }
    }
  }

  SmallVector<int64_t, 8> StoreBases, ConsumerBases;
  for (const CFGV2Access &A : Stores)
    StoreBases.push_back(A.RegionBase);
  auto Unique = [](SmallVectorImpl<int64_t> &V) {
    llvm::sort(V);
    V.erase(std::unique(V.begin(), V.end()), V.end());
  };
  Unique(StoreBases);
  SmallVector<CFGV2Access, 96> MatchedConsumers;
  for (CFGV2Access &A : Consumers) {
    bool Found = false;
    for (unsigned P = 0; Layout && P != PayloadCount; ++P) {
      int64_t Base, Min, Max;
      unsigned Payload;
      if (!deriveCFGV2Address(cast<LoadInst>(A.I)->getPointerOperand(), LDS, DL,
                              *Layout, WaveCount, Base, Payload, Min, Max, P) ||
          !llvm::is_contained(StoreBases, Base))
        continue;
      if (Found) {
        Found = false;
        break;
      }
      Found = true;
      A.RegionBase = Base;
      A.Payload = Payload;
      TypeSize ObjectSize = DL.getTypeAllocSize(LDS->getValueType());
      if (ObjectSize.isScalable() || Min < 0 ||
          uint64_t(Max) + 4 > ObjectSize.getFixedValue())
        InBounds = false;
    }
    if (!Found)
      ++ExtraConsumers;
    else {
      ConsumerBases.push_back(A.RegionBase);
      MatchedConsumers.push_back(A);
    }
  }
  Consumers = std::move(MatchedConsumers);
  Unique(ConsumerBases);
  const bool EqualRegionBases = StoreBases == ConsumerBases;
  SmallVector<int64_t, 8> RegionBases = StoreBases;
  const unsigned GroupsPerStage = RegionBases.size();
  const int64_t BaseDisplacement =
      RegionBases.empty() ? 0 : RegionBases.front();
  bool RegionProof = EqualRegionBases && !RegionBases.empty() &&
                     (BaseDisplacement & 3) == 0 && GroupSpan != 0 && InBounds;
  for (unsigned G = 0; G != RegionBases.size(); ++G)
    RegionProof &=
        RegionBases[G] == BaseDisplacement + int64_t(uint64_t(G) * GroupSpan);
  auto AssignGroup = [&](CFGV2Access &A) {
    auto It = llvm::lower_bound(RegionBases, A.RegionBase);
    if (It == RegionBases.end() || *It != A.RegionBase) {
      RegionProof = false;
      return;
    }
    A.Group = It - RegionBases.begin();
  };
  for (CFGV2Access &A : Stores)
    AssignGroup(A);
  for (CFGV2Access &A : Consumers)
    AssignGroup(A);

  const unsigned AccessesPerStage = GroupsPerStage * PayloadCount;
  const unsigned StoreStageCount =
      AccessesPerStage && Stores.size() % AccessesPerStage == 0
          ? Stores.size() / AccessesPerStage
          : 0;
  const unsigned ConsumerStageCount =
      AccessesPerStage && Consumers.size() % AccessesPerStage == 0
          ? Consumers.size() / AccessesPerStage
          : 0;
  const unsigned StageCount =
      StoreStageCount == ConsumerStageCount ? StoreStageCount : 0;
  const uint64_t MappingWords =
      uint64_t(GroupsPerStage) * WaveCount * WaveSize * PayloadCount;

  if (!LDS)
    Reasons.push_back("missing-lds-base");
  if (Target != "gfx90a")
    Reasons.push_back("target-not-gfx90a");
  StringRef Features = F.getFnAttribute("target-features").getValueAsString();
  if (Features.contains("+wavefrontsize32"))
    Reasons.push_back("wave-not-64");
  if (Workgroup != 256 || WaveCount != 4)
    Reasons.push_back("workgroup-not-256");
  if (Producers.size() != 24)
    Reasons.push_back("producer-count");
  if (GroupsPerStage != 6 || StageCount != 4)
    Reasons.push_back("stage-or-group-count");
  if (Stores.size() != StageCount * AccessesPerStage)
    Reasons.push_back("store-count");
  if (Consumers.size() != StageCount * AccessesPerStage)
    Reasons.push_back("consumer-count");
  if (Barriers.size() != StageCount * 2)
    Reasons.push_back("barrier-count");
  if (DivergentBase)
    Reasons.push_back("divergent-base");
  if (Aliases || Escapes)
    Reasons.push_back("alias-or-escape");
  if (ExtraProducers || ExtraStores || ExtraConsumers || ExtraReads)
    Reasons.push_back("extra-memory-access");
  if (UnsupportedFlags)
    Reasons.push_back("unsupported-memory-flags");
  if (!RegionProof)
    Reasons.push_back("region-base-mismatch");

  DenseMap<LoadInst *, SmallVector<CFGV2Access, 4>> ProducerStores;
  for (CFGV2Access A : Stores) {
    unsigned P;
    LoadInst *Producer =
        getX4Producer(cast<StoreInst>(A.I)->getValueOperand(), P);
    if (!Producer || P != A.Payload) {
      ++ExtraStores;
      continue;
    }
    ProducerStores[Producer].push_back(A);
  }
  bool ProducerComplete = Producers.size() == 24;
  for (LoadInst *P : Producers) {
    auto It = ProducerStores.find(P);
    if (It == ProducerStores.end() || It->second.size() != PayloadCount) {
      ProducerComplete = false;
      ++ExtraProducers;
      continue;
    }
    BitVector Seen(PayloadCount);
    unsigned G = It->second.front().Group;
    for (const CFGV2Access &A : It->second) {
      if (A.Group != G || A.Payload >= PayloadCount || Seen.test(A.Payload))
        ProducerComplete = false;
      else
        Seen.set(A.Payload);
    }
    ProducerComplete &= Seen.count() == PayloadCount;
  }
  if (!ProducerComplete)
    Reasons.push_back("incomplete-producer-store");

  llvm::sort(Stores, [&](const CFGV2Access &A, const CFGV2Access &B) {
    return Ordinal[A.I] < Ordinal[B.I];
  });
  llvm::sort(Consumers, [&](const CFGV2Access &A, const CFGV2Access &B) {
    return Ordinal[A.I] < Ordinal[B.I];
  });

  bool MappingProof = Layout && ProducerComplete && RegionProof &&
                      GroupsPerStage == 6 && StageCount == 4;
  bool ConsumerComplete = Consumers.size() == StageCount * AccessesPerStage;
  bool BarrierOrderProof = Barriers.size() == StageCount * 2;
  bool FenceProof = BarrierOrderProof;
  bool OverwriteProof = BarrierOrderProof;
  bool CFGProof = F.size() == 1;
  bool ProducerSSAWaitProof = ProducerComplete;
  SmallVector<std::pair<unsigned, unsigned>, 4> LoadPublish;
  SmallVector<std::pair<unsigned, unsigned>, 4> PublishConsume;
  SmallVector<unsigned, 4> StageFirstLoad(StageCount, UINT_MAX);
  SmallVector<unsigned, 4> StageLastStore(StageCount, 0);

  const SyncScope::ID WorkgroupScope =
      F.getContext().getOrInsertSyncScopeID("workgroup");
  auto HasRelease = [&](Instruction *Barrier) {
    auto *FI = dyn_cast_or_null<FenceInst>(Barrier->getPrevNode());
    return FI && FI->getSyncScopeID() == WorkgroupScope &&
           (FI->getOrdering() == AtomicOrdering::Release ||
            FI->getOrdering() == AtomicOrdering::AcquireRelease ||
            FI->getOrdering() == AtomicOrdering::SequentiallyConsistent);
  };
  auto HasAcquire = [&](Instruction *Barrier) {
    auto *FI = dyn_cast_or_null<FenceInst>(Barrier->getNextNode());
    return FI && FI->getSyncScopeID() == WorkgroupScope &&
           (FI->getOrdering() == AtomicOrdering::Acquire ||
            FI->getOrdering() == AtomicOrdering::AcquireRelease ||
            FI->getOrdering() == AtomicOrdering::SequentiallyConsistent);
  };
  for (Instruction *Barrier : Barriers)
    FenceProof &= HasRelease(Barrier) && HasAcquire(Barrier);

  for (unsigned Stage = 0;
       Stage != StageCount && Stores.size() >= (Stage + 1) * AccessesPerStage &&
       Consumers.size() >= (Stage + 1) * AccessesPerStage;
       ++Stage) {
    ArrayRef<CFGV2Access> SS(Stores.data() + Stage * AccessesPerStage,
                             AccessesPerStage);
    ArrayRef<CFGV2Access> CC(Consumers.data() + Stage * AccessesPerStage,
                             AccessesPerStage);
    BitVector StoreKeys(AccessesPerStage), ConsumerKeys(AccessesPerStage);
    unsigned MinLoad = UINT_MAX, MaxLoad = 0, MinStore = UINT_MAX, MaxStore = 0;
    unsigned MinConsumer = UINT_MAX, MaxConsumer = 0;
    for (const CFGV2Access &A : SS) {
      unsigned Key = A.Group * PayloadCount + A.Payload;
      if (Key >= AccessesPerStage || StoreKeys.test(Key))
        MappingProof = false;
      else
        StoreKeys.set(Key);
      unsigned P;
      LoadInst *Prod =
          getX4Producer(cast<StoreInst>(A.I)->getValueOperand(), P);
      if (!Prod) {
        MappingProof = false;
        ProducerSSAWaitProof = false;
        continue;
      }
      MinLoad = std::min(MinLoad, Ordinal[Prod]);
      MaxLoad = std::max(MaxLoad, Ordinal[Prod]);
      MinStore = std::min(MinStore, Ordinal[A.I]);
      MaxStore = std::max(MaxStore, Ordinal[A.I]);
      if (!DT.dominates(Prod, A.I)) {
        CFGProof = false;
        ProducerSSAWaitProof = false;
      }
    }
    for (const CFGV2Access &A : CC) {
      unsigned Key = A.Group * PayloadCount + A.Payload;
      if (Key >= AccessesPerStage || ConsumerKeys.test(Key))
        ConsumerComplete = false;
      else
        ConsumerKeys.set(Key);
      MinConsumer = std::min(MinConsumer, Ordinal[A.I]);
      MaxConsumer = std::max(MaxConsumer, Ordinal[A.I]);
    }
    if (StoreKeys.count() != AccessesPerStage ||
        ConsumerKeys.count() != AccessesPerStage) {
      MappingProof = false;
      ConsumerComplete = false;
    }
    if (BarrierOrderProof) {
      Instruction *PublishBarrier = Barriers[Stage * 2];
      Instruction *ConsumeBarrier = Barriers[Stage * 2 + 1];
      if (!(MaxStore < Ordinal[PublishBarrier] &&
            Ordinal[PublishBarrier] < MinConsumer &&
            MaxConsumer < Ordinal[ConsumeBarrier]))
        BarrierOrderProof = false;
      for (const CFGV2Access &A : SS)
        if (!DT.dominates(A.I, PublishBarrier))
          CFGProof = false;
      for (const CFGV2Access &A : CC)
        if (!PDT.dominates(ConsumeBarrier->getParent(), A.I->getParent()))
          CFGProof = false;
      if (Stage + 1 < StageCount &&
          !(Ordinal[ConsumeBarrier] <
            Ordinal[Stores[(Stage + 1) * AccessesPerStage].I]))
        OverwriteProof = false;
    }
    StageFirstLoad[Stage] = MinLoad;
    StageLastStore[Stage] = MaxStore;
    LoadPublish.push_back({MinStore - MinLoad, MaxStore - MaxLoad});
    PublishConsume.push_back({MinConsumer - MaxStore, MaxConsumer - MinStore});

    SmallVector<DirectLDSWord, 256> ProducerWords, ConsumerWords;
    for (unsigned G = 0; G != GroupsPerStage; ++G) {
      ProducerWords.clear();
      ConsumerWords.clear();
      for (unsigned Lane = 0; Lane != WaveSize; ++Lane)
        for (unsigned P = 0; P != PayloadCount; ++P) {
          uint64_t O = *Layout->getByteOffset(Lane, P);
          ProducerWords.push_back({Lane, P, O});
          ConsumerWords.push_back({Lane, P, O});
        }
      DirectLDSLayoutProof Proof{ProducerWords, ConsumerWords, RegionSize,
                                 false, false};
      if (matchDirectLDSLayout(*Layout, Proof) != DirectLDSLayoutMatch::Match)
        MappingProof = false;
    }
  }

  if (!ConsumerComplete)
    Reasons.push_back("incomplete-or-duplicate-consumer");
  if (!MappingProof)
    Reasons.push_back("layout-or-inverse-mismatch");
  if (!CFGProof) {
    Reasons.push_back("control-flow-gap");
    MalformedCFG = true;
  }
  if (!BarrierOrderProof)
    Reasons.push_back("incomplete-barrier-order");
  if (!FenceProof)
    Reasons.push_back("workgroup-fence-order");
  if (!OverwriteProof)
    Reasons.push_back("early-overwrite");

  bool QueueOrderProof = ProducerComplete && StageCount == 4;
  Value *StageStride = nullptr;
  for (Argument &A : F.args())
    if (A.getType()->isIntegerTy()) {
      if (StageStride)
        StageStride = nullptr;
      else
        StageStride = &A;
    }
  Value *KernargScalar = nullptr;
  bool MultipleKernargScalars = false;
  for (Instruction &I : instructions(F))
    if (auto *LI = dyn_cast<LoadInst>(&I))
      if (LI->getType()->isIntegerTy(32) && LI->getPointerAddressSpace() == 4) {
        if (KernargScalar)
          MultipleKernargScalars = true;
        KernargScalar = LI;
      }
  if (KernargScalar && !MultipleKernargScalars)
    StageStride = KernargScalar;
  DenseMap<LoadInst *, unsigned> ProducerStage;
  SmallVector<unsigned, 4> StageCounts(StageCount, 0);
  if (!StageStride)
    QueueOrderProof = false;
  if (QueueOrderProof) {
    DenseMap<Value *, LoadInst *> References;
    for (LoadInst *P : Producers) {
      Value *Base = getUnderlyingObject(P->getPointerOperand());
      auto [Ref, Inserted] = References.try_emplace(Base, P);
      auto O0 = evalPointerOffset(P->getPointerOperand(), Base, 0, DL,
                                  StageStride, 0);
      auto O1 = evalPointerOffset(P->getPointerOperand(), Base, 0, DL,
                                  StageStride, 1);
      std::optional<unsigned> AffineStage;
      if (!O0 || !O1)
        AffineStage =
            getCFGV2AffineStage(*P, *Ref->second, StageStride, SE, UI, DT);
      if ((!O0 || !O1) && !AffineStage) {
        QueueOrderProof = false;
        break;
      }
      if (O0 && O1 && (*O1 < *O0 || ((*O1 - *O0) % X4Width) != 0)) {
        QueueOrderProof = false;
        break;
      }
      unsigned Stage = AffineStage ? *AffineStage : (*O1 - *O0) / X4Width;
      if (Stage >= StageCount) {
        QueueOrderProof = false;
        break;
      }
      ProducerStage[P] = Stage;
      ++StageCounts[Stage];
    }
    for (unsigned S = 0; S != StageCount; ++S)
      QueueOrderProof &= StageCounts[S] == GroupsPerStage;
  }
  if (QueueOrderProof) {
    for (unsigned S = 0; S != StageCount; ++S) {
      unsigned PublishedStage = UINT_MAX;
      for (unsigned I = S * AccessesPerStage; I != (S + 1) * AccessesPerStage;
           ++I) {
        unsigned P;
        LoadInst *Prod =
            getX4Producer(cast<StoreInst>(Stores[I].I)->getValueOperand(), P);
        auto It = ProducerStage.find(Prod);
        if (It == ProducerStage.end() ||
            (PublishedStage != UINT_MAX && PublishedStage != It->second)) {
          QueueOrderProof = false;
          break;
        }
        PublishedStage = It->second;
      }
      QueueOrderProof &= PublishedStage == S;
    }
  }

  unsigned QueueSlots = 0;
  if (QueueOrderProof) {
    for (unsigned O = 0; O != Ordered.size(); ++O) {
      unsigned Live = 0;
      for (unsigned S = 0; S != StageCount; ++S)
        Live += StageFirstLoad[S] <= O && O <= StageLastStore[S];
      QueueSlots = std::max(QueueSlots, Live);
    }
  }
  const bool QueueDepthProof = QueueOrderProof && QueueSlots == 2;
  if (!QueueOrderProof)
    Reasons.push_back("queue-order");
  if (QueueOrderProof && !QueueDepthProof)
    Reasons.push_back("queue-depth-not-two");

  const bool StoreComplete = StageCount != 0 &&
                             Stores.size() == StageCount * AccessesPerStage &&
                             ExtraStores == 0;
  ConsumerComplete &= StageCount != 0 && ExtraConsumers == 0;
  bool AliasProof = LDS && !Aliases && !Escapes && !ExtraStores &&
                    !ExtraConsumers && !UnsupportedFlags && InBounds;
  bool WaitHazardProof = ProducerSSAWaitProof && BarrierOrderProof &&
                         FenceProof && OverwriteProof && CFGProof;
  bool Candidate = Reasons.empty();
  if (EmitReport) {
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2 {\"function\":\"" << F.getName()
         << "\",\"status\":\"" << (Candidate ? "matched" : "rejected")
         << "\",\"target\":\"" << Target << "\",\"workgroup\":" << Workgroup
         << ",\"wave_count\":" << WaveCount << ",\"x4_width\":" << X4Width
         << ",\"producer_count\":" << Producers.size()
         << ",\"groups_per_stage\":" << GroupsPerStage
         << ",\"stage_count\":" << StageCount
         << ",\"queue_slots\":" << QueueSlots
         << ",\"region_size\":" << RegionSize
         << ",\"base_displacement\":" << BaseDisplacement
         << ",\"producer_complete\":" << (ProducerComplete ? "true" : "false")
         << ",\"store_complete\":" << (StoreComplete ? "true" : "false")
         << ",\"consumer_complete\":" << (ConsumerComplete ? "true" : "false")
         << ",\"mapping_words\":" << (MappingProof ? MappingWords : 0)
         << ",\"mapping_proof\":" << (MappingProof ? "true" : "false")
         << ",\"region_base_proof\":" << (RegionProof ? "true" : "false")
         << ",\"alias_proof\":" << (AliasProof ? "true" : "false")
         << ",\"barrier_order_proof\":"
         << (BarrierOrderProof ? "true" : "false")
         << ",\"workgroup_fence_proof\":" << (FenceProof ? "true" : "false")
         << ",\"producer_ssa_wait_proof\":"
         << (ProducerSSAWaitProof ? "true" : "false")
         << ",\"wait_hazard_proof\":" << (WaitHazardProof ? "true" : "false")
         << ",\"overwrite_proof\":" << (OverwriteProof ? "true" : "false")
         << ",\"queue_order_proof\":" << (QueueOrderProof ? "true" : "false")
         << ",\"queue_depth_proof\":" << (QueueDepthProof ? "true" : "false")
         << ",\"queue_live_intervals\":[";
  for (unsigned I = 0; I != StageCount; ++I) {
    if (I)
      errs() << ',';
    errs() << '[' << StageFirstLoad[I] << ',' << StageLastStore[I] << ']';
  }
  errs() << "]"
         << ",\"extra_producers\":" << ExtraProducers
         << ",\"extra_consumers\":" << ExtraConsumers
         << ",\"extra_stores\":" << ExtraStores
         << ",\"extra_reads\":" << ExtraReads << ",\"aliases\":" << Aliases
         << ",\"escapes\":" << Escapes
         << ",\"unsupported_memory_flags\":" << UnsupportedFlags
         << ",\"control_flow_gaps\":" << (MalformedCFG ? 1 : 0)
         << ",\"load_to_publish_ir_distance\":[";
  for (unsigned I = 0; I != LoadPublish.size(); ++I) {
    if (I)
      errs() << ',';
    errs() << '[' << LoadPublish[I].first << ',' << LoadPublish[I].second
           << ']';
  }
  errs() << "],\"publish_to_consume_ir_distance\":[";
  for (unsigned I = 0; I != PublishConsume.size(); ++I) {
    if (I)
      errs() << ',';
    errs() << '[' << PublishConsume[I].first << ',' << PublishConsume[I].second
           << ']';
  }
  errs() << "],\"transform_ready\":false,\"transform_reason\":"
            "\"resource-256-and-atomic-stage-lowering-not-implemented\","
            "\"reasons\":[";
  for (unsigned I = 0; I != Reasons.size(); ++I) {
    if (I)
      errs() << ',';
    errs() << '\"' << Reasons[I] << '\"';
  }
  errs() << "]}\n";
  }
  if (Candidate && AtomicProducers)
    AtomicProducers->append(Producers.begin(), Producers.end());
  if (!Candidate && RejectionReasons)
    RejectionReasons->append(Reasons.begin(), Reasons.end());
  return Candidate;
}

// A diagnostic-only address split. All expressions use the target's 64-bit
// pointer-index arithmetic. Reassociation is modulo 2^64, not a new no-wrap
// assertion. Only the nonnegative residual and its complete access must fit
// the instruction's unsigned 32-bit operand. Uniform displacement stays wide.
struct CFGV2AddressProof {
  const SCEV *Base;
  const SCEV *Residual;
  uint64_t Min;
  uint64_t Max;
};

static bool isAvailableUniformSCEV(const SCEV *S, LoadInst &P,
                                  UniformityInfo &UI, DominatorTree &DT,
                                  bool RequireUniform = true) {
  if (isa<SCEVConstant>(S))
    return true;
  if (auto *U = dyn_cast<SCEVUnknown>(S)) {
    Value *V = U->getValue();
    if (auto *I = dyn_cast<Instruction>(V))
      if (!DT.dominates(I, &P))
        return false;
    return !RequireUniform || UI.isUniformAtDef(V);
  }
  if (auto *C = dyn_cast<SCEVCastExpr>(S))
    return isAvailableUniformSCEV(C->getOperand(), P, UI, DT, RequireUniform);
  if (isa<SCEVAddExpr, SCEVMulExpr>(S)) {
    for (const SCEV *Op : cast<SCEVNAryExpr>(S)->operands())
      if (!isAvailableUniformSCEV(Op, P, UI, DT, RequireUniform))
        return false;
    return true;
  }
  return false;
}

// Constants belong to the residual. Do not hide a negative or overflowing
// residual in an invented scalar displacement. Distribute only 64-bit adds
// and constant products. In particular, never split a mixed i32 sum through
// a zero/sign extension: its wrap can couple the lane and the stage stride.
static std::pair<const SCEV *, const SCEV *>
splitCFGV2Offset(const SCEV *S, LoadInst &P, ScalarEvolution &SE,
                UniformityInfo &UI, DominatorTree &DT) {
  const SCEV *Zero = SE.getZero(S->getType());
  if (isa<SCEVConstant>(S))
    return {Zero, S};
  if (S->getType()->isIntegerTy(64)) {
    if (auto *Add = dyn_cast<SCEVAddExpr>(S)) {
      SmallVector<SCEVUse, 4> Uniform, Residual;
      for (const SCEV *Op : Add->operands()) {
        auto Parts = splitCFGV2Offset(Op, P, SE, UI, DT);
        Uniform.push_back(Parts.first);
        Residual.push_back(Parts.second);
      }
      return {SE.getAddExpr(Uniform), SE.getAddExpr(Residual)};
    }
    if (auto *Mul = dyn_cast<SCEVMulExpr>(S)) {
      if (Mul->getNumOperands() == 2 && isa<SCEVConstant>(Mul->getOperand(0))) {
        auto Parts = splitCFGV2Offset(Mul->getOperand(1), P, SE, UI, DT);
        return {SE.getMulExpr(Mul->getOperand(0), Parts.first),
                SE.getMulExpr(Mul->getOperand(0), Parts.second)};
      }
    }
  }
  if (isAvailableUniformSCEV(S, P, UI, DT))
    return {S, Zero};
  return {Zero, S};
}

// Workitem x is below the maximum flat workgroup size, even when Clang's
// intrinsic range is the looser architectural bound. Intersect both facts.
static ConstantRange getCFGV2ResidualRange(const SCEV *S, Function &F,
                                           ScalarEvolution &SE) {
  ConstantRange Range = SE.getUnsignedRange(S);
  if (auto *U = dyn_cast<SCEVUnknown>(S)) {
    if (auto *II = dyn_cast<IntrinsicInst>(U->getValue()))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_workitem_id_x) {
        auto Group = AMDGPU::getIntegerPairAttribute(
            F, "amdgpu-flat-work-group-size", {0, 0}, true);
        if (Group.second)
          Range = Range.intersectWith(
              ConstantRange(APInt(32, 0), APInt(32, Group.second)));
      }
    return Range;
  }
  if (auto *C = dyn_cast<SCEVIntegralCastExpr>(S)) {
    ConstantRange Op = getCFGV2ResidualRange(C->getOperand(), F, SE);
    unsigned Bits = S->getType()->getIntegerBitWidth();
    if (isa<SCEVZeroExtendExpr>(S))
      return Range.intersectWith(Op.zeroExtend(Bits));
    if (isa<SCEVSignExtendExpr>(S))
      return Range.intersectWith(Op.signExtend(Bits));
    return Range.intersectWith(Op.truncate(Bits));
  }
  if (isa<SCEVAddExpr, SCEVMulExpr>(S)) {
    auto *N = cast<SCEVNAryExpr>(S);
    ConstantRange Result = getCFGV2ResidualRange(N->getOperand(0), F, SE);
    for (unsigned I = 1; I != N->getNumOperands(); ++I) {
      ConstantRange Op = getCFGV2ResidualRange(N->getOperand(I), F, SE);
      Result = isa<SCEVAddExpr>(S) ? Result.add(Op) : Result.multiply(Op);
    }
    return Range.intersectWith(Result);
  }
  return Range;
}

static std::optional<CFGV2AddressProof>
proveCFGV2Address(LoadInst &P, ScalarEvolution &SE, UniformityInfo &UI,
                 DominatorTree &DT, StringRef &Reason) {
  const DataLayout &DL = P.getDataLayout();
  Value *Ptr = P.getPointerOperand();
  if (P.getPointerAddressSpace() != 1 || DL.getIndexSizeInBits(1) != 64 ||
      DL.isNonIntegralPointerType(Ptr->getType())) {
    Reason = "unsupported-global-address-space";
    return std::nullopt;
  }
  Value *Object = getUnderlyingObject(Ptr);
  // Preserve an explicit dominating scalar stage GEP when it exists. Its
  // displacement can exceed 32 bits. The algebraic split below also handles
  // a canonical combined GEP with no such pointer instruction.
  for (Value *V = Ptr; auto *GEP = dyn_cast<GetElementPtrInst>(V);
       V = GEP->getPointerOperand()) {
    if (UI.isUniformAtDef(GEP) && DT.dominates(GEP, &P)) {
      Object = GEP;
      break;
    }
  }
  if (!Object || !Object->getType()->isPointerTy() ||
      cast<PointerType>(Object->getType())->getAddressSpace() != 1 ||
      !isAvailableUniformSCEV(SE.getSCEV(Object), P, UI, DT)) {
    Reason = "missing-dominating-uniform-global-base";
    return std::nullopt;
  }
  const SCEV *Address = SE.getSCEV(Ptr);
  const SCEV *ObjectS = SE.getSCEV(Object);
  const SCEV *Offset = SE.getMinusSCEV(Address, ObjectS);
  if (isa<SCEVCouldNotCompute>(Offset) || !Offset->getType()->isIntegerTy(64)) {
    Reason = "unknown-global-offset";
    return std::nullopt;
  }
  auto Parts = splitCFGV2Offset(Offset, P, SE, UI, DT);
  const SCEV *Base = SE.getAddExpr(ObjectS, Parts.first);
  const SCEV *Residual = Parts.second;
  const SCEV *Recomposed = SE.getAddExpr(Base, Residual);
  LLVM_DEBUG(dbgs() << "cfg-v2 address: " << *Address << " base: " << *Base
                    << " residual: " << *Residual
                    << " recomposed: " << *Recomposed << '\n');
  if (!isAvailableUniformSCEV(Base, P, UI, DT) ||
      !isAvailableUniformSCEV(Residual, P, UI, DT, false) ||
      !SE.getMinusSCEV(Address, Recomposed)->isZero()) {
    Reason = "unproved-global-address-split";
    return std::nullopt;
  }
  // SCEV ranges describe the actual integer operations, including any wrap.
  // A negative, wrapped, or unbounded residual cannot pass this unsigned gate.
  ConstantRange Range = getCFGV2ResidualRange(Residual, *P.getFunction(), SE);
  if (Range.isEmptySet() || Range.isWrappedSet() ||
      Range.getUnsignedMax().ugt(APInt(64, UINT32_MAX - 15ULL))) {
    Reason = "unproved-i32-global-offset-range";
    return std::nullopt;
  }
  // The original aligned load plus an aligned residual also proves base
  // alignment. Do not add alignment metadata or assume an aligned argument.
  if (P.getAlign() < Align(16) || SE.getMinTrailingZeros(Residual) < 4) {
    Reason = "unproved-global-address-alignment";
    return std::nullopt;
  }
  return CFGV2AddressProof{Base, Residual, Range.getUnsignedMin().getZExtValue(),
                          Range.getUnsignedMax().getZExtValue()};
}

// Address success is only a prerequisite decision. No destination lifetime or
// profitability plan exists here, and this path must never change the module.
static bool validateCFGV2AtomicPrerequisites(Function &F, ScalarEvolution &SE,
                                             UniformityInfo &UI,
                                             DominatorTree &DT,
                                             const GCNSubtarget &ST,
                                             ArrayRef<LoadInst *> Producers) {
  const DataLayout &DL = F.getDataLayout();
  StringRef Reason;
  SmallVector<std::optional<CFGV2AddressProof>, 24> AddressProofs;
  for (LoadInst *P : Producers) {
    StringRef ProducerReason;
    AddressProofs.push_back(proveCFGV2Address(*P, SE, UI, DT, ProducerReason));
    if (Reason.empty() && !ProducerReason.empty())
      Reason = ProducerReason;
  }

  const bool OffsetProof = Reason.empty();
  StringRef ResourceReason;
  Attribute Waves = F.getFnAttribute("amdgpu-waves-per-eu");
  if (!Waves.isStringAttribute())
    ResourceReason = "missing-exact-occupancy-contract";
  if (ResourceReason.empty()) {
    auto Requested = AMDGPU::getIntegerPairAttribute(
        F, "amdgpu-waves-per-eu", {0, 0}, /*OnlyFirstRequired=*/false);
    if (!Requested.first || Requested.first != Requested.second) {
      ResourceReason = "missing-exact-occupancy-contract";
    } else {
      uint64_t StaticLDSBytes = 0;
      SmallPtrSet<GlobalVariable *, 4> Seen;
      for (Instruction &I : instructions(F))
        for (Value *Op : I.operands())
          if (Op->getType()->isPointerTy())
            if (auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Op)))
              if (GV->getAddressSpace() == 3 && Seen.insert(GV).second) {
                TypeSize Size = DL.getTypeAllocSize(GV->getValueType());
                if (Size.isScalable()) {
                  ResourceReason = "unknown-static-lds";
                  break;
                }
                StaticLDSBytes =
                    alignTo(StaticLDSBytes, GV->getAlign().valueOrOne());
                StaticLDSBytes += Size.getFixedValue();
              }
      auto Groups = ST.getFlatWorkGroupSizes(F);
      auto NonRegister =
          ST.getOccupancyWithWorkGroupSizes(StaticLDSBytes, Groups);
      auto Effective =
          ST.getEffectiveWavesPerEU(Requested, Groups, StaticLDSBytes);
      if (ResourceReason.empty() &&
          (Effective != Requested || NonRegister.second < Requested.second))
        ResourceReason = "unproved-nonregister-occupancy";
      if (ResourceReason.empty()) {
        unsigned MaxVGPR = ST.getMaxNumVGPRs(F);
        unsigned MaxSGPR = ST.getMaxNumSGPRs(F);
        auto Budget = ST.computeOccupancy(F, StaticLDSBytes, MaxSGPR, MaxVGPR);
        if (Budget.second < Requested.second)
          ResourceReason = "unproved-register-budget";
      }
    }
  }

  const bool ResourceProof = ResourceReason.empty();
  if (Reason.empty())
    Reason =
        ResourceReason.empty() ? "atomic-plan-not-implemented" : ResourceReason;
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2-ATOMIC {\"function\":\"" << F.getName()
         << "\",\"status\":\"rejected\",\"reason\":\"" << Reason
         << "\",\"offset_proof\":" << (OffsetProof ? "true" : "false")
         << ",\"resource_proof\":" << (ResourceProof ? "true" : "false")
         << ",\"resource_reason\":\"" << ResourceReason
         << "\",\"ir_changed\":false}\n";
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2-ADDRESS {\"function\":\"" << F.getName()
         << "\",\"producer_count\":" << Producers.size() << ",\"proven_count\":"
         << llvm::count_if(AddressProofs,
                           [](const auto &P) { return P.has_value(); })
         << ",\"producers\":[";
  for (unsigned I = 0; I != AddressProofs.size(); ++I) {
    if (I)
      errs() << ',';
    errs() << "{\"index\":" << I << ",\"proved\":";
    if (const auto &P = AddressProofs[I])
      errs() << "true,\"residual_min\":" << P->Min
             << ",\"residual_max\":" << P->Max
             << ",\"complete_max\":" << P->Max + 15;
    else
      errs() << "false";
    errs() << '}';
  }
  errs() << "],\"ir_changed\":false}\n";
  return false;
}

// A plan owns only references to existing IR. The builder validates the whole
// region before returning it. Its const caller reports it before optional
// transactional application at the same proof point.
struct CFGV2PublicationProducer {
  LoadInst *Load;
  CFGV2AddressProof Address;
  std::array<ExtractElementInst *, 4> Extracts;
  std::array<StoreInst *, 4> Stores;
  std::array<LoadInst *, 4> Consumers;
  int64_t GroupBase;
  unsigned Stage;
};

struct CFGV2PublicationStage {
  Instruction *InsertBefore;
  Instruction *PublishRelease;
  Instruction *PublishBarrier;
  Instruction *PublishAcquire;
  Instruction *ConsumeRelease;
  Instruction *ConsumeBarrier;
  Instruction *ConsumeAcquire;
  unsigned FirstLoad, LastLoad, FirstStore, LastStore;
  unsigned FirstRead, LastRead;
};

struct CFGV2PublicationPlan {
  GlobalVariable *Tile;
  SmallVector<CFGV2PublicationProducer, 24> Producers;
  SmallVector<CFGV2PublicationStage, 4> Stages;
  DenseMap<const Instruction *, unsigned> Ordinal;
};

static std::optional<CFGV2PublicationPlan>
buildCFGV2PublicationPlan(Function &F, ArrayRef<LoadInst *> Loads,
                          ScalarEvolution &SE, UniformityInfo &UI,
                          DominatorTree &DT, AAResults &AA, StringRef &Reason,
                          unsigned &FailedProducer) {
  auto Reject = [&](StringRef R) -> std::optional<CFGV2PublicationPlan> {
    Reason = R;
    return std::nullopt;
  };
  if (F.size() != 1 || Loads.size() != 24)
    return Reject("unsupported-publication-region");
  const DataLayout &DL = F.getDataLayout();
  const auto Layout = DirectLDSLayout::create("gfx90a", 64, 16);
  CFGV2PublicationPlan Plan;
  SmallVector<StoreInst *, 96> Stores;
  SmallVector<LoadInst *, 96> Reads;
  SmallVector<Instruction *, 8> Barriers;
  GlobalVariable *Tile = nullptr;
  unsigned Ordinal = 0;
  for (Instruction &I : instructions(F)) {
    Plan.Ordinal[&I] = Ordinal++;
    Value *Ptr = nullptr;
    if (auto *S = dyn_cast<StoreInst>(&I)) {
      if (S->getPointerAddressSpace() == 3) {
        Stores.push_back(S);
        Ptr = S->getPointerOperand();
      }
    } else if (auto *L = dyn_cast<LoadInst>(&I)) {
      if (L->getPointerAddressSpace() == 3) {
        Reads.push_back(L);
        Ptr = L->getPointerOperand();
      }
    }
    if (Ptr) {
      auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Ptr));
      if (!GV || (Tile && Tile != GV))
        return Reject("unknown-destination-alias");
      Tile = GV;
    }
    if (auto *II = dyn_cast<IntrinsicInst>(&I))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_s_barrier)
        Barriers.push_back(II);
  }
  if (!Tile || Stores.size() != 96 || Reads.size() != 96 ||
      Barriers.size() != 8)
    return Reject("incomplete-publication-events");
  Plan.Tile = Tile;
  const SyncScope::ID Scope =
      F.getContext().getOrInsertSyncScopeID("workgroup");
  for (unsigned S = 0; S != 4; ++S) {
    auto *PB = Barriers[2 * S];
    auto *CB = Barriers[2 * S + 1];
    auto *PR = dyn_cast_or_null<FenceInst>(PB->getPrevNode());
    auto *PA = dyn_cast_or_null<FenceInst>(PB->getNextNode());
    auto *CR = dyn_cast_or_null<FenceInst>(CB->getPrevNode());
    auto *CA = dyn_cast_or_null<FenceInst>(CB->getNextNode());
    auto Release = [&](FenceInst *I) {
      return I && I->getSyncScopeID() == Scope &&
             I->getOrdering() == AtomicOrdering::Release;
    };
    auto Acquire = [&](FenceInst *I) {
      return I && I->getSyncScopeID() == Scope &&
             I->getOrdering() == AtomicOrdering::Acquire;
    };
    if (!Release(PR) || !Acquire(PA) || !Release(CR) || !Acquire(CA))
      return Reject("unsupported-publication-fence-order");
    unsigned FS = Plan.Ordinal[Stores[S * 24]];
    unsigned LS = Plan.Ordinal[Stores[S * 24 + 23]];
    unsigned FR = Plan.Ordinal[Reads[S * 24]];
    unsigned LR = Plan.Ordinal[Reads[S * 24 + 23]];
    if (!(LS < Plan.Ordinal[PR] && Plan.Ordinal[PA] < FR &&
          LR < Plan.Ordinal[CR]) ||
        (S && Plan.Ordinal[Plan.Stages.back().ConsumeAcquire] >= FS))
      return Reject("overlapping-destination-lifetime");
    unsigned FL = UINT_MAX, LL = 0;
    for (LoadInst *L : Loads.slice(S * 6, 6)) {
      FL = std::min(FL, Plan.Ordinal[L]);
      LL = std::max(LL, Plan.Ordinal[L]);
    }
    // All proposed writes start at the first old store, after the previous
    // consume acquire. This is NOT the original early VGPR load position.
    Plan.Stages.push_back(
        {Stores[S * 24], PR, PB, PA, CR, CB, CA, FL, LL, FS, LS, FR, LR});
  }

  for (unsigned Index = 0; Index != Loads.size(); ++Index) {
    FailedProducer = Index;
    LoadInst *L = Loads[Index];
    unsigned Stage = Index / 6;
    const auto &Events = Plan.Stages[Stage];
    StringRef AddressReason;
    auto Address = proveCFGV2Address(*L, SE, UI, DT, AddressReason);
    if (!Address)
      return Reject(AddressReason);
    CFGV2PublicationProducer P{L, *Address, {}, {}, {}, 0, Stage};
    if (L->getNumUses() != 4)
      return Reject("extra-producer-payload-use");
    for (User *U : L->users()) {
      auto *E = dyn_cast<ExtractElementInst>(U);
      auto *N = E ? dyn_cast<ConstantInt>(E->getIndexOperand()) : nullptr;
      if (!N || N->getValue().uge(4) || !E->hasOneUse())
        return Reject("extra-producer-payload-use");
      unsigned Word = N->getZExtValue();
      auto *Store = dyn_cast<StoreInst>(*E->user_begin());
      if (P.Extracts[Word] || !Store || Store->getValueOperand() != E ||
          Store->getPointerAddressSpace() != 3 ||
          Plan.Ordinal[Store] < Events.FirstStore ||
          Plan.Ordinal[Store] > Events.LastStore)
        return Reject("unlinked-producer-publication");
      int64_t Base, Min, Max;
      unsigned Payload;
      if (!deriveCFGV2Address(Store->getPointerOperand(), Tile, DL, *Layout, 4,
                              Base, Payload, Min, Max, Word) ||
          (llvm::any_of(P.Stores, [](auto *S) { return S != nullptr; }) &&
           Base != P.GroupBase))
        return Reject("unproved-producer-destination");
      P.GroupBase = Base;
      P.Extracts[Word] = E;
      P.Stores[Word] = Store;
    }
    for (LoadInst *Read : ArrayRef(Reads).slice(Stage * 24, 24)) {
      for (unsigned Word = 0; Word != 4; ++Word) {
        int64_t Base, Min, Max;
        unsigned Payload;
        if (!deriveCFGV2Address(Read->getPointerOperand(), Tile, DL, *Layout, 4,
                                Base, Payload, Min, Max, Word) ||
            Base != P.GroupBase)
          continue;
        if (P.Consumers[Word])
          return Reject("duplicate-logical-consumer");
        P.Consumers[Word] = Read;
      }
    }
    if (llvm::any_of(P.Consumers, [](auto *R) { return R == nullptr; }))
      return Reject("missing-logical-consumer");
    if (!DT.dominates(L, Events.InsertBefore) ||
        !DT.dominates(L->getPointerOperand(), Events.InsertBefore))
      return Reject("unavailable-publication-address");
    // Ordinary loads have no ordering of their own. Check every crossed
    // instruction, including fence synchronization effects, with actual AA.
    // The original readonly+noalias argument permits AA to prove invariance.
    // No local-write scan can replace that fact for external synchronization.
    MemoryLocation Location = MemoryLocation::get(L);
    for (Instruction *I = L->getNextNode(); I != Events.InsertBefore;
         I = I->getNextNode()) {
      if (!I)
        return Reject("unreachable-publication-point");
      if (auto *Other = dyn_cast<LoadInst>(I))
        if (!Other->isSimple())
          return Reject("forbidden-memory-order-boundary");
      if (auto *Other = dyn_cast<StoreInst>(I))
        if (!Other->isSimple())
          return Reject("forbidden-memory-order-boundary");
      if (auto *Fence = dyn_cast<FenceInst>(I))
        if (Fence->getSyncScopeID() != Scope ||
            (Fence->getOrdering() != AtomicOrdering::Acquire &&
             Fence->getOrdering() != AtomicOrdering::Release))
          return Reject("forbidden-memory-order-boundary");
      if (auto *Call = dyn_cast<CallBase>(I)) {
        auto *II = dyn_cast<IntrinsicInst>(Call);
        if (!II || (Call->mayHaveSideEffects() &&
                    II->getIntrinsicID() != Intrinsic::amdgcn_s_barrier))
          return Reject("unknown-motion-side-effect");
      }
      if (isModSet(AA.getModRefInfo(I, Location)))
        return Reject(isa<FenceInst>(I) ? "unproved-fence-source-invariance"
                                        : "possibly-aliasing-source-write");
    }
    // An alias-scope label or an ABI offset cannot identify this argument.
    auto *Arg = dyn_cast<Argument>(getUnderlyingObject(L->getPointerOperand()));
    if (!Arg || !Arg->hasNoAliasAttr() || !Arg->onlyReadsMemory())
      return Reject("unavailable-readonly-noalias-provenance");
    Plan.Producers.push_back(P);
  }
  FailedProducer = UINT_MAX;
  for (unsigned S = 0; S != Plan.Stages.size(); ++S) {
    // All six direct writes move to the first old store, not merely the
    // corresponding global reads. Nothing in this complete publication window
    // may observe a partially published tile or introduce an ordering boundary.
    // Permitted producer reads have already passed every motion/address proof.
    for (Instruction *I = Stores[S * 24]; I != Plan.Stages[S].PublishRelease;
         I = I->getNextNode()) {
      if (auto *Store = dyn_cast<StoreInst>(I)) {
        if (Store->isSimple() &&
            is_contained(ArrayRef(Stores).slice(S * 24, 24), Store))
          continue;
        return Reject("publication-window-memory-effect");
      }
      if (auto *Load = dyn_cast<LoadInst>(I)) {
        if (Load->isSimple() && Load->getPointerAddressSpace() == 1 &&
            is_contained(Loads, Load))
          continue;
        return Reject("publication-window-memory-effect");
      }
      if (isa<DbgInfoIntrinsic>(I))
        continue;
      if (auto *Call = dyn_cast<CallBase>(I)) {
        if (isa<IntrinsicInst>(Call) && !Call->isConvergent() &&
            Call->hasFnAttr(Attribute::Speculatable) &&
            !Call->mayHaveSideEffects() && !Call->mayReadOrWriteMemory())
          continue;
        return Reject("publication-window-call-or-order-effect");
      }
      if (isa<FenceInst>(I) || I->mayHaveSideEffects() ||
          I->mayReadOrWriteMemory())
        return Reject("publication-window-call-or-order-effect");
    }
  }
  return Plan;
}

static bool hasWellFormedWavesPerEUSyntax(const Function &F);

struct CFGV2ResourceDecision {
  StringRef Reason = "publication-plan-unavailable";
  bool Accepted = false;
  DirectLDSRequestedOccupancyFacts Facts;
  uint64_t LDSBytes = 0;
  unsigned WorkgroupMin = 0, WorkgroupMax = 0, WavesPerWorkgroup = 0;
  unsigned WorkgroupCap = 0;
  std::optional<uint64_t> NonRegisterMin, RegisterBudgetMin;
};

static CFGV2ResourceDecision checkCFGV2Resources(Function &F,
                                                 const GCNSubtarget &ST) {
  CFGV2ResourceDecision R;
  auto Reject = [&](StringRef Reason) {
    R.Reason = Reason;
    return R;
  };
  if (ST.getCPU() != "gfx90a" || ST.getWavefrontSize() != 64)
    return Reject("unsupported-resource-subtarget");
  Attribute Waves = F.getFnAttribute("amdgpu-waves-per-eu");
  if (!Waves.isStringAttribute())
    return Reject("missing-requested-occupancy");
  if (!hasWellFormedWavesPerEUSyntax(F))
    return Reject("malformed-requested-occupancy");
  auto Requested =
      AMDGPU::getIntegerPairAttribute(F, "amdgpu-waves-per-eu", {0, 0}, false);
  if (!Requested.first || Requested.first != Requested.second)
    return Reject("unequal-requested-occupancy");
  if (Requested.first > ST.getMaxWavesPerEU())
    return Reject("impossible-requested-occupancy");
  auto Group = ST.getFlatWorkGroupSizes(F);
  R.WorkgroupMin = Group.first;
  R.WorkgroupMax = Group.second;
  if (!Group.first || Group.second != 256)
    return Reject("unsupported-resource-workgroup");
  R.WavesPerWorkgroup = divideCeil(Group.second, ST.getWavefrontSize());
  R.WorkgroupCap = ST.getMaxWorkGroupsPerCU(Group.second);
  SmallPtrSet<GlobalVariable *, 4> Seen;
  for (Instruction &I : instructions(F))
    for (Value *Op : I.operands())
      if (Op->getType()->isPointerTy())
        if (auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Op)))
          if (GV->getAddressSpace() == 3 && Seen.insert(GV).second) {
            TypeSize Size =
                F.getDataLayout().getTypeAllocSize(GV->getValueType());
            uint64_t Alignment = GV->getAlign().valueOrOne().value();
            if (Size.isScalable() || R.LDSBytes > UINT32_MAX ||
                Alignment > UINT32_MAX || Size.getFixedValue() > UINT32_MAX)
              return Reject("unknown-or-overflowing-static-lds");
            R.LDSBytes = alignTo(R.LDSBytes, Alignment) + Size.getFixedValue();
          }
  // The explicit minimum is also consumed by register-budget helpers. Preserve
  // its actual meaning; do not substitute the known tile size into the IR.
  if (F.hasFnAttribute("amdgpu-lds-size")) {
    auto Text = F.getFnAttribute("amdgpu-lds-size").getValueAsString();
    auto [First, Second] = Text.split(',');
    unsigned Min, Max = UINT32_MAX;
    if (First.trim().getAsInteger(0, Min) ||
        (!Second.empty() && Second.trim().getAsInteger(0, Max)) || Min > Max)
      return Reject("malformed-lds-contract");
    auto Bounds = AMDGPU::getIntegerPairAttribute(F, "amdgpu-lds-size",
                                                  {0, UINT32_MAX}, true);
    if (R.LDSBytes > Bounds.second)
      return Reject("static-lds-exceeds-contract");
    R.LDSBytes = std::max(R.LDSBytes, uint64_t(Bounds.first));
  }
  if (R.LDSBytes > ST.getLocalMemorySize())
    return Reject("excessive-static-lds");
  auto NonRegister = ST.getOccupancyWithWorkGroupSizes(R.LDSBytes, Group);
  auto Effective = ST.getEffectiveWavesPerEU(Requested, Group, R.LDSBytes);
  R.Facts.ArchitecturalMaxWaves = ST.getMaxWavesPerEU();
  R.Facts.RequestedWaves = Requested.first;
  R.Facts.EffectiveWaves = Effective.first;
  R.Facts.NonRegisterMaxWaves = NonRegister.second;
  R.NonRegisterMin = NonRegister.first;
  if (Effective != Requested)
    return Reject("clamped-requested-occupancy");
  if (Requested != std::pair(2U, 2U))
    return Reject("unsupported-requested-occupancy");
  if (F.hasFnAttribute("amdgpu-agpr-alloc")) {
    auto [First, Second] =
        F.getFnAttribute("amdgpu-agpr-alloc").getValueAsString().split(',');
    unsigned Min, Max = UINT_MAX;
    if (First.trim().getAsInteger(0, Min) ||
        (!Second.empty() && Second.trim().getAsInteger(0, Max)))
      return Reject("invalid-agpr-contract");
    auto AGPR = AMDGPU::getIntegerPairAttribute(F, "amdgpu-agpr-alloc",
                                                {UINT_MAX, UINT_MAX}, true);
    if (AGPR.first != 0 || (AGPR.second != 0 && AGPR.second != UINT_MAX))
      return Reject("unsupported-agpr-contract");
  }
  // Reject invalid explicit register requests instead of accepting the target
  // helper's ignored/clamped fallback as if it enforced the user's request.
  unsigned Dynamic = AMDGPU::getDynamicVGPRBlockSize(F);
  for (StringRef Name : {"amdgpu-num-vgpr", "amdgpu-num-sgpr"}) {
    if (!F.hasFnAttribute(Name))
      continue;
    unsigned N;
    if (F.getFnAttribute(Name).getValueAsString().getAsInteger(0, N) || !N)
      return Reject("invalid-register-budget");
    if (Name == "amdgpu-num-vgpr") {
      unsigned Max = ST.getMaxNumVGPRs(Requested.first, Dynamic);
      uint64_t Expected = N == Max ? N : uint64_t(N) * 2;
      if (Expected > Max ||
          Expected < ST.getMinNumVGPRs(Requested.second, Dynamic))
        return Reject("clamped-register-budget");
    } else if (N > ST.getMaxNumSGPRs(Requested.first, false) ||
               N < ST.getMinNumSGPRs(Requested.second) ||
               N <= ST.getReservedNumSGPRs(F)) {
      return Reject("clamped-register-budget");
    }
  }
  unsigned VectorBudget = ST.getMaxNumVGPRs(F);
  unsigned SGPRBudget = ST.getMaxNumSGPRs(F);
  auto Partition = ST.getMaxNumVectorRegs(F);
  auto RegisterOccupancy =
      ST.computeOccupancy(F, R.LDSBytes, SGPRBudget, VectorBudget);
  R.Facts.RegisterBudgetMaxWaves = RegisterOccupancy.second;
  R.RegisterBudgetMin = RegisterOccupancy.first;
  R.Facts.SGPRBudget = SGPRBudget;
  R.Facts.VectorBudget = VectorBudget;
  R.Facts.VGPRBudget = Partition.first;
  R.Facts.AGPRBudget = Partition.second;
  auto Result = evaluateDirectLDSRequestedOccupancy(R.Facts);
  if (Result != DirectLDSResourceReason::Enforced)
    return Reject(getDirectLDSResourceReasonName(Result));
  R.Accepted = true;
  R.Reason = "enforced-requested-allocation-target";
  return R;
}

static std::pair<bool, DirectLDSProfitReason>
reportCFGV2ResourceCost(Function &F, const CFGV2PublicationPlan *Plan,
                        const GCNSubtarget &ST) {
  const CFGV2ResourceDecision Resource =
      Plan ? checkCFGV2Resources(F, ST) : CFGV2ResourceDecision();
  DirectLDSRegionCostFacts Facts;
  uint64_t PayloadPeak = 0;
  if (Plan) {
    auto Set = [&](DirectLDSRegionCostTerm T, uint64_t N) {
      Facts.Instructions[unsigned(T)] = N;
    };
    uint64_t Bytes = Plan->Producers.size() * 16ULL;
    // Each gfx90a memory instruction can transfer at most 16 bytes per lane.
    // This credits a semantics-only lower bound, not 96 IR stores or an
    // observed classic pairing count. No address/wait elimination is credited.
    Set(DirectLDSRegionCostTerm::RemovedGlobalLoads, divideCeil(Bytes, 16ULL));
    Set(DirectLDSRegionCostTerm::RemovedDSWrites, divideCeil(Bytes, 16ULL));
    Set(DirectLDSRegionCostTerm::RemovedAddress, 0);
    Set(DirectLDSRegionCostTerm::RemovedWaits, 0);
    Set(DirectLDSRegionCostTerm::RemovedOther, 0);
    Set(DirectLDSRegionCostTerm::AddedDirectLoads, Plan->Producers.size());
    // SILowerDirectLDS emits at most one s_mov_b32 per direct pseudo. This
    // excludes LDS-base materialization and hazard repairs, which stay unknown.
    Set(DirectLDSRegionCostTerm::AddedM0, Plan->Producers.size());
    for (unsigned Event = 0; Event != F.getInstructionCount(); ++Event) {
      uint64_t Live = 0;
      for (const auto &P : Plan->Producers)
        for (StoreInst *Store : P.Stores)
          Live += Plan->Ordinal.lookup(P.Load) <= Event &&
                  Event <= Plan->Ordinal.lookup(Store);
      PayloadPeak = std::max(PayloadPeak, Live);
    }
  }
  const auto Cost = evaluateDirectLDSRegionCost(Facts);
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2-RESOURCE-COST {\"function\":\""
         << F.getName()
         << "\",\"proof_stage\":\"before-kernel-argument-lowering\","
         << "\"publication_legal\":" << (Plan ? "true" : "false")
         << ",\"resource_status\":\""
         << (Resource.Accepted ? "accepted" : "rejected")
         << "\",\"resource_reason\":\"" << Resource.Reason
         << "\",\"resource_kind\":\"requested-pre-ra-allocation-target\","
            "\"final_allocation\":\"unproved\",\"spill_freedom\":\"unproved\","
            "\"actual_residency\":\"unproved\",\"subtarget_cpu\":\""
         << ST.getCPU() << "\",\"wave_size\":" << ST.getWavefrontSize()
         << ",\"resource_facts\":{";
  auto Fact = [&](StringRef Name, std::optional<uint64_t> N,
                  bool Comma = true) {
    if (Comma)
      errs() << ',';
    errs() << '\"' << Name << "\":";
    if (N)
      errs() << *N;
    else
      errs() << "null";
  };
  Fact("architectural_max_waves", Resource.Facts.ArchitecturalMaxWaves, false);
  Fact("requested_waves", Resource.Facts.RequestedWaves);
  Fact("effective_waves", Resource.Facts.EffectiveWaves);
  Fact("nonregister_min_waves", Resource.NonRegisterMin);
  Fact("nonregister_max_waves", Resource.Facts.NonRegisterMaxWaves);
  Fact("register_budget_min_waves", Resource.RegisterBudgetMin);
  Fact("register_budget_max_waves", Resource.Facts.RegisterBudgetMaxWaves);
  Fact("sgpr_budget", Resource.Facts.SGPRBudget);
  Fact("unified_vector_budget", Resource.Facts.VectorBudget);
  Fact("conditional_vgpr_partition", Resource.Facts.VGPRBudget);
  Fact("conditional_agpr_partition", Resource.Facts.AGPRBudget);
  Fact("static_lds_bytes",
       Plan ? std::optional(Resource.LDSBytes) : std::nullopt);
  Fact("workgroup_min", Resource.WorkgroupMin);
  Fact("workgroup_max", Resource.WorkgroupMax);
  Fact("waves_per_max_workgroup", Resource.WavesPerWorkgroup);
  Fact("canonical_workgroup_cap", Resource.WorkgroupCap);
  errs() << "},\"cost_status\":\"" << (Plan ? "unknown" : "unavailable")
         << "\",\"cost_reason\":\""
         << (Plan ? getDirectLDSProfitReasonName(Cost.Reason)
                  : "publication-plan-unavailable")
         << "\",\"cost_units\":\"whole-finite-region-instructions-per-wave\","
            "\"instruction_bounds\":{";
  for (unsigned I = 0; I != DirectLDSRegionCostTermCount; ++I)
    Fact(getDirectLDSRegionCostTermName(DirectLDSRegionCostTerm(I)),
         Facts.Instructions[I], I != 0);
  errs() << "},\"missing_cost_facts\":[";
  bool Comma = false;
  for (unsigned I = 0; I != DirectLDSRegionCostTermCount; ++I)
    if (!Facts.Instructions[I]) {
      if (Comma)
        errs() << ',';
      Comma = true;
      errs() << '\"'
             << getDirectLDSRegionCostTermName(DirectLDSRegionCostTerm(I))
             << '\"';
    }
  errs() << "],\"known_removed_lower_bound\":";
  if (Plan)
    errs() << Plan->Producers.size() * 2;
  else
    errs() << "null";
  errs() << ",\"known_added_upper_subtotal\":";
  if (Plan)
    errs() << Plan->Producers.size() * 2;
  else
    errs() << "null";
  errs() << ",\"saving_lower_bound\":null,"
            "\"prefetch_performance\":\"unpriced\",\"payload_peak_ir_dwords\":";
  if (Plan)
    errs() << PayloadPeak;
  else
    errs() << "null";
  errs() << ",\"payload_peak_is_ra_saving\":false,\"automatic_eligible\":false,"
            "\"transform_ready\":false,\"ir_changed\":false}\n";
  return {Resource.Accepted, Cost.Reason};
}

// The accepted expressions use only this finite modulo-arithmetic subset.
// Check every expression before declarations or instructions are created.
// Cancel only scalar bases proved uniform by the address proof. The remaining
// byte displacement must be an exact affine expression in widened stride.
// Sampling at zero and one is not used to infer linearity.
static std::optional<unsigned>
getCFGV2AffineStage(LoadInst &P, LoadInst &Reference, Value *Stride,
                    ScalarEvolution &SE, UniformityInfo &UI,
                    DominatorTree &DT) {
  Value *Object = getUnderlyingObject(P.getPointerOperand());
  auto *Arg = dyn_cast<Argument>(Object);
  if (!Arg || !DT.dominates(Reference.getPointerOperand(), &P) ||
      Object != getUnderlyingObject(Reference.getPointerOperand()) ||
      !Arg->hasNoAliasAttr() || !Arg->onlyReadsMemory() ||
      !Stride->getType()->isIntegerTy(32))
    return std::nullopt;
  StringRef Reason;
  auto Address = proveCFGV2Address(P, SE, UI, DT, Reason);
  auto RefAddress = proveCFGV2Address(Reference, SE, UI, DT, Reason);
  if (!Address || !RefAddress)
    return std::nullopt;
  const SCEV *Delta = SE.getMinusSCEV(Address->Base, RefAddress->Base);
  const SCEV *Parameter = SE.getZeroExtendExpr(
      SE.getSCEV(Stride), Type::getInt64Ty(P.getContext()));
  auto Coefficient = [&](auto &&Self,
                         const SCEV *S) -> std::optional<uint64_t> {
    if (S == Parameter)
      return 1;
    if (isa<SCEVConstant>(S))
      return 0;
    if (auto *A = dyn_cast<SCEVAddExpr>(S)) {
      uint64_t Sum = 0;
      for (const SCEV *Op : A->operands()) {
        auto C = Self(Self, Op);
        if (!C || *C > UINT64_MAX - Sum)
          return std::nullopt;
        Sum += *C;
      }
      return Sum;
    }
    if (auto *M = dyn_cast<SCEVMulExpr>(S)) {
      auto *C = dyn_cast<SCEVConstant>(M->getOperand(0));
      if (!C || M->getNumOperands() != 2 || C->getAPInt().isNegative())
        return std::nullopt;
      auto Inner = Self(Self, M->getOperand(1));
      uint64_t N = C->getAPInt().getZExtValue();
      if (!Inner || (N && *Inner > UINT64_MAX / N))
        return std::nullopt;
      return N * *Inner;
    }
    return std::nullopt;
  };
  auto C = Coefficient(Coefficient, Delta);
  if (!C || *C % 16 || *C / 16 >= 4)
    return std::nullopt;
  return unsigned(*C / 16);
}

static bool hasCFGV2AffineStages(Function &F, const CFGV2PublicationPlan &Plan,
                                 ScalarEvolution &SE, UniformityInfo &UI,
                                 DominatorTree &DT) {
  Value *Stride = nullptr;
  for (Argument &A : F.args())
    if (A.getType()->isIntegerTy()) {
      if (Stride)
        return false;
      Stride = &A;
    }
  if (!Stride)
    return false;
  DenseMap<Value *, LoadInst *> References;
  for (const auto &P : Plan.Producers) {
    Value *Object = getUnderlyingObject(P.Load->getPointerOperand());
    auto [It, Inserted] = References.try_emplace(Object, P.Load);
    auto Stage = getCFGV2AffineStage(*P.Load, *It->second, Stride, SE, UI, DT);
    if (!Stage || *Stage != P.Stage)
      return false;
  }
  return true;
}

static bool canExpandCFGV2Address(const SCEV *S) {
  if (isa<SCEVConstant, SCEVUnknown>(S))
    return true;
  if (auto *C = dyn_cast<SCEVIntegralCastExpr>(S))
    return canExpandCFGV2Address(C->getOperand());
  if (isa<SCEVAddExpr, SCEVMulExpr>(S)) {
    for (const SCEV *Op : cast<SCEVNAryExpr>(S)->operands())
      if (!canExpandCFGV2Address(Op))
        return false;
    return true;
  }
  return false;
}

// Do not attach inbounds, no-wrap, alignment, or alias assertions to the new
// arithmetic. Equality and residual bounds were proved on the original IR.
static Value *expandCFGV2Address(const SCEV *S, IRBuilder<> &B,
                                 DenseMap<const SCEV *, Value *> &Cache) {
  if (auto It = Cache.find(S); It != Cache.end())
    return It->second;
  Value *V = nullptr;
  if (auto *C = dyn_cast<SCEVConstant>(S))
    V = C->getValue();
  else if (auto *U = dyn_cast<SCEVUnknown>(S))
    V = U->getValue();
  else if (auto *C = dyn_cast<SCEVIntegralCastExpr>(S)) {
    Value *Op = expandCFGV2Address(C->getOperand(), B, Cache);
    if (isa<SCEVZeroExtendExpr>(S))
      V = B.CreateZExt(Op, S->getType());
    else if (isa<SCEVSignExtendExpr>(S))
      V = B.CreateSExt(Op, S->getType());
    else
      V = B.CreateTrunc(Op, S->getType());
  } else {
    auto *N = cast<SCEVNAryExpr>(S);
    Value *Pointer = nullptr;
    for (const SCEV *Op : N->operands()) {
      Value *Part = expandCFGV2Address(Op, B, Cache);
      if (Part->getType()->isPointerTy()) {
        assert(!Pointer && isa<SCEVAddExpr>(S));
        Pointer = Part;
      } else if (!V)
        V = Part;
      else
        V = isa<SCEVAddExpr>(S) ? B.CreateAdd(V, Part) : B.CreateMul(V, Part);
    }
    if (Pointer)
      V = V ? B.CreateGEP(B.getInt8Ty(), Pointer, V) : Pointer;
  }
  Cache[S] = V;
  return V;
}

static bool applyCFGV2Publication(Function &F, const CFGV2PublicationPlan &Plan,
                                  DominatorTree &DT) {
  IntrinsicInst *TID = nullptr;
  for (Instruction &I : instructions(F))
    if (auto *II = dyn_cast<IntrinsicInst>(&I))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_workitem_id_x &&
          DT.dominates(II, Plan.Stages.front().InsertBefore)) {
        TID = II;
        break;
      }
  if (!TID)
    return false;
  for (const auto &P : Plan.Producers)
    if (!canExpandCFGV2Address(P.Address.Base) ||
        !canExpandCFGV2Address(P.Address.Residual))
      return false;

  const auto Layout = DirectLDSLayout::create("gfx90a", 64, 16);
  // All 24 plans and all expansion forms are valid before this first mutation.
  Function *Intrinsic = Intrinsic::getOrInsertDeclaration(
      F.getParent(), Intrinsic::amdgcn_global_load_lds_base);
  DenseMap<const SCEV *, Value *> Cache;
  for (const auto &P : Plan.Producers) {
    IRBuilder<> B(Plan.Stages[P.Stage].InsertBefore);
    Value *Base = expandCFGV2Address(P.Address.Base, B, Cache);
    Value *Residual = expandCFGV2Address(P.Address.Residual, B, Cache);
    Value *Offset = B.CreateTrunc(Residual, B.getInt32Ty());
    // deriveCFGV2Address enumerated every lane against this same layout.
    // floor(tid / wave-size) is constant within a wave, including partial
    // waves.
    Value *Wave = B.CreateUDiv(TID, B.getInt32(Layout->getWaveSize()));
    Value *WaveBytes =
        B.CreateMul(Wave, B.getInt32(Layout->getFootprintBytes()));
    Value *LDSOffset = B.CreateAdd(WaveBytes, B.getInt32(P.GroupBase));
    // The proof above establishes equal values in every active lane. Express
    // that fact as an operation, not metadata or a global uniformity claim.
    Value *ScalarLDSOffset = B.CreateIntrinsic(Intrinsic::amdgcn_readfirstlane,
                                               {B.getInt32Ty()}, {LDSOffset});
    Value *LDSBase = B.CreateGEP(B.getInt8Ty(), Plan.Tile, ScalarLDSOffset);
    B.CreateCall(Intrinsic,
                 {Base, Offset, LDSBase, B.getInt32(16), B.getInt32(0)});
  }
  // No old value is removed until every new call exists.
  for (const auto &P : Plan.Producers)
    for (StoreInst *S : P.Stores)
      S->eraseFromParent();
  for (const auto &P : Plan.Producers)
    for (ExtractElementInst *E : P.Extracts)
      E->eraseFromParent();
  for (const auto &P : Plan.Producers)
    P.Load->eraseFromParent();
  return true;
}

static bool runCFGV2Publication(Function &F, ScalarEvolution &SE,
                                UniformityInfo &UI, DominatorTree &DT,
                                PostDominatorTree &PDT, AAResults &AA,
                                const GCNSubtarget &ST) {
  SmallVector<LoadInst *, 24> Producers;
  SmallVector<std::string, 8> MatcherReasons;
  const bool Matched =
      analyzeCFGV2(F, SE, UI, DT, PDT, false, &Producers, &MatcherReasons);
  StringRef Reason = "matcher-rejected";
  unsigned FailedProducer = UINT_MAX;
  const auto Plan = Matched
                        ? buildCFGV2PublicationPlan(F, Producers, SE, UI, DT,
                                                    AA, Reason, FailedProducer)
                        : std::nullopt;
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2-PUBLICATION {\"function\":\""
         << F.getName()
         << "\",\"proof_stage\":\"before-kernel-argument-lowering\","
         << "\"status\":\"" << (Plan ? "legal" : "rejected")
         << "\",\"reason\":\"" << (Plan ? "" : Reason)
         << "\",\"matcher_matched\":" << (Matched ? "true" : "false")
         << ",\"matcher_reasons\":[";
  for (unsigned I = 0; I != MatcherReasons.size(); ++I) {
    if (I)
      errs() << ',';
    errs() << '\"' << MatcherReasons[I] << '\"';
  }
  errs() << "],\"failed_producer\":";
  if (FailedProducer == UINT_MAX)
    errs() << "null";
  else
    errs() << FailedProducer;
  errs()
      << ",\"schedule\":\"sink-to-publication-single-tile\","
         "\"planned_count\":"
      << (Plan ? Plan->Producers.size() : 0)
      << ",\"original_queue_depth\":" << (Matched ? "2" : "null")
      << ",\"new_live_tiles\":" << (Plan ? "1" : "null") << ','
      << "\"resource_acceptance\":\"pending\",\"cost_acceptance\":\"pending\","
         "\"transform_ready\":false,\"ir_changed\":false,"
         "\"prefetch_overlap_preserved\":false,"
         "\"vmem_completion\":\"required-before-publish-release\",\"stages\":[";
  if (Plan) {
    for (unsigned S = 0; S != Plan->Stages.size(); ++S) {
      if (S)
        errs() << ',';
      const auto &E = Plan->Stages[S];
      auto O = [&](const Instruction *I) { return Plan->Ordinal.lookup(I); };
      errs() << "{\"stage\":" << S << ",\"old_queue_interval\":[" << E.FirstLoad
             << ',' << E.LastStore << "],\"old_loads\":[" << E.FirstLoad << ','
             << E.LastLoad << "],\"old_stores\":[" << E.FirstStore << ','
             << E.LastStore << "],\"reads\":[" << E.FirstRead << ','
             << E.LastRead << "],\"insert_before\":" << O(E.InsertBefore)
             << ",\"publish_events\":[" << O(E.PublishRelease) << ','
             << O(E.PublishBarrier) << ',' << O(E.PublishAcquire)
             << "],\"release_events\":[" << O(E.ConsumeRelease) << ','
             << O(E.ConsumeBarrier) << ',' << O(E.ConsumeAcquire)
             << "],\"new_lds_lifetime\":[" << O(E.InsertBefore) << ','
             << O(E.ConsumeAcquire)
             << "],\"vmem_complete_before\":" << O(E.PublishRelease) << '}';
    }
  }
  errs() << "],\"producers\":[";
  if (Plan) {
    for (unsigned I = 0; I != Plan->Producers.size(); ++I) {
      if (I)
        errs() << ',';
      const auto &P = Plan->Producers[I];
      errs() << "{\"index\":" << I << ",\"stage\":" << P.Stage
             << ",\"old_load\":" << Plan->Ordinal.lookup(P.Load)
             << ",\"group_base\":" << P.GroupBase << ",\"wave_bases\":[";
      for (unsigned W = 0; W != 4; ++W) {
        if (W)
          errs() << ',';
        errs() << P.GroupBase + W * DirectLDSLayout::create("gfx90a", 64, 16)
                                        ->getFootprintBytes();
      }
      errs() << "],\"payload_links\":[";
      for (unsigned W = 0; W != 4; ++W) {
        if (W)
          errs() << ',';
        errs() << '[' << Plan->Ordinal.lookup(P.Extracts[W]) << ','
               << Plan->Ordinal.lookup(P.Stores[W]) << ','
               << Plan->Ordinal.lookup(P.Consumers[W]) << ']';
      }
      errs() << "],\"address_proved\":true,\"residual_min\":" << P.Address.Min
             << ",\"residual_max\":" << P.Address.Max
             << ",\"complete_max\":" << P.Address.Max + 15
             << ",\"motion_proved\":true,\"lifetime_proved\":true}";
    }
  }
  errs() << "]}\n";
  const auto [ResourceAccepted, CostReason] =
      reportCFGV2ResourceCost(F, Plan ? &*Plan : nullptr, ST);
  const bool AffineStages = Plan && hasCFGV2AffineStages(F, *Plan, SE, UI, DT);
  const bool Selected =
      Plan && ResourceAccepted && AffineStages &&
      allowsDirectLDSUnknownCostExperiment(
          DirectLDSCFGV2Atomic, DirectLDSCFGV2AllowUnknownCost, CostReason);
  const bool Changed = Selected && applyCFGV2Publication(F, *Plan, DT);
  StringRef SelectionReason =
      !Plan                             ? "publication-plan-unavailable"
      : !ResourceAccepted               ? "resource-decision-rejected"
      : !AffineStages                   ? "unproved-affine-stage-bases"
      : !DirectLDSCFGV2AllowUnknownCost ? "unknown-cost-needs-explicit-override"
      : CostReason != DirectLDSProfitReason::UnknownFact ? "cost-not-unknown"
      : !Changed ? "unsupported-address-expansion"
                 : "explicit-unknown-cost-experiment";
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2-TRANSFORM {\"function\":\"" << F.getName()
         << "\",\"experimental_selected\":" << (Changed ? "true" : "false")
         << ",\"reason\":\"" << SelectionReason << "\",\"allow_unknown_cost\":"
         << (DirectLDSCFGV2AllowUnknownCost ? "true" : "false")
         << ",\"automatic_eligible\":false,\"ir_changed\":"
         << (Changed ? "true" : "false") << "}\n";
  return Changed;
}

static bool isAllowedCall(const CallBase &CB) {
  auto *II = dyn_cast<IntrinsicInst>(&CB);
  if (!II)
    return false;
  switch (II->getIntrinsicID()) {
  case Intrinsic::amdgcn_s_barrier:
  case Intrinsic::amdgcn_wave_barrier:
  case Intrinsic::fshl:
  case Intrinsic::fshr:
    return true;
  default:
    return II->doesNotAccessMemory() && !II->isConvergent();
  }
}

static bool dependsOnWorkitemID(Value *V, SmallPtrSetImpl<Value *> &Visited) {
  if (!Visited.insert(V).second)
    return false;
  if (auto *II = dyn_cast<IntrinsicInst>(V)) {
    switch (II->getIntrinsicID()) {
    case Intrinsic::amdgcn_workitem_id_x:
    case Intrinsic::amdgcn_workitem_id_y:
    case Intrinsic::amdgcn_workitem_id_z:
      return true;
    default:
      break;
    }
  }
  auto *I = dyn_cast<Instruction>(V);
  if (!I)
    return false;
  for (Value *Op : I->operands())
    if (dependsOnWorkitemID(Op, Visited))
      return true;
  return false;
}

// Screen malformed syntax before subtarget construction. A successful screen
// establishes no resource fact. The canonical AMDGPU parser and GCNSubtarget
// checks remain mandatory for every accepted candidate.
static bool hasWellFormedWavesPerEUSyntax(const Function &F) {
  Attribute A = F.getFnAttribute("amdgpu-waves-per-eu");
  if (!A.isStringAttribute())
    return true;
  auto [First, Second] = A.getValueAsString().split(',');
  unsigned Ignored = 0;
  return !First.trim().empty() && !Second.trim().empty() &&
         !First.trim().getAsInteger(0, Ignored) &&
         !Second.trim().getAsInteger(0, Ignored);
}

static bool hasExactWaveAndGroup(const Function &F) {
  if (F.getFnAttribute("target-cpu").getValueAsString() != "gfx90a")
    return false;
  StringRef Features = F.getFnAttribute("target-features").getValueAsString();
  if (Features.contains("+wavefrontsize32"))
    return false;
  Attribute Group = F.getFnAttribute("amdgpu-flat-work-group-size");
  return Group.isStringAttribute() && Group.getValueAsString() == "64,64";
}

static bool findCandidate(Function &F, LoopInfo &LI, ScalarEvolution &SE,
                          UniformityInfo &UI, Candidate &C) {
  LLVM_DEBUG(dbgs() << "auto-lds: inspect " << F.getName() << "\n");
  if (!hasExactWaveAndGroup(F) || F.size() != 3)
    return false;
  // Reject a large or negative constant global GEP before selecting a folded
  // invariant base. This prevents a large invariant displacement from being
  // hidden behind a later dynamic GEP.
  for (Instruction &I : instructions(F))
    if (auto *GEP = dyn_cast<GetElementPtrInst>(&I))
      for (Value *Index : GEP->indices())
        if (auto *CI = dyn_cast<ConstantInt>(Index)) {
          LLVM_DEBUG(dbgs() << "auto-lds: global constant index "
                            << CI->getValue() << "\n");
          if (CI->getValue().isNegative() ||
              CI->getValue().ugt(
                  APInt(CI->getValue().getBitWidth(), UINT32_MAX)))
            return false;
        }

  for (BasicBlock &BB : F) {
    Loop *L = LI.getLoopFor(&BB);
    if (!L || L->getHeader() != &BB || L->getLoopLatch() != &BB ||
        L->getNumBlocks() != 1 || L->getExitingBlock() != &BB ||
        L->getNumBackEdges() != 1 || pred_size(&BB) != 2 || succ_size(&BB) != 2)
      continue;
    BasicBlock *Preheader = L->getLoopPreheader();
    auto *PreheaderBranch =
        Preheader ? dyn_cast<UncondBrInst>(Preheader->getTerminator())
                  : nullptr;
    if (!PreheaderBranch || PreheaderBranch->getSuccessor(0) != &BB)
      continue;
    const SCEV *Backedges = SE.getBackedgeTakenCount(L);
    auto *BackedgeCount = dyn_cast<SCEVConstant>(Backedges);
    if (!BackedgeCount || BackedgeCount->getAPInt().isMaxValue())
      continue;
    APInt TripsAP = BackedgeCount->getAPInt() + 1;
    if (TripsAP.getActiveBits() > 64 || TripsAP.getZExtValue() < 2)
      continue;
    Candidate T;
    T.Body = &BB;
    T.CandidateLoop = L;
    T.TripCount = TripsAP.getZExtValue();

    for (Instruction &I : BB) {
      if (auto *LI = dyn_cast<LoadInst>(&I)) {
        unsigned AS = LI->getPointerAddressSpace();
        if (AS == 1 && LI->isSimple() &&
            !LI->getMetadata(LLVMContext::MD_nontemporal) &&
            LI->getAlign() >= Align(16) && LI->getType()->isVectorTy() &&
            cast<FixedVectorType>(LI->getType())->getNumElements() == 4 &&
            cast<VectorType>(LI->getType())
                ->getElementType()
                ->isIntegerTy(32)) {
          if (T.Producer)
            return false;
          T.Producer = LI;
        } else if (AS == 3 && LI->isSimple() &&
                   !LI->getMetadata(LLVMContext::MD_nontemporal) &&
                   LI->getType()->isIntegerTy(32)) {
          T.Consumers.push_back(LI);
        } else {
          return false;
        }
      } else if (auto *SI = dyn_cast<StoreInst>(&I)) {
        if (SI->getPointerAddressSpace() == 3 && SI->isSimple() &&
            !SI->getMetadata(LLVMContext::MD_nontemporal) &&
            SI->getValueOperand()->getType()->isIntegerTy(32))
          T.Stores.push_back(SI);
        else
          return false;
      } else if (isa<AtomicRMWInst, AtomicCmpXchgInst>(&I)) {
        return false;
      } else if (auto *CB = dyn_cast<CallBase>(&I)) {
        if (!isAllowedCall(*CB))
          return false;
      }
    }
    LLVM_DEBUG(dbgs() << "auto-lds: loop trips=" << T.TripCount << " stores="
                      << T.Stores.size() << " consumers=" << T.Consumers.size()
                      << " producer=" << !!T.Producer << "\n");
    if (!T.Producer || T.Stores.size() != 4 || T.Consumers.size() != 4)
      continue;

    auto *VT = cast<FixedVectorType>(T.Producer->getType());
    SmallPtrSet<StoreInst *, 4> SeenStores;
    for (StoreInst *SI : T.Stores) {
      auto *EE = dyn_cast<ExtractElementInst>(SI->getValueOperand());
      auto *Index = EE ? dyn_cast<ConstantInt>(EE->getIndexOperand()) : nullptr;
      if (!EE || EE->getVectorOperand() != T.Producer || !Index ||
          Index->getZExtValue() >= VT->getNumElements() || !EE->hasOneUse() ||
          !SeenStores.insert(SI).second)
        return false;
      T.Payloads.push_back(Index->getZExtValue());
    }
    if (!T.Producer->hasNUses(4))
      return false;

    Value *Obj = getUnderlyingObject(T.Stores[0]->getPointerOperand());
    T.LDS = dyn_cast<GlobalVariable>(Obj);
    if (!T.LDS || T.LDS->getAddressSpace() != 3)
      return false;
    for (StoreInst *SI : T.Stores)
      if (getUnderlyingObject(SI->getPointerOperand()) != T.LDS)
        return false;
    for (LoadInst *LI : T.Consumers)
      if (getUnderlyingObject(LI->getPointerOperand()) != T.LDS)
        return false;

    // The consumer set must read each producer destination once. This also
    // rejects partial, duplicate, and rewritten layouts before the full model.
    SmallPtrSet<Value *, 4> ConsumerPointers;
    for (LoadInst *LI : T.Consumers)
      if (!ConsumerPointers.insert(LI->getPointerOperand()).second)
        return false;
    for (StoreInst *SI : T.Stores)
      if (!ConsumerPointers.contains(SI->getPointerOperand()))
        return false;

    // Reject an escaping tile and every extra access to this LDS object.
    for (Instruction &I : instructions(F)) {
      bool RefersToTile = false;
      for (Value *Op : I.operands())
        if (Op->getType()->isPointerTy() && getUnderlyingObject(Op) == T.LDS)
          RefersToTile = true;
      if (!RefersToTile)
        continue;
      if (isa<GetElementPtrInst>(&I) || is_contained(T.Stores, &I) ||
          is_contained(T.Consumers, &I))
        continue;
      return false;
    }

    Value *Root = T.Producer->getPointerOperand();
    SmallPtrSet<Value *, 8> Visited;
    while (auto *Phi = dyn_cast<PHINode>(Root)) {
      if (!Visited.insert(Root).second)
        return false;
      Value *Entry = nullptr;
      Value *Backedge = nullptr;
      for (unsigned I = 0; I != Phi->getNumIncomingValues(); ++I) {
        if (Phi->getIncomingBlock(I) != &BB)
          Entry = Phi->getIncomingValue(I);
        else
          Backedge = Phi->getIncomingValue(I);
      }
      // Accept only the canonical linear pointer recurrence. A changing or
      // selected global base is not a proved scalar base contract.
      auto *StepGEP = dyn_cast_or_null<GetElementPtrInst>(Backedge);
      if (!Entry || !StepGEP || StepGEP->getPointerOperand() != Phi ||
          StepGEP->getNumIndices() != 1 ||
          !isa<ConstantInt>(StepGEP->idx_begin()->get()))
        return false;
      Root = Entry;
    }
    // Fold the deepest proved uniform, loop-invariant GEP into the scalar
    // base. This keeps block-scale offsets out of the 32-bit lane offset.
    Value *Search = Root;
    T.GlobalBase = nullptr;
    while (Search && Search->getType()->isPointerTy()) {
      SmallPtrSet<Value *, 16> WorkitemDeps;
      if (L->isLoopInvariant(Search) && UI.isUniformAtDef(Search) &&
          !dependsOnWorkitemID(Search, WorkitemDeps)) {
        Value *Ancestor = Search;
        while (auto *InvariantGEP = dyn_cast<GetElementPtrInst>(Ancestor)) {
          for (Value *Index : InvariantGEP->indices())
            if (auto *CI = dyn_cast<ConstantInt>(Index))
              if (CI->getValue().isNegative() ||
                  CI->getValue().ugt(
                      APInt(CI->getValue().getBitWidth(), UINT32_MAX)))
                return false;
          APInt ConstantOffset(
              F.getDataLayout().getIndexTypeSizeInBits(InvariantGEP->getType()),
              0);
          if (InvariantGEP->accumulateConstantOffset(F.getDataLayout(),
                                                     ConstantOffset) &&
              ConstantOffset.ugt(
                  APInt(ConstantOffset.getBitWidth(), UINT32_MAX - 15ULL)))
            return false;
          Ancestor = InvariantGEP->getPointerOperand();
        }
        T.GlobalBase = Search;
        break;
      }
      auto *GEP = dyn_cast<GetElementPtrInst>(Search);
      Search = GEP ? GEP->getPointerOperand() : nullptr;
    }
    if (!T.GlobalBase ||
        cast<PointerType>(T.GlobalBase->getType())->getAddressSpace() != 1)
      return false;

    const SCEV *Offset = SE.getMinusSCEV(
        SE.getSCEV(T.Producer->getPointerOperand()), SE.getSCEV(T.GlobalBase));
    if (isa<SCEVCouldNotCompute>(Offset) || !Offset->getType()->isIntegerTy())
      return false;
    ConstantRange Range = SE.getUnsignedRange(Offset);
    LLVM_DEBUG(dbgs() << "auto-lds: offset " << *Offset << " range " << Range
                      << "\n");
    APInt MaxStart(Range.getBitWidth(), UINT32_MAX - 15ULL);
    if (Range.isWrappedSet() || Range.getUnsignedMax().ugt(MaxStart))
      return false;
    LLVM_DEBUG(dbgs() << "auto-lds: structural and offset match\n");
    C = std::move(T);
    return true;
  }
  return false;
}

static bool runAutoDirectLDS(Function &F, LoopInfo &LI, ScalarEvolution &SE,
                             UniformityInfo &UI, const GCNSubtarget &ST) {
  Candidate C;
  if (!findCandidate(F, LI, SE, UI, C))
    return false;
  LLVM_DEBUG(dbgs() << "auto-lds: candidate\n");

  const DataLayout &DL = F.getParent()->getDataLayout();
  SmallVector<DirectLDSWord, 256> Producers;
  SmallVector<DirectLDSWord, 256> Consumers;
  for (unsigned Lane = 0; Lane != 64; ++Lane) {
    for (unsigned I = 0; I != 4; ++I) {
      auto PO =
          evalPointerOffset(C.Stores[I]->getPointerOperand(), C.LDS, Lane, DL);
      if (!PO || *PO < 0)
        return false;
      unsigned Payload = C.Payloads[I];
      Producers.push_back({Lane, Payload, uint64_t(*PO)});
      auto It = find_if(C.Consumers, [&](LoadInst *LI) {
        return LI->getPointerOperand() == C.Stores[I]->getPointerOperand();
      });
      if (It == C.Consumers.end())
        return false;
      auto CO = evalPointerOffset((*It)->getPointerOperand(), C.LDS, Lane, DL);
      if (!CO || *CO < 0)
        return false;
      Consumers.push_back({Lane, Payload, uint64_t(*CO)});
    }
  }

  DirectLDSLayoutProof Proof{Producers, Consumers, 1024, false, false};
  uint64_t Classic = 0;
  for (Instruction &I : *C.Body)
    if (!isa<PHINode, DbgInfoIntrinsic>(&I))
      ++Classic;
  DirectLDSCostFacts Facts;
  Facts.LoopTripCount = C.TripCount;
  Facts.ClassicInstructionsPerTrip = Classic;
  // The semantic pointer split adds one per-trip offset operation. Count it
  // even when later address selection can fold part of the expression.
  Facts.DirectInstructionsPerTrip = Classic - C.Stores.size() + 1;
  Facts.SetupInstructions = 1;
  Facts.OneTimeM0SetupInstructions = 1;
  Facts.OneTimeOtherSetupInstructions = 0;
  Facts.DirectLoadsPerTrip = 1;
  Facts.ReplacedGlobalLoadInstructionsPerTrip = 1;
  Facts.ReplacedGlobalLoadBytesPerTrip = 16;
  Facts.RemovedDSWritesPerTrip = C.Stores.size();
  Facts.RemovedGlobalAddressInstructionsPerTrip = 0;
  Facts.RemovedLDSAddressInstructionsPerTrip = 0;
  Facts.RemovedWaitInstructionsPerTrip = 0;
  Facts.RemovedOtherInstructionsPerTrip = 0;
  Facts.AddedDirectLoadInstructionsPerTrip = 1;
  Facts.AddedGlobalAddressInstructionsPerTrip = 1;
  Facts.AddedLDSAddressInstructionsPerTrip = 0;
  Facts.AddedWaitInstructionsPerTrip = 0;
  Facts.AddedHazardRepairInstructionsPerTrip = 0;
  Facts.AddedM0SetupInstructionsPerTrip = 0;
  Facts.AddedOtherInstructionsPerTrip = 0;
  Facts.ResourceProofMode =
      DirectLDSResourceProofMode::GuaranteedPreRAOccupancy;
  const unsigned RemovedPayloadDwords =
      cast<FixedVectorType>(C.Producer->getType())->getNumElements();
  // Subtracting the proved uniform base from the lane-varying producer
  // pointer creates one divergent i32 offset value.
  if (!UI.isDivergentAtDef(C.Producer->getPointerOperand()) ||
      !UI.isUniformAtDef(C.GlobalBase))
    return false;
  const unsigned AddedDivergentOffsetDwords = 1;
  Facts.RemovedExclusivePayloadDwords = RemovedPayloadDwords;
  Facts.AddedDivergentOffsetDwords = AddedDivergentOffsetDwords;
  Facts.NetDivergentDwordDelta =
      int64_t(AddedDivergentOffsetDwords) - int64_t(RemovedPayloadDwords);

  const unsigned TargetMaxWaves = ST.getMaxWavesPerEU();
  const auto Requested = AMDGPU::getIntegerPairAttribute(
      F, "amdgpu-waves-per-eu", {0, 0}, /*OnlyFirstRequired=*/true);
  const auto FlatWorkGroupSizes = ST.getFlatWorkGroupSizes(F);
  if (Requested != std::pair(TargetMaxWaves, TargetMaxWaves) ||
      FlatWorkGroupSizes != std::pair(64U, 64U))
    return false;

  uint64_t StaticLDSBytes = 0;
  SmallPtrSet<GlobalVariable *, 4> LDSGlobals;
  for (Instruction &I : instructions(F))
    for (Value *Op : I.operands())
      if (Op->getType()->isPointerTy())
        if (auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Op)))
          if (GV->getAddressSpace() == 3 && LDSGlobals.insert(GV).second) {
            TypeSize Size = DL.getTypeAllocSize(GV->getValueType());
            if (Size.isScalable())
              return false;
            StaticLDSBytes =
                alignTo(StaticLDSBytes, GV->getAlign().valueOrOne());
            StaticLDSBytes += Size.getFixedValue();
          }
  if (StaticLDSBytes > UINT32_MAX)
    return false;
  const auto NonRegisterOccupancy =
      ST.getOccupancyWithWorkGroupSizes(StaticLDSBytes, FlatWorkGroupSizes);
  const auto Effective =
      ST.getEffectiveWavesPerEU(Requested, FlatWorkGroupSizes, StaticLDSBytes);
  if (NonRegisterOccupancy.second != TargetMaxWaves || Effective != Requested)
    return false;

  Facts.TargetMaxOccupancyWaves = TargetMaxWaves;
  Facts.EffectiveOccupancyWaves = Effective.first;
  Facts.NonRegisterOccupancyWaves = NonRegisterOccupancy.second;
  Facts.MaxVGPRsAtTargetOccupancy = ST.getMaxNumVGPRs(F);
  Facts.MaxSGPRsAtTargetOccupancy = ST.getMaxNumSGPRs(F);
  const auto RegisterBudgetOccupancy =
      ST.computeOccupancy(F, StaticLDSBytes, *Facts.MaxSGPRsAtTargetOccupancy,
                          *Facts.MaxVGPRsAtTargetOccupancy);
  if (RegisterBudgetOccupancy.second != TargetMaxWaves)
    return false;
  Facts.RegisterBudgetOccupancyWaves = RegisterBudgetOccupancy.second;
  LLVM_DEBUG(
      dbgs() << "auto-lds: resources max-waves=" << TargetMaxWaves
             << " effective=" << Effective.first << ',' << Effective.second
             << " nonreg=" << NonRegisterOccupancy.first << ','
             << NonRegisterOccupancy.second
             << " budget=" << RegisterBudgetOccupancy.first << ','
             << RegisterBudgetOccupancy.second << " lds=" << StaticLDSBytes
             << " max-vgpr=" << *Facts.MaxVGPRsAtTargetOccupancy
             << " max-sgpr=" << *Facts.MaxSGPRsAtTargetOccupancy
             << " removed-payload-dwords=" << RemovedPayloadDwords
             << " added-divergent-dwords=" << AddedDivergentOffsetDwords
             << "\n");
  auto Profit = evaluateDirectLDSProfitability("gfx90a", 64, 16, Proof, Facts);
  LLVM_DEBUG(dbgs() << "auto-lds: profit "
                    << getDirectLDSProfitReasonName(Profit.Reason)
                    << " layout=" << unsigned(Profit.LayoutMatch) << "\n");
  if (!Profit.IsProfitable)
    return false;

  IRBuilder<> B(C.Producer);
  Value *PointerInt =
      B.CreatePtrToInt(C.Producer->getPointerOperand(), B.getInt64Ty());
  Value *BaseInt = B.CreatePtrToInt(C.GlobalBase, B.getInt64Ty());
  Value *Offset32 =
      B.CreateTrunc(B.CreateSub(PointerInt, BaseInt), B.getInt32Ty());
  Function *Intr = Intrinsic::getOrInsertDeclaration(
      F.getParent(), Intrinsic::amdgcn_global_load_lds_base);
  B.CreateCall(Intr,
               {C.GlobalBase, Offset32, C.LDS, B.getInt32(16), B.getInt32(0)});

  SmallVector<Instruction *, 4> Extracts;
  for (User *U : C.Producer->users())
    Extracts.push_back(cast<Instruction>(U));
  for (StoreInst *SI : C.Stores)
    SI->eraseFromParent();
  for (Instruction *I : Extracts)
    I->eraseFromParent();
  C.Producer->eraseFromParent();
  return true;
}

} // end anonymous namespace

char AMDGPUCFGV2PublicationLegacy::ID = 0;
INITIALIZE_PASS_BEGIN(AMDGPUCFGV2PublicationLegacy, "amdgpu-cfg-v2-publication",
                      "AMDGPU experimental CFG v2 publication", false, false)
INITIALIZE_PASS_DEPENDENCY(ScalarEvolutionWrapperPass)
INITIALIZE_PASS_DEPENDENCY(UniformityInfoWrapperPass)
INITIALIZE_PASS_DEPENDENCY(AAResultsWrapperPass)
INITIALIZE_PASS_END(AMDGPUCFGV2PublicationLegacy, "amdgpu-cfg-v2-publication",
                    "AMDGPU experimental CFG v2 publication", false, false)

bool llvm::isAMDGPUCFGV2PublicationEnabled() { return DirectLDSCFGV2Atomic; }

FunctionPass *
llvm::createAMDGPUCFGV2PublicationLegacyPass(const AMDGPUTargetMachine &TM) {
  return new AMDGPUCFGV2PublicationLegacy(TM);
}

bool AMDGPUCFGV2PublicationLegacy::runOnFunction(Function &F) {
  if (DirectLDSCFGV2Atomic) {
    DominatorTree DT(F);
    PostDominatorTree PDT(F);
    return runCFGV2Publication(
        F, getAnalysis<ScalarEvolutionWrapperPass>().getSE(),
        getAnalysis<UniformityInfoWrapperPass>().getUniformityInfo(), DT, PDT,
        getAnalysis<AAResultsWrapperPass>().getAAResults(),
        *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)));
  }
  return false;
}

PreservedAnalyses
AMDGPUCFGV2PublicationPass::run(Function &F, FunctionAnalysisManager &FAM) {
  if (DirectLDSCFGV2Atomic &&
      runCFGV2Publication(
          F, FAM.getResult<ScalarEvolutionAnalysis>(F),
          FAM.getResult<UniformityInfoAnalysis>(F),
          FAM.getResult<DominatorTreeAnalysis>(F),
          FAM.getResult<PostDominatorTreeAnalysis>(F),
          FAM.getResult<AAManager>(F),
          *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)))) {
    PreservedAnalyses PA;
    PA.preserveSet<CFGAnalyses>();
    return PA;
  }
  return PreservedAnalyses::all();
}

char AMDGPUAutoDirectLDSLegacy::ID = 0;

INITIALIZE_PASS_BEGIN(AMDGPUAutoDirectLDSLegacy, DEBUG_TYPE,
                      "AMDGPU automatic staged-to-direct LDS fusion", false,
                      false)
INITIALIZE_PASS_DEPENDENCY(LoopInfoWrapperPass)
INITIALIZE_PASS_DEPENDENCY(ScalarEvolutionWrapperPass)
INITIALIZE_PASS_DEPENDENCY(UniformityInfoWrapperPass)
INITIALIZE_PASS_END(AMDGPUAutoDirectLDSLegacy, DEBUG_TYPE,
                    "AMDGPU automatic staged-to-direct LDS fusion", false,
                    false)

FunctionPass *
llvm::createAMDGPUAutoDirectLDSLegacyPass(const AMDGPUTargetMachine &TM) {
  return new AMDGPUAutoDirectLDSLegacy(TM);
}

bool AMDGPUAutoDirectLDSLegacy::runOnFunction(Function &F) {
  LoopInfo &LI = getAnalysis<LoopInfoWrapperPass>().getLoopInfo();
  ScalarEvolution &SE = getAnalysis<ScalarEvolutionWrapperPass>().getSE();
  UniformityInfo &UI =
      getAnalysis<UniformityInfoWrapperPass>().getUniformityInfo();
  if (DirectLDSDiagnostic || DirectLDSCFGV2Atomic) {
    DominatorTree DT(F);
    PostDominatorTree PDT(F);
    SmallVector<LoadInst *, 24> AtomicProducers;
    bool Matched = analyzeCFGV2(F, SE, UI, DT, PDT, DirectLDSDiagnostic,
                                &AtomicProducers);
    if (DirectLDSCFGV2Atomic && Matched && hasWellFormedWavesPerEUSyntax(F))
      validateCFGV2AtomicPrerequisites(
          F, SE, UI, DT,
          *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)),
          AtomicProducers);
  }
  if (!hasWellFormedWavesPerEUSyntax(F))
    return false;
  return runAutoDirectLDS(
      F, LI, SE, UI,
      *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)));
}

PreservedAnalyses AMDGPUAutoDirectLDSPass::run(Function &F,
                                               FunctionAnalysisManager &FAM) {
  LoopInfo &LI = FAM.getResult<LoopAnalysis>(F);
  ScalarEvolution &SE = FAM.getResult<ScalarEvolutionAnalysis>(F);
  UniformityInfo &UI = FAM.getResult<UniformityInfoAnalysis>(F);
  if (DirectLDSDiagnostic || DirectLDSCFGV2Atomic) {
    SmallVector<LoadInst *, 24> AtomicProducers;
    bool Matched = analyzeCFGV2(
        F, SE, UI, FAM.getResult<DominatorTreeAnalysis>(F),
        FAM.getResult<PostDominatorTreeAnalysis>(F), DirectLDSDiagnostic,
        &AtomicProducers);
    if (DirectLDSCFGV2Atomic && Matched && hasWellFormedWavesPerEUSyntax(F))
      validateCFGV2AtomicPrerequisites(
          F, SE, UI, FAM.getResult<DominatorTreeAnalysis>(F),
          *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)),
          AtomicProducers);
  }
  if (!hasWellFormedWavesPerEUSyntax(F))
    return PreservedAnalyses::all();
  if (!runAutoDirectLDS(
          F, LI, SE, UI,
          *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F))))
    return PreservedAnalyses::all();
  PreservedAnalyses PA;
  PA.preserveSet<CFGAnalyses>();
  return PA;
}
