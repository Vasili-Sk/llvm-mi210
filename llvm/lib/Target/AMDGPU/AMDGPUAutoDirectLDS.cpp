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
#include "llvm/Analysis/ConstantFolding.h"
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
#include "llvm/Support/ErrorHandling.h"
#include "llvm/Target/CGPassBuilderOption.h"
#include "llvm/Transforms/Utils/Cloning.h"
#include "llvm/Transforms/Utils/ValueMapper.h"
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
                                      int64_t ScalarValue = 0,
                                      bool AllowLoopU24 = false) {
  if (V == Scalar)
    return ScalarValue;
  if (auto *C = dyn_cast<ConstantInt>(V))
    return C->getBitWidth() <= 64 ? std::optional<int64_t>(C->getSExtValue())
                                  : std::nullopt;
  if (auto *II = dyn_cast<IntrinsicInst>(V)) {
    if (II->getIntrinsicID() == Intrinsic::amdgcn_workitem_id_x)
      return Lane;
    if (AllowLoopU24 && II->getIntrinsicID() == Intrinsic::amdgcn_mul_u24) {
      auto A = evalInt(II->getArgOperand(0), Lane, Scalar, ScalarValue, true);
      auto B = evalInt(II->getArgOperand(1), Lane, Scalar, ScalarValue, true);
      if (A && B)
        return ((APInt(32, uint64_t(*A)) & APInt(32, 0xffffff)) *
                (APInt(32, uint64_t(*B)) & APInt(32, 0xffffff)))
            .getSExtValue();
    }
    return std::nullopt;
  }
  auto *I = dyn_cast<Instruction>(V);
  if (!I)
    return std::nullopt;
  if (auto *Cast = dyn_cast<CastInst>(I)) {
    if (!Cast->getSrcTy()->isIntegerTy() || !Cast->getDestTy()->isIntegerTy())
      return std::nullopt;
    auto X =
        evalInt(Cast->getOperand(0), Lane, Scalar, ScalarValue, AllowLoopU24);
    unsigned Src = Cast->getSrcTy()->getIntegerBitWidth();
    unsigned Dst = Cast->getDestTy()->getIntegerBitWidth();
    if (!X || Src > 64 || Dst > 64)
      return std::nullopt;
    APInt Bits(Src, uint64_t(*X), false, true);
    if (Cast->getOpcode() == Instruction::ZExt)
      return Bits.zext(Dst).getSExtValue();
    if (Cast->getOpcode() == Instruction::SExt)
      return Bits.sext(Dst).getSExtValue();
    if (Cast->getOpcode() == Instruction::Trunc)
      return Bits.trunc(Dst).getSExtValue();
    return std::nullopt;
  }
  if (auto *BO = dyn_cast<BinaryOperator>(I)) {
    if (!BO->getType()->isIntegerTy() ||
        BO->getType()->getIntegerBitWidth() > 64)
      return std::nullopt;
    auto A =
        evalInt(BO->getOperand(0), Lane, Scalar, ScalarValue, AllowLoopU24);
    auto B =
        evalInt(BO->getOperand(1), Lane, Scalar, ScalarValue, AllowLoopU24);
    if (!A || !B)
      return std::nullopt;
    // Enumerate LLVM bitvectors, not overflowing host signed arithmetic.
    unsigned Width = BO->getType()->getIntegerBitWidth();
    APInt L(Width, uint64_t(*A), false, true),
        R(Width, uint64_t(*B), false, true);
    switch (BO->getOpcode()) {
    case Instruction::Add:
      return (L + R).getSExtValue();
    case Instruction::Sub:
      return (L - R).getSExtValue();
    case Instruction::Mul:
      return (L * R).getSExtValue();
    case Instruction::Shl:
    case Instruction::LShr:
      if (R.uge(Width))
        return std::nullopt;
      return (BO->getOpcode() == Instruction::Shl ? L.shl(R.getZExtValue())
                                                  : L.lshr(R.getZExtValue()))
          .getSExtValue();
    case Instruction::And:
      return (L & R).getSExtValue();
    case Instruction::Or:
      return (L | R).getSExtValue();
    case Instruction::Xor:
      return (L ^ R).getSExtValue();
    default:
      return std::nullopt;
    }
  }
  return std::nullopt;
}

static std::optional<int64_t>
evalPointerOffset(Value *Ptr, const Value *Base, unsigned Lane,
                  const DataLayout &DL, Value *Scalar = nullptr,
                  int64_t ScalarValue = 0, bool AllowLoopU24 = false) {
  if (Ptr == Base)
    return 0;
  auto *GEP = dyn_cast<GEPOperator>(Ptr);
  if (!GEP)
    return std::nullopt;
  auto Result = evalPointerOffset(GEP->getPointerOperand(), Base, Lane, DL,
                                  Scalar, ScalarValue, AllowLoopU24);
  if (!Result)
    return std::nullopt;
  unsigned Bits = DL.getIndexSizeInBits(GEP->getPointerAddressSpace());
  if (Bits > 64)
    return std::nullopt;
  APInt Offset(Bits, uint64_t(*Result), false, true);
  auto GTI = gep_type_begin(GEP);
  for (Value *Index : GEP->indices()) {
    if (StructType *ST = GTI.getStructTypeOrNull()) {
      auto *CI = dyn_cast<ConstantInt>(Index);
      if (!CI)
        return std::nullopt;
      Offset += APInt(
          Bits, DL.getStructLayout(ST)->getElementOffset(CI->getZExtValue()),
          false, true);
    } else {
      auto N = evalInt(Index, Lane, Scalar, ScalarValue, AllowLoopU24);
      if (!N)
        return std::nullopt;
      TypeSize Size = DL.getTypeAllocSize(GTI.getIndexedType());
      if (Size.isScalable())
        return std::nullopt;
      Offset += APInt(Bits, uint64_t(*N), false, true) *
                APInt(Bits, Size.getFixedValue(), false, true);
    }
    ++GTI;
  }
  return Offset.getSExtValue();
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
  if (auto *D = dyn_cast<SCEVUDivExpr>(S))
    return isa<SCEVConstant>(D->getRHS()) && !D->getRHS()->isZero() &&
           isAvailableUniformSCEV(D->getLHS(), P, UI, DT, RequireUniform);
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
  if (auto *D = dyn_cast<SCEVUDivExpr>(S))
    return Range.intersectWith(
        getCFGV2ResidualRange(D->getLHS(), F, SE)
            .udiv(getCFGV2ResidualRange(D->getRHS(), F, SE)));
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
  bool Repeated = false;
  SmallVector<PHINode *, 6> PayloadPhis;
};

// Check the full write-publication interval, not only delayed source reads.
// Every permitted source read must already have its address and motion proof.
static StringRef checkCFGV2PublicationWindow(Instruction *FirstStore,
                                             Instruction *PublishRelease,
                                             ArrayRef<StoreInst *> Stores,
                                             ArrayRef<LoadInst *> Loads) {
  for (Instruction *I = FirstStore; I != PublishRelease; I = I->getNextNode()) {
    if (auto *Store = dyn_cast<StoreInst>(I)) {
      if (Store->isSimple() && is_contained(Stores, Store))
        continue;
      return "publication-window-memory-effect";
    }
    if (auto *Load = dyn_cast<LoadInst>(I)) {
      if (Load->isSimple() && Load->getPointerAddressSpace() == 1 &&
          is_contained(Loads, Load))
        continue;
      return "publication-window-memory-effect";
    }
    if (isa<DbgInfoIntrinsic>(I))
      continue;
    if (auto *Call = dyn_cast<CallBase>(I)) {
      if (isa<IntrinsicInst>(Call) && !Call->isConvergent() &&
          Call->hasFnAttr(Attribute::Speculatable) &&
          !Call->mayHaveSideEffects() && !Call->mayReadOrWriteMemory())
        continue;
      return "publication-window-call-or-order-effect";
    }
    if (isa<FenceInst>(I) || I->mayHaveSideEffects() ||
        I->mayReadOrWriteMemory())
      return "publication-window-call-or-order-effect";
  }
  return {};
}

static StringRef proveCFGV2DelayedRead(LoadInst *L, Instruction *InsertBefore,
                                       DominatorTree &DT, AAResults &AA,
                                       SyncScope::ID Scope) {
  if (!DT.dominates(L, InsertBefore) ||
      !DT.dominates(L->getPointerOperand(), InsertBefore))
    return "unavailable-publication-address";
  // Ordinary loads have no ordering of their own. Check every crossed
  // instruction, including fence synchronization effects, with actual AA.
  // The original readonly+noalias argument permits AA to prove invariance.
  // No local-write scan can replace that fact for external synchronization.
  MemoryLocation Location = MemoryLocation::get(L);
  for (Instruction *I = L->getNextNode(); I != InsertBefore;
       I = I->getNextNode()) {
    if (!I)
      return "unreachable-publication-point";
    if (auto *Other = dyn_cast<LoadInst>(I))
      if (!Other->isSimple())
        return "forbidden-memory-order-boundary";
    if (auto *Other = dyn_cast<StoreInst>(I))
      if (!Other->isSimple())
        return "forbidden-memory-order-boundary";
    if (auto *Fence = dyn_cast<FenceInst>(I))
      if (Fence->getSyncScopeID() != Scope ||
          (Fence->getOrdering() != AtomicOrdering::Acquire &&
           Fence->getOrdering() != AtomicOrdering::Release))
        return "forbidden-memory-order-boundary";
    if (auto *Call = dyn_cast<CallBase>(I)) {
      auto *II = dyn_cast<IntrinsicInst>(Call);
      if (!II || (Call->mayHaveSideEffects() &&
                  II->getIntrinsicID() != Intrinsic::amdgcn_s_barrier))
        return "unknown-motion-side-effect";
    }
    if (isModSet(AA.getModRefInfo(I, Location)))
      return isa<FenceInst>(I) ? "unproved-fence-source-invariance"
                               : "possibly-aliasing-source-write";
  }
  // An alias-scope label or an ABI offset cannot identify this argument.
  auto *Arg = dyn_cast<Argument>(getUnderlyingObject(L->getPointerOperand()));
  if (!Arg || !Arg->hasNoAliasAttr() || !Arg->onlyReadsMemory())
    return "unavailable-readonly-noalias-provenance";
  return {};
}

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
    if (StringRef R =
            proveCFGV2DelayedRead(L, Events.InsertBefore, DT, AA, Scope);
        !R.empty())
      return Reject(R);
    Plan.Producers.push_back(P);
  }
  FailedProducer = UINT_MAX;
  for (unsigned S = 0; S != Plan.Stages.size(); ++S) {
    if (StringRef R = checkCFGV2PublicationWindow(
            Stores[S * 24], Plan.Stages[S].PublishRelease,
            ArrayRef(Stores).slice(S * 24, 24), Loads);
        !R.empty())
      return Reject(R);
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
  if (Plan && !Plan->Repeated) {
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
         << "\",\"cost_units\":\""
         << (Plan && Plan->Repeated
                 ? "whole-dynamic-loop-instructions-per-wave"
                 : "whole-finite-region-instructions-per-wave")
         << "\",\"instruction_bounds\":{";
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
  if (Plan && !Plan->Repeated)
    errs() << Plan->Producers.size() * 2;
  else
    errs() << "null";
  errs() << ",\"known_added_upper_subtotal\":";
  if (Plan && !Plan->Repeated)
    errs() << Plan->Producers.size() * 2;
  else
    errs() << "null";
  errs() << ",\"saving_lower_bound\":null,"
            "\"prefetch_performance\":\"unpriced\",\"payload_peak_ir_dwords\":";
  if (Plan && !Plan->Repeated)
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
  if (auto *D = dyn_cast<SCEVUDivExpr>(S))
    return isa<SCEVConstant>(D->getRHS()) && !D->getRHS()->isZero() &&
           canExpandCFGV2Address(D->getLHS());
  if (isa<SCEVAddExpr, SCEVMulExpr>(S)) {
    for (const SCEV *Op : cast<SCEVNAryExpr>(S)->operands())
      if (!canExpandCFGV2Address(Op))
        return false;
    return true;
  }
  return false;
}

static bool isCFGV2AddressAvailableAt(const SCEV *S, Instruction *At,
                                      DominatorTree &DT) {
  if (auto *U = dyn_cast<SCEVUnknown>(S)) {
    auto *I = dyn_cast<Instruction>(U->getValue());
    return !I || DT.dominates(I, At);
  }
  if (isa<SCEVConstant>(S))
    return true;
  if (auto *C = dyn_cast<SCEVIntegralCastExpr>(S))
    return isCFGV2AddressAvailableAt(C->getOperand(), At, DT);
  if (auto *D = dyn_cast<SCEVUDivExpr>(S))
    return isCFGV2AddressAvailableAt(D->getLHS(), At, DT) &&
           isCFGV2AddressAvailableAt(D->getRHS(), At, DT);
  if (isa<SCEVAddExpr, SCEVMulExpr>(S))
    return llvm::all_of(cast<SCEVNAryExpr>(S)->operands(), [&](const SCEV *Op) {
      return isCFGV2AddressAvailableAt(Op, At, DT);
    });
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
  } else if (auto *D = dyn_cast<SCEVUDivExpr>(S)) {
    V = B.CreateUDiv(expandCFGV2Address(D->getLHS(), B, Cache),
                     expandCFGV2Address(D->getRHS(), B, Cache));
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

static bool emitCFGV2Publication(Function &F, const CFGV2PublicationPlan &Plan,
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
  return true;
}

static bool applyCFGV2Publication(Function &F, const CFGV2PublicationPlan &Plan,
                                  DominatorTree &DT) {
  if (!emitCFGV2Publication(F, Plan, DT))
    return false;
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

// A coupled K-fragment pair is the smallest complete CK b128 remap. Each
// transport reads four words, two of which feed the original vectors. The
// other two are explicitly unused transport, not a dead DS operation.
struct CFGV2B128Pair {
  std::array<LoadInst *, 2> Reads{};
  unsigned Stage = 0, Repeat = 0;
  bool IsB = false;
};
struct CFGV2B128Plan {
  CFGV2PublicationPlan Publication;
  SmallVector<CFGV2B128Pair, 24> Pairs;
};

static unsigned ckB128Byte(unsigned Row, unsigned K0) {
  // CK gfx9 LDS descriptor: MLdsLayer=128/KPerBlock=2, then XOR.
  return 128 * (Row >> 1) + 16 * ((2 * K0 + (Row & 1)) ^ ((Row >> 1) & 7));
}

static unsigned ckB128ReaderByte(unsigned T, unsigned Site) {
  unsigned Lane = T & 63, Wave = T / 64;
  bool IsB = Site >= 8;
  unsigned Repeat = IsB ? (Site - 8) / 2 : Site / 2;
  unsigned Row = (2 * Repeat + (IsB ? Wave % 2 : Wave / 2)) * 32 + (Lane & 31);
  return (IsB ? 16384 : 0) + ckB128Byte(Row, 2 * (Lane >> 5) + Site % 2);
}

// One actual CK Interwave-v2 Full-tail loop. IV counts K64 stages (step two),
// not body executions. The guard bounds body executions to [1,64].
struct CFGV2B128Loop {
  BasicBlock *Preheader = nullptr, *Body = nullptr, *Drain = nullptr;
  PHINode *IV = nullptr;
};

static std::optional<CFGV2B128Loop> proveCFGV2B128Loop(Function &F,
                                                       UniformityInfo &UI,
                                                       DominatorTree &DT,
                                                       PostDominatorTree &PDT) {
  if (F.size() != 5)
    return std::nullopt;
  auto *Guard = dyn_cast<CondBrInst>(F.getEntryBlock().getTerminator());
  if (!Guard)
    return std::nullopt;
  BasicBlock *Return = Guard->getSuccessor(0);
  BasicBlock *Preheader = Guard->getSuccessor(1);
  if (Return->size() != 1 || !isa<ReturnInst>(Return->getTerminator()))
    return std::nullopt;
  auto *Enter = dyn_cast<UncondBrInst>(Preheader->getTerminator());
  if (!Enter || !Preheader->getSinglePredecessor() ||
      Preheader->getSinglePredecessor() != &F.getEntryBlock())
    return std::nullopt;
  BasicBlock *Body = Enter->getSuccessor(0);
  auto *Latch = dyn_cast<CondBrInst>(Body->getTerminator());
  if (!Latch || Latch->getSuccessor(0) != Body || pred_size(Body) != 2)
    return std::nullopt;
  BasicBlock *Drain = Latch->getSuccessor(1);
  auto *Leave = dyn_cast<UncondBrInst>(Drain->getTerminator());
  if (!Leave || Leave->getSuccessor(0) != Return ||
      Drain->getSinglePredecessor() != Body || pred_size(Return) != 2 ||
      !DT.dominates(Preheader, Body) || !DT.dominates(Body, Drain) ||
      !PDT.dominates(Drain, Body) || !PDT.dominates(Return, &F.getEntryBlock()))
    return std::nullopt;
  auto *Cmp = dyn_cast<ICmpInst>(Latch->getCondition());
  if (!Cmp || Cmp->getPredicate() != ICmpInst::ICMP_ULT)
    return std::nullopt;
  Value *IVValue = nullptr, *Trip = nullptr;
  if (!match(Cmp->getOperand(0), m_Add(m_Value(IVValue), m_SpecificInt(2))) ||
      !match(Cmp->getOperand(1), m_Shl(m_Value(Trip), m_SpecificInt(1))))
    return std::nullopt;
  auto *IV = dyn_cast<PHINode>(IVValue);
  auto *TripArg = dyn_cast<Argument>(Trip);
  if (!IV || IV->getParent() != Body || !IV->getType()->isIntegerTy(64) ||
      IV->getNumIncomingValues() != 2 || !TripArg ||
      !TripArg->getType()->isIntegerTy(64) || !UI.isUniformAtDef(IV) ||
      !UI.isUniformAtDef(Trip) ||
      !match(IV->getIncomingValueForBlock(Preheader), m_Zero()) ||
      IV->getIncomingValueForBlock(Body) != Cmp->getOperand(0))
    return std::nullopt;
  auto *GCmp = dyn_cast<ICmpInst>(Guard->getCondition());
  ConstantInt *Bias = nullptr, *Bound = nullptr;
  if (!GCmp ||
      !match(GCmp->getOperand(0),
             m_Add(m_Specific(Trip), m_ConstantInt(Bias))) ||
      !(Bound = dyn_cast<ConstantInt>(GCmp->getOperand(1))))
    return std::nullopt;
  auto Allowed = ConstantRange::makeExactICmpRegion(GCmp->getInversePredicate(),
                                                    Bound->getValue())
                     .subtract(Bias->getValue());
  if (Allowed != ConstantRange(APInt(64, 1), APInt(64, 65)))
    return std::nullopt;
  // No new no-wrap claim: the actual guarded IV is 0,2,...,2*T; T<=64.
  // Thus both the latch and all stage displacements are exact in i64.
  return CFGV2B128Loop{Preheader, Body, Drain, IV};
}

// Keep a dominating original uniform pointer as an SSA value. In particular,
// do not expand its AddRec outside the iteration that defines that pointer.
static std::optional<CFGV2AddressProof>
proveCFGV2B128LoopAddress(LoadInst &L, ScalarEvolution &SE, UniformityInfo &UI,
                          DominatorTree &DT, StringRef &Reason) {
  if (auto P = proveCFGV2Address(L, SE, UI, DT, Reason))
    return P;
  const DataLayout &DL = L.getDataLayout();
  if (L.getPointerAddressSpace() != 1 || DL.getIndexSizeInBits(1) != 64 ||
      DL.isNonIntegralPointerType(L.getPointerOperandType()))
    return std::nullopt;
  for (Value *V = L.getPointerOperand();
       auto *G = dyn_cast<GetElementPtrInst>(V); V = G->getPointerOperand()) {
    if (!UI.isUniformAtDef(G) || !DT.dominates(G, &L))
      continue;
    const SCEV *Offset =
        SE.getMinusSCEV(SE.getSCEV(L.getPointerOperand()), SE.getSCEV(G));
    if (!Offset->getType()->isIntegerTy(64) ||
        !isAvailableUniformSCEV(Offset, L, UI, DT, false) ||
        !SE.getMinusSCEV(SE.getSCEV(L.getPointerOperand()),
                         SE.getAddExpr(SE.getSCEV(G), Offset))
             ->isZero() ||
        L.getAlign() < Align(16))
      continue;
    uint64_t Min = UINT64_MAX, Max = 0;
    bool Exact = true;
    // The evaluator has no scalar substitution here. Only supported lane
    // expressions and constants can succeed. It cannot sample an IV or an
    // arbitrary argument. Each GEP uses the actual address-space index width.
    for (unsigned T = 0; T != 256; ++T) {
      auto Byte =
          evalPointerOffset(L.getPointerOperand(), G, T, DL, nullptr, 0, true);
      if (!Byte || *Byte < 0 || uint64_t(*Byte) > UINT32_MAX - 15ULL ||
          *Byte % 16) {
        Exact = false;
        break;
      }
      Min = std::min(Min, uint64_t(*Byte));
      Max = std::max(Max, uint64_t(*Byte));
    }
    if (Exact)
      return CFGV2AddressProof{SE.getUnknown(G), Offset, Min, Max};
  }
  return std::nullopt;
}

static std::optional<CFGV2B128Plan>
buildCFGV2B128Plan(Function &F, ScalarEvolution &SE, UniformityInfo &UI,
                   DominatorTree &DT, PostDominatorTree &PDT, AAResults &AA,
                   const GCNSubtarget &ST, bool LoopBackend,
                   StringRef &Reason) {
  auto Reject = [&](StringRef R) -> std::optional<CFGV2B128Plan> {
    Reason = R;
    return std::nullopt;
  };
  const bool Repeated = F.size() != 1;
  if (Repeated && !LoopBackend)
    return Reject("unsupported-b128-loop-backend");
  const auto Loop = Repeated ? proveCFGV2B128Loop(F, UI, DT, PDT)
                             : std::optional<CFGV2B128Loop>();
  if (Repeated && !Loop)
    return Reject("unsupported-b128-loop-form");
  if (ST.getCPU() != "gfx90a" || ST.getWavefrontSize() != 64 ||
      AMDGPU::getIntegerPairAttribute(F, "amdgpu-flat-work-group-size", {0, 0},
                                      true)
              .second != 256)
    return Reject("unsupported-b128-region");
  const auto Layout = DirectLDSLayout::create("gfx90a", 64, 16);
  const DataLayout &DL = F.getDataLayout();
  CFGV2B128Plan Result;
  auto &Plan = Result.Publication;
  Plan.Repeated = Repeated;
  SmallVector<LoadInst *, 24> Loads;
  SmallVector<StoreInst *, 24> Stores;
  SmallVector<LoadInst *, 48> Reads;
  SmallVector<Instruction *, 8> Barriers;
  unsigned Fences = 0, MFMA = 0;
  auto IsVector = [](Type *T) {
    auto *V = dyn_cast<FixedVectorType>(T);
    return V && V->getNumElements() == 4 &&
           V->getElementType()->isIntegerTy(32);
  };
  for (Instruction &I : instructions(F)) {
    Plan.Ordinal[&I] = Plan.Ordinal.size();
    Value *Ptr = nullptr;
    if (isa<AllocaInst>(I))
      return Reject("unsupported-b128-private-memory");
    if (auto *L = dyn_cast<LoadInst>(&I)) {
      if (!L->isSimple() || L->getMetadata(LLVMContext::MD_nontemporal) ||
          !IsVector(L->getType()) || L->getAlign() < Align(16))
        return Reject("unsupported-b128-load");
      if (L->getPointerAddressSpace() == 1)
        Loads.push_back(L);
      else if (L->getPointerAddressSpace() == 3) {
        Reads.push_back(L);
        Ptr = L->getPointerOperand();
      } else
        return Reject("unsupported-b128-load-space");
    }
    if (auto *S = dyn_cast<StoreInst>(&I)) {
      if (!S->isSimple() || S->getMetadata(LLVMContext::MD_nontemporal))
        return Reject("unsupported-b128-store");
      if (S->getPointerAddressSpace() == 3) {
        if (!IsVector(S->getValueOperand()->getType()) ||
            S->getAlign() < Align(16))
          return Reject("unsupported-b128-producer-store");
        Stores.push_back(S);
        Ptr = S->getPointerOperand();
      } else if (S->getPointerAddressSpace() != 1)
        return Reject("unsupported-b128-store-space");
    }
    if (Ptr) {
      auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Ptr));
      if (!GV || (Plan.Tile && Plan.Tile != GV))
        return Reject("unknown-b128-destination-alias");
      Plan.Tile = GV;
    }
    if (isa<FenceInst>(I))
      ++Fences;
    if (auto *Call = dyn_cast<CallBase>(&I)) {
      auto *II = dyn_cast<IntrinsicInst>(Call);
      if (!II)
        return Reject("unknown-b128-call");
      switch (II->getIntrinsicID()) {
      case Intrinsic::amdgcn_s_barrier:
        Barriers.push_back(II);
        break;
      case Intrinsic::amdgcn_mfma_i32_32x32x8i8:
        ++MFMA;
        for (unsigned N = 3; N != 6; ++N)
          if (!match(II->getArgOperand(N), m_Zero()))
            return Reject("unsupported-b128-mfma-modifiers");
        break;
      case Intrinsic::amdgcn_workitem_id_x:
      case Intrinsic::amdgcn_workgroup_id_x:
        break;
      default:
        if (!isa<DbgInfoIntrinsic>(II) &&
            (II->isConvergent() || !II->hasFnAttr(Attribute::Speculatable) ||
             II->mayHaveSideEffects() || II->mayReadOrWriteMemory()))
          return Reject("unclassified-b128-effect");
      }
    }
  }
  if (!Plan.Tile || Loads.size() != 24 || Stores.size() != 24 ||
      Reads.size() != 48 || Barriers.size() != 8 || Fences != 16 || MFMA != 256)
    return Reject("incomplete-b128-events");
  if (Repeated) {
    for (unsigned S = 0; S != 4; ++S) {
      auto *StoreBlock = S == 0   ? Loop->Preheader
                         : S == 3 ? Loop->Drain
                                  : Loop->Body;
      auto *ReadBlock = S < 2 ? Loop->Body : Loop->Drain;
      auto *LoadBlock = S < 2 ? Loop->Preheader : Loop->Body;
      if (llvm::any_of(ArrayRef(Stores).slice(6 * S, 6),
                       [&](auto *I) { return I->getParent() != StoreBlock; }) ||
          llvm::any_of(ArrayRef(Reads).slice(12 * S, 12),
                       [&](auto *I) { return I->getParent() != ReadBlock; }) ||
          llvm::any_of(ArrayRef(Loads).slice(6 * S, 6),
                       [&](auto *I) { return I->getParent() != LoadBlock; }) ||
          Barriers[2 * S]->getParent() != ReadBlock ||
          Barriers[2 * S + 1]->getParent() != ReadBlock)
        return Reject("unproved-b128-loop-event-placement");
    }
  }
  auto Size = DL.getTypeAllocSize(Plan.Tile->getValueType());
  if (Size.isScalable() || Size.getFixedValue() != 24576 ||
      Plan.Tile->getAlign().valueOrOne() < Align(16) ||
      DL.getIndexSizeInBits(3) != 32 ||
      DL.isNonIntegralPointerType(Plan.Tile->getType()))
    return Reject("unsupported-b128-tile");
  SmallVector<Value *, 32> Worklist{Plan.Tile};
  SmallPtrSet<Value *, 32> Seen;
  while (!Worklist.empty()) {
    Value *V = Worklist.pop_back_val();
    if (!Seen.insert(V).second)
      continue;
    for (User *U : V->users()) {
      if (isa<GetElementPtrInst>(U) ||
          (isa<ConstantExpr>(U) &&
           cast<ConstantExpr>(U)->getOpcode() == Instruction::GetElementPtr)) {
        Worklist.push_back(cast<Value>(U));
        continue;
      }
      if (auto *L = dyn_cast<LoadInst>(U))
        if (L->getFunction() == &F && L->getPointerOperand() == V &&
            is_contained(Reads, L))
          continue;
      if (auto *S = dyn_cast<StoreInst>(U))
        if (S->getFunction() == &F && S->getPointerOperand() == V &&
            is_contained(Stores, S))
          continue;
      return Reject("escaping-b128-tile");
    }
  }
  const auto Scope = F.getContext().getOrInsertSyncScopeID("workgroup");
  for (unsigned S = 0; S != 4; ++S) {
    auto *PB = Barriers[2 * S], *CB = Barriers[2 * S + 1];
    auto *PR = dyn_cast_or_null<FenceInst>(PB->getPrevNode());
    auto *PA = dyn_cast_or_null<FenceInst>(PB->getNextNode());
    auto *CR = dyn_cast_or_null<FenceInst>(CB->getPrevNode());
    auto *CA = dyn_cast_or_null<FenceInst>(CB->getNextNode());
    auto IsFence = [&](FenceInst *I, AtomicOrdering O) {
      return I && I->getSyncScopeID() == Scope && I->getOrdering() == O;
    };
    if (!IsFence(PR, AtomicOrdering::Release) ||
        !IsFence(PA, AtomicOrdering::Acquire) ||
        !IsFence(CR, AtomicOrdering::Release) ||
        !IsFence(CA, AtomicOrdering::Acquire))
      return Reject("unsupported-publication-fence-order");
    unsigned FS = Plan.Ordinal[Stores[S * 6]],
             LS = Plan.Ordinal[Stores[S * 6 + 5]];
    unsigned FR = Plan.Ordinal[Reads[S * 12]],
             LR = Plan.Ordinal[Reads[S * 12 + 11]];
    if (!(LS < Plan.Ordinal[PR] && Plan.Ordinal[PA] < FR &&
          LR < Plan.Ordinal[CR]) ||
        (S && Plan.Ordinal[Plan.Stages.back().ConsumeAcquire] >= FS))
      return Reject("overlapping-b128-destination-lifetime");
    unsigned FL = UINT_MAX, LL = 0, StageMFMA = 0;
    Instruction *MathEnd =
        S == 3 ? Stores[18]->getParent()->getTerminator() : Stores[(S + 1) * 6];
    for (Instruction *I = PA->getNextNode(); I != MathEnd;
         I = I->getNextNode()) {
      if (isa<StoreInst>(I) &&
          cast<StoreInst>(I)->getPointerAddressSpace() == 3)
        return Reject("b128-reader-window-write");
      if (auto *II = dyn_cast<IntrinsicInst>(I))
        StageMFMA +=
            II->getIntrinsicID() == Intrinsic::amdgcn_mfma_i32_32x32x8i8;
    }
    if (StageMFMA != 64)
      return Reject("incomplete-b128-mfma-stage");
    // Prove the actual old vector stores form one bijective 24576-byte tile.
    std::array<int, 6144> Writers, NativeWriters;
    Writers.fill(-1);
    NativeWriters.fill(-1);
    for (unsigned G = 0; G != 6; ++G) {
      auto *Store = Stores[S * 6 + G];
      auto *L = dyn_cast<LoadInst>(Store->getValueOperand());
      PHINode *Phi = nullptr;
      if (Repeated && S == 1) {
        Phi = dyn_cast<PHINode>(Store->getValueOperand());
        if (!Phi || Phi->getParent() != Loop->Body ||
            Phi->getNumIncomingValues() != 2 || !Phi->hasOneUse() ||
            Phi->getIncomingValueForBlock(Loop->Body) != Loads[18 + G])
          return Reject("unproved-b128-loop-payload-recurrence");
        L = dyn_cast<LoadInst>(Phi->getIncomingValueForBlock(Loop->Preheader));
        Plan.PayloadPhis.push_back(Phi);
      }
      if (!L || !is_contained(Loads, L) ||
          (!L->hasOneUse() && !(Repeated && S == 3 && L->getNumUses() == 2 &&
                                llvm::any_of(Plan.PayloadPhis, [&](PHINode *P) {
                                  return P->getIncomingValueForBlock(
                                             Loop->Body) == L;
                                }))))
        return Reject("extra-b128-producer-payload-use");
      if (Repeated && L != Loads[S * 6 + G])
        return Reject("unproved-b128-loop-producer-order");
      for (unsigned T = 0; T != 256; ++T) {
        auto Byte =
            evalPointerOffset(Store->getPointerOperand(), Plan.Tile, T, DL);
        unsigned Row = (G < 4 ? 4 : 2) * (T >> 2) + (G < 4 ? G : G - 4);
        unsigned Expected = (G < 4 ? 0 : 16384) + ckB128Byte(Row, T & 3);
        if (!Byte || *Byte != Expected || Expected + 15 >= 24576)
          return Reject("unproved-b128-producer-map");
        for (unsigned J = 0; J != 4; ++J) {
          int &Cell = Writers[(Expected + 4 * J) / 4];
          if (Cell != -1)
            return Reject("duplicate-b128-producer-word");
          Cell = (G * 256 + T) * 4 + J;
          uint64_t Native = G * 4096 + (T / 64) * Layout->getFootprintBytes() +
                            *Layout->getByteOffset(T % 64, J);
          if (Native >= 24576 || Native % 4 || NativeWriters[Native / 4] != -1)
            return Reject("duplicate-b128-native-word");
          NativeWriters[Native / 4] = Cell;
        }
      }
      StringRef R;
      auto Address = Repeated && S ? std::optional(Plan.Producers[G].Address)
                     : Repeated ? proveCFGV2B128LoopAddress(*L, SE, UI, DT, R)
                                : proveCFGV2Address(*L, SE, UI, DT, R);
      if (!Address)
        return Reject(R);
      if (!Repeated)
        if (StringRef R =
                proveCFGV2DelayedRead(L, Stores[S * 6], DT, AA, Scope);
            !R.empty())
          return Reject(R);
      if (S) {
        const SCEV *Delta =
            SE.getConstant(Type::getInt64Ty(F.getContext()), 64 * S);
        if (Repeated && S >= 2)
          Delta = SE.getAddExpr(
              Delta, SE.getMulExpr(SE.getSCEV(Loop->IV),
                                   SE.getConstant(Delta->getType(), 64)));
        if (!SE.getMinusSCEV(
                   SE.getSCEV(L->getPointerOperand()),
                   SE.getAddExpr(
                       SE.getSCEV(Plan.Producers[G].Load->getPointerOperand()),
                       Delta))
                 ->isZero())
          return Reject(Repeated ? "unproved-b128-loop-source-recurrence"
                                 : "unproved-b128-stage-source-equality");
      }
      if (Repeated && S) {
        // S1's value comes from entry on the first execution and from S3 on
        // every backedge. S2 is IV+2. The drain uses the last S3 (IV+3).
        // The exact original SCEV equations above establish all iterations.
        if (!UI.isUniformAtDef(Loop->IV) ||
            !DT.dominates(Loop->IV, Stores[S * 6]))
          return Reject("unavailable-b128-loop-displacement");
        Address->Base = SE.getAddExpr(
            Address->Base, SE.getConstant(Loop->IV->getType(), 64 * S),
            SE.getMulExpr(SE.getUnknown(Loop->IV),
                          SE.getConstant(Loop->IV->getType(), 64)));
      }
      if (!canExpandCFGV2Address(Address->Base) ||
          !canExpandCFGV2Address(Address->Residual) ||
          !isCFGV2AddressAvailableAt(Address->Base, Stores[S * 6], DT) ||
          !isCFGV2AddressAvailableAt(Address->Residual, Stores[S * 6], DT))
        return Reject("unexpandable-b128-source-address");
      CFGV2PublicationProducer P{L, *Address, {}, {}, {}, int64_t(4096 * G), S};
      P.Stores.fill(Store);
      Plan.Producers.push_back(P);
      FL = std::min(FL, Plan.Ordinal[L]);
      LL = std::max(LL, Plan.Ordinal[L]);
    }
    if (is_contained(Writers, -1) || is_contained(NativeWriters, -1))
      return Reject("incomplete-b128-producer-coverage");
    Plan.Stages.push_back(
        {Stores[S * 6], PR, PB, PA, CR, CB, CA, FL, LL, FS, LS, FR, LR});
    std::array<LoadInst *, 12> Sites{};
    std::array<unsigned, 6144> Coverage{};
    for (LoadInst *Read : ArrayRef(Reads).slice(S * 12, 12)) {
      std::optional<unsigned> Site;
      for (unsigned Q = 0; Q != 12; ++Q) {
        bool Match = true;
        for (unsigned T = 0; Match && T != 256; ++T) {
          auto Byte =
              evalPointerOffset(Read->getPointerOperand(), Plan.Tile, T, DL);
          Match = Byte && *Byte == ckB128ReaderByte(T, Q);
        }
        if (Match) {
          if (Site)
            return Reject("ambiguous-b128-reader");
          Site = Q;
        }
      }
      if (!Site || Sites[*Site])
        return Reject("missing-or-duplicate-b128-reader");
      Sites[*Site] = Read;
      for (unsigned T = 0; T != 256; ++T)
        for (unsigned J = 0; J != 4; ++J)
          ++Coverage[(ckB128ReaderByte(T, *Site) + 4 * J) / 4];
    }
    if (llvm::any_of(Sites, [](auto *R) { return !R; }) ||
        llvm::any_of(Coverage, [](unsigned N) { return N != 2; }))
      return Reject("incomplete-b128-logical-coverage");
    std::array<SmallVector<uint64_t, 24>, 256> TransportSeen;
    for (unsigned Q = 0; Q != 12; Q += 2) {
      CFGV2B128Pair Pair{
          {Sites[Q], Sites[Q + 1]}, S, Q < 8 ? Q / 2 : (Q - 8) / 2, Q >= 8};
      if (!DT.dominates(Pair.Reads[0], Pair.Reads[1]))
        return Reject("unsupported-b128-pair-order");
      for (unsigned T = 0; T != 256; ++T) {
        int I0 = Writers[ckB128ReaderByte(T, Q) / 4];
        int I1 = Writers[ckB128ReaderByte(T, Q + 1) / 4];
        unsigned G0 = unsigned(I0) / 1024, G1 = unsigned(I1) / 1024;
        unsigned T0 = (unsigned(I0) / 4) % 256, T1 = (unsigned(I1) / 4) % 256;
        if (I0 < 0 || I1 < 0 || G0 != G1 || (T0 & ~3u) != (T1 & ~3u) ||
            T1 != T0 + 1 || (T0 & 3) != 2 * ((T & 63) >> 5))
          return Reject("unproved-b128-pair-identity");
        SmallVector<uint64_t, 4> Addresses;
        for (unsigned J = 0; J != 4; ++J) {
          uint64_t Base = G0 * 4096 + (T0 / 64) * Layout->getFootprintBytes();
          uint64_t Plane = Base + *Layout->getByteOffset((T0 % 64) & ~3u, J);
          if (Plane % 16 || Plane + 15 >= 24576 ||
              is_contained(Addresses, Plane))
            return Reject("unproved-b128-transport-footprint");
          if (is_contained(TransportSeen[T], Plane))
            return Reject("duplicate-b128-stage-transport");
          TransportSeen[T].push_back(Plane);
          Addresses.push_back(Plane);
          // Check the exact inverse and arithmetic used by the IR builder,
          // independently against actual writer identities and the layout.
          unsigned Off = ckB128ReaderByte(T, Q) - (Pair.IsB ? 16384 : 0);
          unsigned HalfRow = Off >> 7;
          unsigned KLayer = ((Off >> 4) & 7) ^ (HalfRow & 7);
          unsigned Row = 2 * HalfRow + (KLayer & 1);
          unsigned K0 = KLayer >> 1;
          unsigned Producer = 4 * (Row >> (Pair.IsB ? 1 : 2)) + K0;
          uint64_t Emitted =
              (Pair.IsB ? 16384 : 0) + (Row & (Pair.IsB ? 1 : 3)) * 4096 +
              (Producer >> 6) * Layout->getFootprintBytes() +
              ((Producer >> 2) & 15) * *Layout->getByteOffset(4, 0) +
              *Layout->getByteOffset(0, J);
          if (Emitted != Plane || Producer != T0 || (K0 & 2) != (T0 & 3))
            return Reject("unproved-b128-emitted-inverse");
          // Check all sixteen accessed bytes, including unused transport.
          for (unsigned U = 0; U != 4; ++U) {
            unsigned Source = (T0 & ~3u) + U;
            if (NativeWriters[(Plane + 4 * U) / 4] !=
                int((G0 * 256 + Source) * 4 + J))
              return Reject("unproved-b128-unused-transport-footprint");
          }
          for (unsigned K = 0; K != 2; ++K) {
            unsigned Producer = K ? T1 : T0;
            auto Word =
                Layout->getSourceWord(Plane - Base + 4 * (Producer & 3));
            if (!Word || Word->Lane != Producer % 64 || Word->PayloadWord != J)
              return Reject("unproved-b128-transport-payload");
          }
        }
      }
      Result.Pairs.push_back(Pair);
    }
  }
  SmallPtrSet<LoadInst *, 32> UniqueLoads;
  for (const auto &P : Plan.Producers)
    if (!UniqueLoads.insert(P.Load).second)
      return Reject("duplicate-b128-producer-identity");
  if (Repeated) {
    if (Stores[0]->getParent() != Loop->Preheader ||
        Stores[6]->getParent() != Loop->Body ||
        Stores[12]->getParent() != Loop->Body ||
        Stores[18]->getParent() != Loop->Drain ||
        Plan.Stages[0].PublishRelease->getParent() != Loop->Body ||
        Plan.Stages[1].PublishRelease->getParent() != Loop->Body ||
        Plan.Stages[2].PublishRelease->getParent() != Loop->Drain ||
        Plan.Stages[3].PublishRelease->getParent() != Loop->Drain)
      return Reject("unproved-b128-loop-event-placement");
    // Every source is readonly+noalias across the entire function, including
    // both backedge paths. This proves sinking a prefetch never crosses a
    // possible source modification or an unclassified ordering operation.
    for (LoadInst *L : Loads) {
      auto *Arg =
          dyn_cast<Argument>(getUnderlyingObject(L->getPointerOperand()));
      if (!Arg || !Arg->hasNoAliasAttr() || !Arg->onlyReadsMemory())
        return Reject("unavailable-readonly-noalias-provenance");
      for (Instruction &I : instructions(F))
        if (isModSet(AA.getModRefInfo(&I, MemoryLocation::get(L))))
          return Reject("unproved-b128-loop-source-invariance");
    }
    for (unsigned S : {0u, 2u}) {
      if (StringRef R = checkCFGV2PublicationWindow(
              Stores[S * 6], Stores[S * 6]->getParent()->getTerminator(),
              ArrayRef(Stores).slice(S * 6, 6), Loads);
          !R.empty())
        return Reject(R);
    }
    // Stage2 is consumed at the next header OR in the full-tail drain.
    // Neither edge may observe LDS before the matching publish barrier.
    for (unsigned S : {0u, 2u})
      if (StringRef R = checkCFGV2PublicationWindow(
              &Plan.Stages[S].PublishRelease->getParent()->front(),
              Plan.Stages[S].PublishRelease, {}, Loads);
          !R.empty())
        return Reject(R);
  }
  for (unsigned S = 0; S != 4; ++S) {
    if (Repeated && (S == 0 || S == 2))
      continue;
    if (StringRef R = checkCFGV2PublicationWindow(
            Stores[S * 6], Plan.Stages[S].PublishRelease,
            ArrayRef(Stores).slice(S * 6, 6), Loads);
        !R.empty())
      return Reject(R);
  }
  return Result;
}

static void remapCFGV2B128Pairs(GlobalVariable *Tile,
                                ArrayRef<CFGV2B128Pair> Pairs) {
  auto Layout = *DirectLDSLayout::create("gfx90a", 64, 16);
  // Every footprint, pair, logical value, and expansion form was validated.
  // Reconstruct both vectors together. Each distinct b128 supplies two words.
  for (const auto &Pair : Pairs) {
    IRBuilder<> B(Pair.Reads[0]);
    Value *Off = B.CreateSub(
        B.CreatePtrToInt(Pair.Reads[0]->getPointerOperand(), B.getInt32Ty()),
        B.CreatePtrToInt(Tile, B.getInt32Ty()));
    if (Pair.IsB)
      Off = B.CreateSub(Off, B.getInt32(16384));
    Value *HalfRow = B.CreateLShr(Off, 7);
    Value *KLayer =
        B.CreateXor(B.CreateAnd(B.CreateLShr(Off, 4), B.getInt32(7)),
                    B.CreateAnd(HalfRow, B.getInt32(7)));
    Value *Row = B.CreateAdd(B.CreateMul(HalfRow, B.getInt32(2)),
                             B.CreateAnd(KLayer, B.getInt32(1)));
    Value *K0 = B.CreateLShr(KLayer, 1);
    Value *Producer = B.CreateAdd(
        B.CreateMul(B.CreateLShr(Row, Pair.IsB ? 1 : 2), B.getInt32(4)), K0);
    Value *Group = B.CreateAnd(Row, B.getInt32(Pair.IsB ? 1 : 3));
    Value *Base =
        B.CreateAdd(B.CreateMul(Group, B.getInt32(4096)),
                    B.CreateMul(B.CreateLShr(Producer, 6),
                                B.getInt32(Layout.getFootprintBytes())));
    Base = B.CreateAdd(
        Base,
        B.CreateMul(B.CreateAnd(B.CreateLShr(Producer, 2), B.getInt32(15)),
                    B.getInt32(*Layout.getByteOffset(4, 0))));
    if (Pair.IsB)
      Base = B.CreateAdd(Base, B.getInt32(16384));
    std::array<Value *, 4> Planes;
    for (unsigned J = 0; J != 4; ++J) {
      Value *Byte = B.CreateAdd(Base, B.getInt32(*Layout.getByteOffset(0, J)));
      Planes[J] = B.CreateAlignedLoad(
          Pair.Reads[0]->getType(), B.CreateGEP(B.getInt8Ty(), Tile, Byte),
          Align(16), "ck.transport");
    }
    for (unsigned K = 0; K != 2; ++K) {
      Value *V = PoisonValue::get(Pair.Reads[K]->getType());
      Value *Index = B.CreateAdd(B.CreateAnd(K0, B.getInt32(2)), B.getInt32(K));
      for (unsigned J = 0; J != 4; ++J)
        V = B.CreateInsertElement(V, B.CreateExtractElement(Planes[J], Index),
                                  B.getInt32(J));
      Pair.Reads[K]->replaceAllUsesWith(V);
    }
  }
}

static bool applyCFGV2B128Plan(Function &F, const CFGV2B128Plan &Bridge,
                               DominatorTree &DT) {
  const auto &Plan = Bridge.Publication;
  if (!emitCFGV2Publication(F, Plan, DT))
    return false;
  remapCFGV2B128Pairs(Plan.Tile, Bridge.Pairs);
  // No old memory event is removed until all 24 calls and all remaps exist.
  for (const auto &Pair : Bridge.Pairs)
    for (LoadInst *Read : Pair.Reads)
      Read->eraseFromParent();
  for (const auto &P : Plan.Producers)
    P.Stores[0]->eraseFromParent();
  for (PHINode *Phi : Plan.PayloadPhis)
    Phi->eraseFromParent();
  for (const auto &P : Plan.Producers)
    P.Load->eraseFromParent();
  return true;
}

// The actual application is a distinct domain from the V04/V05 extraction.
// Facts below are conditional on an in-kernel guard, never host promises.
struct CFGV2ActualB1IntegerRoot {
  LoadInst *Load = nullptr;
  uint32_t Byte = 0;
  uint32_t Required = 0;
  unsigned OriginalUses = 0;
};

struct CFGV2ActualB1Plan {
  SmallVector<IntrinsicInst *, 24> Raw;
  SmallVector<StoreInst *, 24> Stores;
  SmallVector<LoadInst *, 48> Reads;
  SmallVector<IntrinsicInst *, 28> Barriers;
  SmallVector<IntrinsicInst *, 256> Math;
  SmallVector<CFGV2B128Pair, 24> Pairs;
  SmallVector<PHINode *, 6> Payloads;
  SmallVector<Instruction *, 128> Escapes;
  SmallVector<LoadInst *, 16> Fields;
  DenseMap<Value *, APInt> Known;
  DenseMap<Value *, APInt> FrozenChoices;
  SmallVector<std::pair<Instruction *, APInt>, 32> GuardedConstants;
  DenseMap<BasicBlock *, BasicBlock *> Pred;
  GlobalVariable *Tile = nullptr;
  BasicBlock *Preheader = nullptr, *Body = nullptr, *Drain = nullptr;
  Instruction *Join = nullptr;
  std::array<Value *, 2> Bases{};
  std::array<IntrinsicInst *, 2> Resources{};
  std::array<Instruction *, 3> BExtentMotion{};
  std::array<CFGV2ActualB1IntegerRoot, 7> IntegerRoots{};
  FreezeInst *NChoice = nullptr;
  std::array<IntrinsicInst *, 2> GroupIDs{}; // Z, then X.
  IntrinsicInst *ThreadID = nullptr;
  std::array<IntrinsicInst *, 4> PublicationWaits{};
};

// C2 binds only these seven original record loads to shared choices. The
// existing byte-20 freeze remains the sole N choice.
static constexpr std::array<std::array<uint32_t, 3>, 7>
    CFGV2ActualB1IntegerRoots = {{{16, 256, 12},
                                  {24, 256, 1},
                                  {28, 256, 12},
                                  {32, 256, 4},
                                  {48, 1, 1},
                                  {60, 256, 3},
                                  {68, 16, 1}}};

class CFGV2ActualB1Eval {
  const CFGV2ActualB1Plan &P;
  const DataLayout &DL;
  DenseMap<Value *, APInt> Cache;
  unsigned Lane;
  bool Independent;

  // Folding a bitvector does not prove its original poison preconditions.
  static bool defined(Instruction *I, ArrayRef<Constant *> Ops) {
    auto A = cast<ConstantInt>(Ops[0])->getValue();
    APInt B = Ops.size() > 1 ? cast<ConstantInt>(Ops[1])->getValue() : A;
    bool U = false, S = false;
    switch (I->getOpcode()) {
    case Instruction::Add:
      (void)A.uadd_ov(B, U);
      (void)A.sadd_ov(B, S);
      break;
    case Instruction::Sub:
      (void)A.usub_ov(B, U);
      (void)A.ssub_ov(B, S);
      break;
    case Instruction::Mul:
      (void)A.umul_ov(B, U);
      (void)A.smul_ov(B, S);
      break;
    case Instruction::Shl:
    case Instruction::LShr:
    case Instruction::AShr:
      if (B.uge(A.getBitWidth()))
        return false;
      if (I->getOpcode() == Instruction::Shl) {
        (void)A.ushl_ov(B, U);
        (void)A.sshl_ov(B, S);
      } else if (I->isExact() && !A.getLoBits(B.getZExtValue()).isZero())
        return false;
      break;
    case Instruction::UDiv:
    case Instruction::URem:
    case Instruction::SDiv:
    case Instruction::SRem:
      if (B.isZero())
        return false;
      if ((I->getOpcode() == Instruction::SDiv ||
           I->getOpcode() == Instruction::SRem) &&
          A.isMinSignedValue() && B.isAllOnes())
        return false;
      if ((I->getOpcode() == Instruction::SDiv ||
           I->getOpcode() == Instruction::UDiv) &&
          I->isExact() &&
          !(I->getOpcode() == Instruction::SDiv ? A.srem(B) : A.urem(B))
               .isZero())
        return false;
      break;
    case Instruction::Trunc: {
      unsigned W = I->getType()->getIntegerBitWidth();
      U = A.trunc(W).zext(A.getBitWidth()) != A;
      S = A.trunc(W).sext(A.getBitWidth()) != A;
      break;
    }
    case Instruction::ZExt:
      if (I->hasNonNeg() && A.isNegative())
        return false;
      break;
    case Instruction::Or:
      if (cast<PossiblyDisjointInst>(I)->isDisjoint() && !(A & B).isZero())
        return false;
      break;
    case Instruction::ICmp:
      if (cast<ICmpInst>(I)->hasSameSign() && A.isNegative() != B.isNegative())
        return false;
      break;
    case Instruction::And:
    case Instruction::Xor:
    case Instruction::SExt:
    case Instruction::Select:
      if (I->hasPoisonGeneratingFlags())
        return false;
      break;
    default:
      return false;
    }
    if (isa<OverflowingBinaryOperator>(I) || isa<TruncInst>(I))
      return !(I->hasNoUnsignedWrap() && U) && !(I->hasNoSignedWrap() && S);
    return true;
  }

public:
  CFGV2ActualB1Eval(const CFGV2ActualB1Plan &P, const DataLayout &DL,
                    unsigned Lane, bool Independent = false)
      : P(P), DL(DL), Lane(Lane), Independent(Independent) {}
  std::optional<APInt> get(Value *V, unsigned Depth = 0) {
    if (Depth > 256)
      return std::nullopt;
    if (auto *C = dyn_cast<ConstantInt>(V))
      return C->getValue();
    if (!Independent) {
      if (auto I = P.Known.find(V); I != P.Known.end())
        return I->second;
      if (auto I = P.FrozenChoices.find(V); I != P.FrozenChoices.end())
        return I->second;
    }
    if (auto I = Cache.find(V); I != Cache.end())
      return I->second;
    auto *I = dyn_cast<Instruction>(V);
    if (!I || !I->getType()->isIntegerTy())
      return std::nullopt;
    std::optional<APInt> Result;
    if (auto *Phi = dyn_cast<PHINode>(I)) {
      auto It = P.Pred.find(Phi->getParent());
      if (It == P.Pred.end())
        return std::nullopt;
      Result = get(Phi->getIncomingValueForBlock(It->second), Depth + 1);
    } else if (auto *II = dyn_cast<IntrinsicInst>(I)) {
      switch (II->getIntrinsicID()) {
      case Intrinsic::amdgcn_workitem_id_x:
        Result = APInt(32, Lane);
        break;
      case Intrinsic::amdgcn_workgroup_id_x:
      case Intrinsic::amdgcn_workgroup_id_y:
      case Intrinsic::amdgcn_workgroup_id_z:
        Result = APInt(32, 0);
        break;
      case Intrinsic::amdgcn_readfirstlane: {
        CFGV2ActualB1Eval First(P, DL, Lane & ~63U, Independent);
        Result = First.get(II->getArgOperand(0), Depth + 1);
        break;
      }
      default:
        return std::nullopt;
      }
    } else if (isa<FreezeInst>(I)) {
      // A guard-bound value is not independent nonpoison evidence. Use a
      // separate evaluator and cache, without record or frozen-choice roots.
      CFGV2ActualB1Eval Pure(P, DL, Lane, true);
      Result = Pure.get(I->getOperand(0), Depth + 1);
    } else {
      SmallVector<Constant *, 3> Ops;
      for (Value *Op : I->operands()) {
        auto C = get(Op, Depth + 1);
        if (!C)
          return std::nullopt;
        Ops.push_back(ConstantInt::get(I->getContext(), *C));
      }
      if (Ops.empty() || !defined(I, Ops))
        return std::nullopt;
      if (auto *C = dyn_cast_or_null<ConstantInt>(
              ConstantFoldInstOperands(I, Ops, DL)))
        Result = C->getValue();
    }
    if (Result)
      Cache.insert_or_assign(V, *Result);
    return Result;
  }
  std::optional<int64_t> pointer(Value *V, Value *Base, unsigned Depth = 0) {
    if (V == Base)
      return 0;
    auto *G = dyn_cast<GEPOperator>(V);
    if (!G || Depth > 64)
      return std::nullopt;
    auto Initial = pointer(G->getPointerOperand(), Base, Depth + 1);
    unsigned Bits = DL.getIndexSizeInBits(G->getPointerAddressSpace());
    if (!Initial || Bits > 64)
      return std::nullopt;
    APInt Offset(128, 0), Start(128, uint64_t(*Initial), true);
    auto *Object = dyn_cast<GlobalVariable>(Base);
    auto Range = Object ? Object->getAbsoluteSymbolRange() : std::nullopt;
    bool ZeroBase =
        Range && Range->isSingleElement() && Range->getLower().isZero();
    auto GTI = gep_type_begin(G);
    for (Value *Index : G->indices()) {
      APInt Delta(128, 0);
      if (StructType *ST = GTI.getStructTypeOrNull()) {
        auto *C = dyn_cast<ConstantInt>(Index);
        if (!C || C->getZExtValue() >= ST->getNumElements())
          return std::nullopt;
        Delta = APInt(
            128, DL.getStructLayout(ST)->getElementOffset(C->getZExtValue()));
      } else {
        auto N = get(Index);
        auto Size = DL.getTypeAllocSize(GTI.getIndexedType());
        // Reject truncation and wrapped index arithmetic, even without flags.
        if (!N || Size.isScalable() || !N->isSignedIntN(Bits))
          return std::nullopt;
        if (G->getNoWrapFlags().hasNoUnsignedWrap() && N->isNegative())
          return std::nullopt;
        Delta = N->sextOrTrunc(128) * APInt(128, Size.getFixedValue());
      }
      Offset += Delta;
      APInt Total = Start + Offset;
      if (!Delta.isSignedIntN(Bits) || !Offset.isSignedIntN(Bits) ||
          !Total.isSignedIntN(Bits))
        return std::nullopt;
      // A zero displacement preserves an unknown base. For nonzero flagged
      // LDS indexing, require the actual zero absolute symbol and allocation.
      if (G->getNoWrapFlags() != GEPNoWrapFlags::none() && !Offset.isZero()) {
        if (!Object || !ZeroBase || Total.isNegative() ||
            Total.ugt(
                DL.getTypeAllocSize(Object->getValueType()).getFixedValue()) ||
            (G->getNoWrapFlags().hasNoUnsignedWrap() && Offset.isNegative()))
          return std::nullopt;
      }
      ++GTI;
    }
    return (Start + Offset).getSExtValue();
  }
};

static std::optional<CFGV2ActualB1Plan>
buildCFGV2ActualB1Plan(Function &F, UniformityInfo &UI, DominatorTree &DT,
                       const GCNSubtarget &ST, bool DAG, StringRef &Reason) {
  auto Reject = [&](StringRef R) -> std::optional<CFGV2ActualB1Plan> {
    Reason = R;
    return std::nullopt;
  };
  const DataLayout &DL = F.getDataLayout();
  if (!DAG || ST.getCPU() != "gfx90a" || ST.getWavefrontSize() != 64 ||
      F.getParent()->getTargetTriple().getOS() != Triple::AMDHSA ||
      F.getCallingConv() != CallingConv::AMDGPU_KERNEL)
    return Reject("actual-b1-target-or-backend");
  if (F.arg_size() != 1 || !F.getArg(0)->hasByRefAttr() ||
      F.getArg(0)->getType()->getPointerAddressSpace() != 4 ||
      F.getArg(0)->getParamAlign() != Align(8) || F.getArg(0)->hasInRegAttr() ||
      DL.getTypeAllocSize(F.getArg(0)->getParamByRefType()) != 136 ||
      !F.hasFnAttribute("amdgpu-no-implicitarg-ptr"))
    return Reject("actual-b1-abi-or-preload");
  if (ST.getFlatWorkGroupSizes(F) != std::pair(1U, 256U) || F.size() != 9)
    return Reject("actual-b1-workgroup-or-cfg");
  if (!F.getName().starts_with("_ZN2ck35kernel_gemm_xdl_cshuffle_v3_multi_d") ||
      !F.getName().contains("Lb1ELNS_25InMemoryDataOperationEnumE0") ||
      !F.getName().ends_with("Li2ELNS_10TailNumberE10EEEvNT_8ArgumentE") ||
      F.getMetadata("reqd_work_group_size") ||
      !F.getArg(0)->onlyReadsMemory() || DL.getPointerSizeInBits(1) != 64 ||
      DL.getIndexSizeInBits(1) != 64 || DL.getIndexSizeInBits(3) != 32 ||
      DL.getPointerSizeInBits(8) != 128 || DL.getIndexSizeInBits(8) != 48 ||
      !DL.isNonIntegralAddressSpace(8))
    return Reject("actual-b1-entry-contract");
  CFGV2ActualB1Plan P;
  DenseMap<Instruction *, unsigned> Order;
  SmallVector<LoadInst *, 48> AllReaders;
  for (Instruction &I : instructions(F)) {
    Order[&I] = Order.size();
    if (auto *L = dyn_cast<LoadInst>(&I)) {
      if (L->getPointerAddressSpace() == 4) {
        int64_t Off = 0;
        Value *Base =
            GetPointerBaseWithConstantOffset(L->getPointerOperand(), Off, DL);
        if (Base != F.getArg(0) || !L->isSimple() || !UI.isUniformAtDef(L))
          return Reject("actual-b1-record-provenance");
        if (L->getType()->isIntegerTy(32)) {
          if (Off < 16 || Off >= 84 || Off % 4)
            return Reject("actual-b1-record-field");
          P.Fields.push_back(L);
          // The evaluator may use only values that the complete C2 predicate
          // binds. Byte 20 is allowed only because its sole use is the same
          // existing N freeze that the predicate checks.
          if (Off == 20)
            P.Known.insert({L, APInt(32, 128)});
          for (unsigned Root = 0; Root != CFGV2ActualB1IntegerRoots.size();
               ++Root)
            if (Off == CFGV2ActualB1IntegerRoots[Root][0]) {
              if (P.IntegerRoots[Root].Load)
                return Reject("actual-b1-duplicate-integer-root");
              P.IntegerRoots[Root] = {L, uint32_t(Off),
                                      CFGV2ActualB1IntegerRoots[Root][1],
                                      CFGV2ActualB1IntegerRoots[Root][2]};
              P.Known.insert(
                  {L, APInt(32, CFGV2ActualB1IntegerRoots[Root][1])});
            }
        } else if (!L->getType()->isPointerTy() || Off < 88 || Off > 120 ||
                   Off % 8)
          return Reject("actual-b1-record-field");
      }
      if (L->getPointerAddressSpace() == 3 &&
          L->getType() ==
              FixedVectorType::get(Type::getInt32Ty(F.getContext()), 4))
        AllReaders.push_back(L);
    }
    if (auto *II = dyn_cast<IntrinsicInst>(&I)) {
      switch (II->getIntrinsicID()) {
      case Intrinsic::amdgcn_raw_ptr_buffer_load:
        if (II->getType() ==
            FixedVectorType::get(Type::getInt32Ty(F.getContext()), 4))
          P.Raw.push_back(II);
        break;
      case Intrinsic::amdgcn_s_barrier:
        P.Barriers.push_back(II);
        break;
      case Intrinsic::amdgcn_mfma_i32_32x32x8i8:
        P.Math.push_back(II);
        break;
      default:
        break;
      }
    }
    if (auto *S = dyn_cast<StoreInst>(&I))
      if (S->getPointerAddressSpace() == 3 &&
          S->getValueOperand()->getType() ==
              FixedVectorType::get(Type::getInt32Ty(F.getContext()), 4))
        P.Stores.push_back(S);
  }
  if (P.Raw.size() != 24 || P.Stores.size() != 24 || AllReaders.size() != 48 ||
      P.Barriers.size() != 28 || P.Math.size() != 256 || P.Fields.empty())
    return Reject("actual-b1-incomplete-events");
  std::array<unsigned, 17> FieldUses{};
  for (LoadInst *L : P.Fields) {
    int64_t Offset = 0;
    GetPointerBaseWithConstantOffset(L->getPointerOperand(), Offset, DL);
    ++FieldUses[(Offset - 16) / 4];
  }
  for (unsigned N = 0; N != 17; ++N)
    if (FieldUses[N] != unsigned(N <= 8 || N == 11 || N == 13))
      return Reject("actual-b1-incomplete-record-guard");
  for (const auto &Root : P.IntegerRoots)
    if (!Root.Load || Root.Load->getNumUses() != Root.OriginalUses ||
        Root.Load->getParent() != &F.getEntryBlock())
      return Reject("actual-b1-integer-root-use-binding");
  LoadInst *NLoad = nullptr;
  for (LoadInst *L : P.Fields) {
    int64_t Offset = 0;
    GetPointerBaseWithConstantOffset(L->getPointerOperand(), Offset, DL);
    if (Offset == 20)
      NLoad = L;
  }
  if (!NLoad || !NLoad->hasOneUse() ||
      !(P.NChoice = dyn_cast<FreezeInst>(*NLoad->user_begin())) ||
      P.NChoice->getOperand(0) != NLoad ||
      P.NChoice->getParent() != &F.getEntryBlock())
    return Reject("actual-b1-existing-n-choice");
  P.Reads = AllReaders;
  P.Preheader = P.Raw[0]->getParent();
  P.Body = P.Reads[0]->getParent();
  P.Drain = P.Reads[24]->getParent();
  P.Join = P.Math.back()->getNextNode();
  if (!P.Join || P.Join->getParent() != P.Drain ||
      P.Drain->getSinglePredecessor() != P.Body ||
      !DT.dominates(P.Preheader, P.Body) || !DT.dominates(P.Body, P.Drain))
    return Reject("actual-b1-region-boundary");
  unsigned ThreadIDs = 0, Waits = 0;
  for (Instruction &I : instructions(F))
    if (auto *II = dyn_cast<IntrinsicInst>(&I)) {
      if (II->getIntrinsicID() == Intrinsic::amdgcn_workitem_id_x) {
        if (II->getParent() != P.Preheader || !DT.dominates(II, P.Raw[0]) ||
            P.ThreadID)
          return Reject("actual-b1-thread-id-placement");
        P.ThreadID = II;
        ++ThreadIDs;
      }
      if (II->getIntrinsicID() == Intrinsic::amdgcn_workgroup_id_z ||
          II->getIntrinsicID() == Intrinsic::amdgcn_workgroup_id_x) {
        unsigned Index =
            II->getIntrinsicID() == Intrinsic::amdgcn_workgroup_id_z ? 0 : 1;
        if (P.GroupIDs[Index] || II->getParent() != &F.getEntryBlock() ||
            !DT.dominates(II, P.Raw[0]))
          return Reject("actual-b1-group-id-placement");
        P.GroupIDs[Index] = II;
      }
      if (II->getIntrinsicID() == Intrinsic::amdgcn_s_waitcnt) {
        if (!match(II->getArgOperand(0), m_SpecificInt(49279)))
          return Reject("actual-b1-changed-wait");
        ++Waits;
      }
      if (II->getIntrinsicID() == Intrinsic::experimental_noalias_scope_decl &&
          !DT.dominates(II, P.Raw[0]))
        return Reject("actual-b1-scope-declaration-placement");
    }
  if (ThreadIDs != 1 || Waits != 24 || !P.GroupIDs[0] || !P.GroupIDs[1])
    return Reject("actual-b1-thread-id-or-wait-count");
  // Derive the one real B1 execution from the actual branch/phi SSA. Reject
  // any changed init/step/latch or another path, rather than sampling a loop.
  BasicBlock *Current = &F.getEntryBlock(), *Previous = nullptr;
  SmallPtrSet<BasicBlock *, 12> Visited;
  while (Current != P.Drain) {
    if (!Visited.insert(Current).second)
      return Reject("actual-b1-taken-backedge");
    if (Previous)
      P.Pred[Current] = Previous;
    auto *Br = dyn_cast<CondBrInst>(Current->getTerminator());
    auto *Jump = dyn_cast<UncondBrInst>(Current->getTerminator());
    if (!Br && !Jump)
      return Reject("actual-b1-terminator");
    // Bind only the SAME existing uniform freeze result. Its definition must
    // dominate version selection. The equality is emitted by apply, below.
    for (Instruction &I : *Current)
      if (auto *Freeze = dyn_cast<FreezeInst>(&I))
        if (UI.isUniformAtDef(Freeze) && DT.dominates(Freeze, P.Raw[0])) {
          CFGV2ActualB1Eval E(P, DL, 0);
          auto Value = E.get(Freeze->getOperand(0));
          if (Value)
            P.FrozenChoices.insert({Freeze, *Value});
        }
    unsigned Successor = 0;
    if (Br) {
      std::optional<APInt> First;
      for (unsigned Lane = 0; Lane != 256; ++Lane) {
        CFGV2ActualB1Eval E(P, DL, Lane);
        auto Test = E.get(Br->getCondition());
        if (!Test || (First && *First != *Test))
          return Reject("actual-b1-unproved-uniform-path");
        First = Test;
      }
      Successor = First->isZero() ? 1 : 0;
    }
    Previous = Current;
    Current = Br ? Br->getSuccessor(Successor) : Jump->getSuccessor(0);
  }
  P.Pred[P.Drain] = Previous;
  if (Previous != P.Body || P.Pred.lookup(P.Body) != P.Preheader)
    return Reject("actual-b1-not-one-body");
  auto *Latch = dyn_cast<CondBrInst>(P.Body->getTerminator());
  auto *Cmp = Latch ? dyn_cast<ICmpInst>(Latch->getCondition()) : nullptr;
  Value *IVValue = nullptr;
  if (!Cmp || Cmp->getPredicate() != ICmpInst::ICMP_SLT ||
      Latch->getSuccessor(0) != P.Body || Latch->getSuccessor(1) != P.Drain ||
      !match(Cmp->getOperand(0), m_Add(m_Value(IVValue), m_SpecificInt(2))))
    return Reject("actual-b1-i32-latch");
  auto *IV = dyn_cast<PHINode>(IVValue);
  if (!IV || !IV->getType()->isIntegerTy(32) ||
      IV->getNumIncomingValues() != 2 ||
      !match(IV->getIncomingValueForBlock(P.Preheader), m_Zero()) ||
      IV->getIncomingValueForBlock(P.Body) != Cmp->getOperand(0) ||
      !UI.isUniformAtDef(IV))
    return Reject("actual-b1-i32-recurrence");
  for (LoadInst *L : P.Fields)
    if (!DT.dominates(L, P.Raw[0]))
      return Reject("actual-b1-unavailable-guard-field");

  auto InRegion = [&](Instruction *I) {
    return (I->getParent() == P.Preheader && Order[I] >= Order[P.Raw[0]]) ||
           I->getParent() == P.Body ||
           (I->getParent() == P.Drain && Order[I] < Order[P.Join]);
  };
  // All scope declarations stay in the common prefix. No array-readonly
  // assumption follows from the readonly argument record. Instead, prove no
  // global write (or unclassified effect) in any source-motion window.
  for (Instruction &I : instructions(F)) {
    if (isa<AllocaInst>(I) || isa<FenceInst>(I))
      return Reject("actual-b1-private-or-fence");
    if (InRegion(&I)) {
      if (auto *S = dyn_cast<StoreInst>(&I)) {
        if (!is_contained(P.Stores, S) || !S->isSimple() ||
            S->getMetadata(LLVMContext::MD_nontemporal) ||
            S->getAlign() < Align(16))
          return Reject("actual-b1-region-write");
      } else if (auto *L = dyn_cast<LoadInst>(&I)) {
        if (!is_contained(P.Reads, L) || !L->isSimple() ||
            L->getMetadata(LLVMContext::MD_nontemporal) ||
            L->getAlign() < Align(16))
          return Reject("actual-b1-region-reader");
      } else if (auto *Call = dyn_cast<CallBase>(&I)) {
        auto *II = dyn_cast<IntrinsicInst>(Call);
        if (!II)
          return Reject("actual-b1-region-call");
        switch (II->getIntrinsicID()) {
        case Intrinsic::amdgcn_raw_ptr_buffer_load:
          if (!is_contained(P.Raw, II))
            return Reject("actual-b1-extra-raw-reader");
          break;
        case Intrinsic::amdgcn_make_buffer_rsrc:
        case Intrinsic::amdgcn_mfma_i32_32x32x8i8:
        case Intrinsic::amdgcn_s_barrier:
        case Intrinsic::amdgcn_s_waitcnt:
        case Intrinsic::amdgcn_sched_barrier:
        case Intrinsic::amdgcn_s_setprio:
          break;
        default:
          return Reject("actual-b1-unclassified-effect");
        }
      } else if (I.mayReadOrWriteMemory() || I.mayHaveSideEffects())
        return Reject("actual-b1-unclassified-effect");
      if (!I.getType()->isVoidTy())
        for (User *U : I.users()) {
          auto *Outside = dyn_cast<Instruction>(U);
          if (!Outside ||
              (!InRegion(Outside) && (Outside->getParent() != P.Drain ||
                                      Order[Outside] < Order[P.Join])))
            return Reject("actual-b1-escaping-region-value");
          if (!InRegion(Outside) && !is_contained(P.Escapes, &I))
            P.Escapes.push_back(&I);
        }
    }
  }
  for (unsigned S = 0; S != 4; ++S) {
    auto *Publish = P.Barriers[3 * S];
    auto *Release = P.Barriers[3 * S + 2];
    auto *W = dyn_cast_or_null<IntrinsicInst>(Publish->getPrevNode());
    auto *RW = dyn_cast_or_null<IntrinsicInst>(Release->getPrevNode());
    if (!W || !RW || W->getIntrinsicID() != Intrinsic::amdgcn_s_waitcnt ||
        RW->getIntrinsicID() != Intrinsic::amdgcn_s_waitcnt ||
        !match(W->getArgOperand(0), m_SpecificInt(49279)) ||
        !match(RW->getArgOperand(0), m_SpecificInt(49279)))
      return Reject("actual-b1-wait-sites");
    P.PublicationWaits[S] = W;
    unsigned BeforeRelease = 0, AfterRelease = 0;
    unsigned End = S == 3 ? Order[P.Join] : Order[P.Stores[6 * (S + 1)]];
    for (IntrinsicInst *M : P.Math) {
      if (Order[M] > Order[P.Barriers[3 * S + 1]] && Order[M] < Order[Release])
        ++BeforeRelease;
      if (Order[M] > Order[Release] && Order[M] < End)
        ++AfterRelease;
      for (unsigned N = 3; N != 6; ++N)
        if (!match(M->getArgOperand(N), m_Zero()))
          return Reject("actual-b1-mfma-modifier");
    }
    if (BeforeRelease != 60 || AfterRelease != 4)
      return Reject("actual-b1-register-release");
    for (unsigned G = 0; G != 6; ++G) {
      auto *Raw = P.Raw[S * 6 + G];
      auto *Resource = dyn_cast<IntrinsicInst>(Raw->getArgOperand(0));
      if (!Resource ||
          Resource->getIntrinsicID() != Intrinsic::amdgcn_make_buffer_rsrc ||
          Resource->getArgOperand(0)->getType()->getPointerAddressSpace() !=
              1 ||
          !match(Resource->getArgOperand(1), m_Zero()) ||
          !match(Resource->getArgOperand(3), m_SpecificInt(131072)) ||
          !match(Raw->getArgOperand(2), m_Zero()) ||
          !match(Raw->getArgOperand(3), m_Zero()) ||
          !Raw->getMetadata(LLVMContext::MD_alias_scope) ||
          !Raw->getMetadata(LLVMContext::MD_noalias) ||
          !UI.isUniformAtDef(Resource))
        return Reject("actual-b1-raw-resource");
      unsigned AB = G < 4 ? 0 : 1;
      if (P.Resources[AB] && P.Resources[AB] != Resource)
        return Reject("actual-b1-inconsistent-resource");
      P.Resources[AB] = Resource;
      Value *Base = Resource->getArgOperand(0);
      auto *Flat = dyn_cast<LoadInst>(getUnderlyingObject(Base));
      int64_t Field = 0;
      if (!Flat || !Flat->getType()->isPointerTy() ||
          GetPointerBaseWithConstantOffset(Flat->getPointerOperand(), Field,
                                           DL) != F.getArg(0) ||
          Field != (AB ? 96 : 88) || !UI.isUniformAtDef(Base) ||
          !DT.dominates(cast<Instruction>(Base), P.Raw[0]))
        return Reject("actual-b1-as1-provenance");
      Value *AS1 = nullptr;
      for (User *U : Flat->users())
        if (auto *Cast = dyn_cast<AddrSpaceCastInst>(U))
          if (Cast->getDestAddressSpace() == 1)
            AS1 = Cast;
      if (!AS1 || DL.isNonIntegralPointerType(AS1->getType()))
        return Reject("actual-b1-base-representation");
      if (P.Bases[AB] && P.Bases[AB] != Base)
        return Reject("actual-b1-inconsistent-base");
      P.Bases[AB] = Base;
      for (unsigned Lane = 0; Lane != 256; ++Lane) {
        CFGV2ActualB1Eval E(P, DL, Lane);
        auto Extent = E.get(Resource->getArgOperand(2));
        auto Offset = E.get(Raw->getArgOperand(1));
        auto BaseOff = E.pointer(Base, AS1);
        uint64_t Expected =
            ((G < 4 ? 4 : 2) * (Lane >> 2) + (G < 4 ? G : G - 4)) * 256 +
            16 * (Lane & 3) + 64 * S;
        if (!Extent ||
            *Extent != APInt(Extent->getBitWidth(), AB ? 32768 : 65536) ||
            !Offset || Offset->getBitWidth() != 32 ||
            Offset->getZExtValue() != Expected || !BaseOff || *BaseOff ||
            Expected + 15 >= (AB ? 32768 : 65536))
          return Reject("actual-b1-extent-or-wrapping-offset");
        auto Byte = E.pointer(
            P.Stores[S * 6 + G]->getPointerOperand(),
            getUnderlyingObject(P.Stores[S * 6 + G]->getPointerOperand()));
        uint64_t Row = (G < 4 ? 4 : 2) * (Lane >> 2) + (G < 4 ? G : G - 4);
        if (!Byte || *Byte != (G < 4 ? 0 : 16384) + ckB128Byte(Row, Lane & 3))
          return Reject("actual-b1-writer-map");
      }
      StoreInst *Store = P.Stores[S * 6 + G];
      Value *Payload = Store->getValueOperand();
      if (S == 1) {
        auto *Phi = dyn_cast<PHINode>(Payload);
        if (!Phi || Phi->getNumIncomingValues() != 2 || !Phi->hasOneUse() ||
            Phi->getIncomingValueForBlock(P.Preheader) != Raw ||
            Phi->getIncomingValueForBlock(P.Body) != P.Raw[18 + G])
          return Reject("actual-b1-payload-phi");
        P.Payloads.push_back(Phi);
      } else if (Payload != Raw)
        return Reject("actual-b1-payload-source");
      if (Raw->getNumUses() != (S == 3 ? 2 : 1))
        return Reject("actual-b1-extra-payload-use");
      auto *Tile = dyn_cast<GlobalVariable>(
          getUnderlyingObject(Store->getPointerOperand()));
      if (!Tile || Tile->getAddressSpace() != 3 || (P.Tile && P.Tile != Tile))
        return Reject("actual-b1-tile-alias");
      P.Tile = Tile;
    }
    if (Order[P.Stores[6 * S + 5]] >= Order[W])
      return Reject("actual-b1-publication-window");
    std::array<LoadInst *, 12> Sites{};
    for (LoadInst *Read : ArrayRef(P.Reads).slice(S * 12, 12)) {
      if (Order[Read] <= Order[Publish] ||
          Order[Read] >= Order[P.Barriers[3 * S + 1]])
        return Reject("actual-b1-reader-lifetime");
      std::optional<unsigned> Site;
      for (unsigned Q = 0; Q != 12; ++Q) {
        bool Match = true;
        for (unsigned Lane = 0; Lane != 256 && Match; ++Lane) {
          CFGV2ActualB1Eval E(P, DL, Lane);
          auto Offset = E.pointer(Read->getPointerOperand(), P.Tile);
          Match = Offset && *Offset == ckB128ReaderByte(Lane, Q);
        }
        if (Match) {
          if (Site)
            return Reject("actual-b1-ambiguous-reader");
          Site = Q;
        }
      }
      if (!Site || Sites[*Site])
        return Reject("actual-b1-incomplete-reader-map");
      Sites[*Site] = Read;
      unsigned Mask = 0;
      for (User *U : Read->users()) {
        auto *Extract = dyn_cast<ExtractElementInst>(U);
        auto *Index = Extract
                          ? dyn_cast<ConstantInt>(Extract->getIndexOperand())
                          : nullptr;
        if (!Index || Index->getZExtValue() >= 4 ||
            (Mask & (1U << Index->getZExtValue())))
          return Reject("actual-b1-extra-reader-use");
        Mask |= 1U << Index->getZExtValue();
      }
      if (Mask != 15)
        return Reject("actual-b1-incomplete-reader-use");
    }
    for (unsigned Q = 0; Q != 12; Q += 2) {
      if (!DT.dominates(Sites[Q], Sites[Q + 1]))
        return Reject("actual-b1-pair-order");
      for (unsigned K = 0; K != 2; ++K)
        for (User *U : Sites[Q + K]->users()) {
          auto *Use = cast<Instruction>(U);
          if (!DT.dominates(Sites[Q], Use) ||
              Order[Use] <= Order[P.Barriers[3 * S + 1]])
            return Reject("actual-b1-early-reader-observer");
        }
      P.Pairs.push_back(
          {{Sites[Q], Sites[Q + 1]}, S, Q < 8 ? Q / 2 : (Q - 8) / 2, Q >= 8});
    }
  }
  auto TileRange = P.Tile ? P.Tile->getAbsoluteSymbolRange() : std::nullopt;
  if (!P.Tile || DL.isNonIntegralPointerType(P.Tile->getType()) ||
      DL.getTypeAllocSize(P.Tile->getValueType()) != 24576 ||
      P.Tile->getAlign().valueOrOne() < Align(16) || !TileRange ||
      !TileRange->isSingleElement() || !TileRange->getLower().isZero())
    return Reject("actual-b1-tile-size");
  for (Instruction &I : instructions(F))
    for (Value *Op : I.operands())
      if (Op->getType()->isPointerTy())
        if (auto *GV = dyn_cast<GlobalVariable>(getUnderlyingObject(Op)))
          if (GV->getAddressSpace() == 3 && GV != P.Tile)
            return Reject("actual-b1-mixed-lds-global");
  if (!P.Resources[0] || !P.Resources[1] ||
      P.Resources[0]->getNumUses() != 16 || P.Resources[1]->getNumUses() != 8 ||
      P.Resources[0]->getParent() != P.Preheader ||
      P.Resources[1]->getParent() != P.Preheader ||
      Order[P.Resources[0]] >= Order[P.Raw[0]])
    return Reject("actual-b1-resource-identity");
  auto *BExtentShift =
      dyn_cast<BinaryOperator>(P.Resources[1]->getArgOperand(2));
  auto *BExtentAdd = BExtentShift
                         ? dyn_cast<BinaryOperator>(BExtentShift->getOperand(0))
                         : nullptr;
  if (!BExtentShift || BExtentShift->getOpcode() != Instruction::AShr ||
      !BExtentShift->isExact() ||
      !match(BExtentShift->getOperand(1), m_SpecificInt(32)) || !BExtentAdd ||
      BExtentAdd->getOpcode() != Instruction::Add || !BExtentAdd->hasOneUse() ||
      !BExtentShift->hasOneUse() || BExtentAdd->getParent() != P.Preheader ||
      BExtentShift->getParent() != P.Preheader ||
      !(Order[P.Raw[0]] < Order[BExtentAdd] &&
        Order[BExtentAdd] < Order[BExtentShift] &&
        Order[BExtentShift] < Order[P.Resources[1]]))
    return Reject("actual-b1-b-extent-motion");
  P.BExtentMotion = {BExtentAdd, BExtentShift, P.Resources[1]};
  SmallPtrSet<Instruction *, 3> Motion;
  Motion.insert(P.BExtentMotion.begin(), P.BExtentMotion.end());
  for (Instruction *I : P.BExtentMotion) {
    if (!isSafeToSpeculativelyExecute(I))
      return Reject("actual-b1-b-extent-motion-effect");
    for (Value *Op : I->operands())
      if (auto *Dependency = dyn_cast<Instruction>(Op))
        if (!Motion.contains(Dependency) && !DT.dominates(Dependency, P.Raw[0]))
          return Reject("actual-b1-b-extent-motion-dependency");
  }
  // Specialize only common-prefix scalar values proved constant for every
  // workitem under the same checked B1 predicate. Do not keep the classic
  // runtime strides/trip calculation live throughout the direct version.
  for (Instruction &I : instructions(F)) {
    if (&I == P.Raw[0])
      break;
    if (!I.getType()->isIntegerTy() || !UI.isUniformAtDef(&I) ||
        !DT.dominates(&I, P.Raw[0]))
      continue;
    CFGV2ActualB1Eval First(P, DL, 0);
    auto Value = First.get(&I);
    if (!Value)
      continue;
    bool Same = true;
    for (unsigned Lane = 1; Lane != 256 && Same; ++Lane) {
      CFGV2ActualB1Eval E(P, DL, Lane);
      Same = E.get(&I) == Value;
    }
    if (Same)
      P.GuardedConstants.push_back({&I, *Value});
  }
  for (const auto &[Choice, Value] : P.FrozenChoices)
    if (!llvm::any_of(P.GuardedConstants, [&](const auto &C) {
          return C.first == Choice && C.second == Value;
        }))
      return Reject("actual-b1-unbound-frozen-choice");
  return P;
}

// The shared choices change prefix operands, but not its CFG or effects. Prove
// that every entry path is finite and reconverges at the insertion block. A
// geometry failure can then bypass every new collective safely.
static bool proveCFGV2ActualB1PrefixParticipation(Function &F,
                                                  const CFGV2ActualB1Plan &P,
                                                  PostDominatorTree &PDT) {
  if (!P.Preheader || !P.Raw[0] ||
      !PDT.dominates(P.Preheader, &F.getEntryBlock()))
    return false;
  auto SafePrefixInstruction = [&](Instruction &I) {
    if (isa<PHINode>(I) || isa<CondBrInst, UncondBrInst>(I))
      return true;
    if (auto *L = dyn_cast<LoadInst>(&I))
      return L->isSimple() && L->getPointerAddressSpace() == 4;
    if (isa<StoreInst>(I) || isa<FenceInst>(I) || isa<AllocaInst>(I) ||
        I.isAtomic())
      return false;
    if (auto *CB = dyn_cast<CallBase>(&I)) {
      auto *II = dyn_cast<IntrinsicInst>(CB);
      if (!II)
        return false;
      switch (II->getIntrinsicID()) {
      case Intrinsic::experimental_noalias_scope_decl:
      case Intrinsic::amdgcn_workgroup_id_x:
      case Intrinsic::amdgcn_workgroup_id_z:
      case Intrinsic::amdgcn_workitem_id_x:
      case Intrinsic::amdgcn_readfirstlane:
      case Intrinsic::amdgcn_rcp:
      case Intrinsic::amdgcn_make_buffer_rsrc:
        return true;
      default:
        return !II->isConvergent() && !II->mayReadOrWriteMemory() &&
               !II->mayHaveSideEffects();
      }
    }
    return !I.mayReadOrWriteMemory() && !I.mayHaveSideEffects();
  };
  for (Instruction &I : *P.Preheader) {
    if (&I == P.Raw[0])
      break;
    if (!SafePrefixInstruction(I))
      return false;
  }
  DenseMap<BasicBlock *, unsigned> State;
  auto Visit = [&](auto &&Self, BasicBlock *BB) -> bool {
    if (BB == P.Preheader)
      return true;
    unsigned &S = State[BB];
    if (S == 1)
      return false;
    if (S == 2)
      return true;
    S = 1;
    Instruction *Br = BB->getTerminator();
    if (!isa<CondBrInst, UncondBrInst>(Br) ||
        (isa<CondBrInst>(Br) && Br->getNumSuccessors() != 2))
      return false;
    for (Instruction &I : *BB)
      if (!SafePrefixInstruction(I))
        return false;
    for (BasicBlock *Succ : successors(BB))
      if (!Self(Self, Succ))
        return false;
    S = 2;
    return true;
  };
  return Visit(Visit, &F.getEntryBlock());
}

static bool proveCFGV2ActualB1Shuffle(Function &F, const CFGV2ActualB1Plan &P) {
  // Each epoch overwrites every byte that its readers can observe. Therefore
  // no native-layout GEMM byte can leak across the shared epilogue join.
  const DataLayout &DL = F.getDataLayout();
  unsigned Barrier = 0, Stores = 0, Reads = 0;
  std::array<unsigned, 6144> Writers{}, Readers{};
  bool Started = false;
  auto Complete = [&]() {
    return llvm::count(Writers, 1U) == 4096 && llvm::count(Readers, 1U) == 4096;
  };
  for (Instruction &I : instructions(F)) {
    if (&I == P.Join)
      Started = true;
    if (!Started)
      continue;
    if (auto *Call = dyn_cast<CallBase>(&I)) {
      auto *II = dyn_cast<IntrinsicInst>(Call);
      if (!II)
        return false;
      switch (II->getIntrinsicID()) {
      case Intrinsic::amdgcn_raw_ptr_buffer_load:
      case Intrinsic::amdgcn_raw_ptr_buffer_store:
      case Intrinsic::amdgcn_make_buffer_rsrc:
      case Intrinsic::amdgcn_s_barrier:
      case Intrinsic::amdgcn_s_waitcnt:
      case Intrinsic::amdgcn_sched_barrier:
      case Intrinsic::amdgcn_s_setprio:
        break;
      default:
        return false;
      }
    }
    if (auto *II = dyn_cast<IntrinsicInst>(&I))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_s_barrier) {
        auto *Wait = dyn_cast_or_null<IntrinsicInst>(II->getPrevNode());
        if (!Wait || Wait->getIntrinsicID() != Intrinsic::amdgcn_s_waitcnt ||
            !match(Wait->getArgOperand(0), m_SpecificInt(49279)))
          return false;
        if (!(Barrier & 1)) {
          if (Barrier && !Complete())
            return false;
          Writers.fill(0);
          Readers.fill(0);
        } else if (llvm::count(Writers, 1U) != 4096)
          return false;
        ++Barrier;
      }
    Value *Pointer = nullptr;
    bool Write = false;
    uint64_t Bytes = 0;
    if (auto *S = dyn_cast<StoreInst>(&I)) {
      if (S->getPointerAddressSpace() == 3) {
        if (!S->isSimple() || !S->getValueOperand()->getType()->isIntegerTy(32))
          return false;
        Pointer = S->getPointerOperand();
        Write = true;
        Bytes = 4;
        ++Stores;
      }
    } else if (auto *L = dyn_cast<LoadInst>(&I)) {
      if (L->getPointerAddressSpace() == 3) {
        if (!L->isSimple())
          return false;
        Pointer = L->getPointerOperand();
        Bytes = DL.getTypeStoreSize(L->getType()).getFixedValue();
        if (Bytes != 4 && Bytes != 8)
          return false;
        ++Reads;
      }
    }
    if (!Pointer)
      continue;
    if (!Barrier || Write != bool(Barrier & 1))
      return false;
    for (unsigned Lane = 0; Lane != 256; ++Lane) {
      CFGV2ActualB1Eval E(P, DL, Lane);
      auto Off = E.pointer(Pointer, P.Tile);
      if (!Off || *Off < 0 || uint64_t(*Off) + Bytes > 24576 || *Off % 4)
        return false;
      for (unsigned Byte = 0; Byte != Bytes; Byte += 4) {
        unsigned Word = (*Off + Byte) / 4;
        if (Write) {
          if (++Writers[Word] != 1)
            return false;
        } else if (Writers[Word] != 1 || ++Readers[Word] != 1)
          return false;
      }
    }
  }
  return Barrier == 16 && Stores == 128 && Reads == 71 && Complete();
}

static bool proveCFGV2ActualB1Transport(const CFGV2ActualB1Plan &P) {
  auto Layout = DirectLDSLayout::create("gfx90a", 64, 16);
  if (!Layout)
    return false;
  std::array<int, 6144> Native;
  Native.fill(-1);
  for (unsigned G = 0; G != 6; ++G)
    for (unsigned T = 0; T != 256; ++T)
      for (unsigned J = 0; J != 4; ++J) {
        unsigned Offset = G * 4096 + (T / 64) * Layout->getFootprintBytes() +
                          *Layout->getByteOffset(T % 64, J);
        if (Offset % 4 || Offset >= 24576 || Native[Offset / 4] != -1)
          return false;
        Native[Offset / 4] = (G * 256 + T) * 4 + J;
      }
  if (is_contained(Native, -1))
    return false;
  for (const auto &Pair : P.Pairs)
    for (unsigned T = 0; T != 256; ++T) {
      unsigned Q = Pair.IsB ? 8 + 2 * Pair.Repeat : 2 * Pair.Repeat;
      unsigned Off = ckB128ReaderByte(T, Q) - (Pair.IsB ? 16384 : 0);
      unsigned HalfRow = Off >> 7;
      unsigned KLayer = ((Off >> 4) & 7) ^ (HalfRow & 7);
      unsigned Row = 2 * HalfRow + (KLayer & 1), K0 = KLayer >> 1;
      unsigned Producer = 4 * (Row >> (Pair.IsB ? 1 : 2)) + K0;
      unsigned Group = (Pair.IsB ? 4 : 0) + (Row & (Pair.IsB ? 1 : 3));
      std::array<unsigned, 4> Planes{};
      for (unsigned J = 0; J != 4; ++J) {
        unsigned Plane = Group * 4096 +
                         (Producer >> 6) * Layout->getFootprintBytes() +
                         ((Producer >> 2) & 15) * *Layout->getByteOffset(4, 0) +
                         *Layout->getByteOffset(0, J);
        if (Plane % 16 || Plane + 15 >= 24576)
          return false;
        Planes[J] = Plane;
        for (unsigned U = 0; U != 4; ++U)
          if (Native[(Plane + 4 * U) / 4] !=
              int((Group * 256 + (Producer & ~3U) + U) * 4 + J))
            return false;
        for (unsigned K = 0; K != 2; ++K) {
          unsigned Source = Producer + K;
          unsigned Old = ckB128ReaderByte(T, Q + K) + 4 * J;
          unsigned OldRow = (Group < 4 ? 4 : 2) * (Source >> 2) +
                            (Group < 4 ? Group : Group - 4);
          if (Old != (Group < 4 ? 0 : 16384) + ckB128Byte(OldRow, Source & 3) +
                         4 * J ||
              Native[(Plane + 4 * ((K0 & 2) + K)) / 4] !=
                  int((Group * 256 + Source) * 4 + J))
            return false;
        }
      }
      for (unsigned J = 0; J != 4; ++J)
        for (unsigned K = J + 1; K != 4; ++K)
          if (Planes[J] == Planes[K])
            return false;
    }
  return true;
}

static void applyCFGV2ActualB1(Function &F, const CFGV2ActualB1Plan &P) {
  // Every fallible proof precedes this commit point. Bind each original record
  // use to one shared choice before any version, guard, or producer is built.
  std::array<Value *, 7> SharedIntegerChoices{};
  for (unsigned I = 0; I != P.IntegerRoots.size(); ++I) {
    const auto &Root = P.IntegerRoots[I];
    IRBuilder<> Normalize(Root.Load->getNextNode());
    auto *Choice = cast<FreezeInst>(Normalize.CreateFreeze(
        Root.Load, "c2.i32.byte" + Twine(Root.Byte) + ".freeze"));
    Root.Load->replaceUsesWithIf(Choice,
                                 [&](Use &U) { return U.getUser() != Choice; });
    SharedIntegerChoices[I] = Choice;
  }

  // Move the one accepted pure B-extent closure. Do not clone it or move a
  // memory read. Both exact AS8 constructors now precede the admission seam.
  for (Instruction *I : P.BExtentMotion)
    I->moveBefore(P.Raw[0]->getIterator());
  IRBuilder<> SnapshotBuilder(P.Raw[0]);
  std::array<Value *, 2> Snapshots{
      SnapshotBuilder.CreateFreeze(P.Resources[0], "c2.snapshot.a"),
      SnapshotBuilder.CreateFreeze(P.Resources[1], "c2.snapshot.b")};

  // Scope declarations are before the split and dominate both versions. Their
  // metadata stays intact.
  BasicBlock *Prefix = P.Preheader;
  BasicBlock *Classic =
      Prefix->splitBasicBlock(P.Raw[0], "ck.b1.classic.prefetch");
  BasicBlock *Epilogue = P.Drain->splitBasicBlock(P.Join, "ck.b1.epilogue");
  ValueToValueMapTy Map;
  for (const auto &[I, Value] : P.GuardedConstants)
    Map[I] = ConstantInt::get(F.getContext(), Value);
  SmallVector<BasicBlock *, 3> Old{Classic, P.Body, P.Drain}, Fast;
  for (BasicBlock *BB : Old) {
    BasicBlock *Clone = CloneBasicBlock(BB, Map, ".b1.direct", &F);
    Map[BB] = Clone;
    Fast.push_back(Clone);
  }
  for (BasicBlock *BB : Fast)
    for (Instruction &I : *BB)
      RemapInstruction(&I, Map,
                       RF_IgnoreMissingLocals | RF_NoModuleLevelChanges);
  for (Instruction *I : P.Escapes) {
    SmallVector<Use *, 8> Uses;
    for (Use &U : I->uses())
      if (auto *User = dyn_cast<Instruction>(U.getUser()))
        if (User->getParent() == Epilogue)
          Uses.push_back(&U);
    auto *Phi =
        PHINode::Create(I->getType(), 2, "ck.b1.result", Epilogue->begin());
    Phi->addIncoming(I, P.Drain);
    Phi->addIncoming(cast<Value>(Map.lookup(I)), Fast[2]);
    for (Use *U : Uses)
      U->set(Phi);
  }
  auto Mapped = [&](Value *V) -> Value * {
    auto It = Map.find(V);
    return It == Map.end() ? V : static_cast<Value *>(It->second);
  };

  IRBuilder<> Guard(Prefix->getTerminator());
  auto AndChain = [&](ArrayRef<Value *> Inputs, const Twine &Stem,
                      const Twine &ResultName) -> Value * {
    assert(!Inputs.empty());
    Value *Result = Inputs.front();
    for (unsigned I = 1; I != Inputs.size(); ++I)
      Result = Guard.CreateAnd(Result, Inputs[I],
                               I + 1 == Inputs.size() ? ResultName
                                                      : Stem + "." + Twine(I));
    return Result;
  };

  SmallVector<Value *, 10> IntegerChecks;
  for (unsigned I = 0; I != P.IntegerRoots.size(); ++I) {
    const auto &Root = P.IntegerRoots[I];
    IntegerChecks.push_back(Guard.CreateICmpEQ(
        SharedIntegerChoices[I], Guard.getInt32(Root.Required),
        "c2.i32.byte" + Twine(Root.Byte) + ".eq"));
  }
  IntegerChecks.push_back(
      Guard.CreateICmpEQ(P.NChoice, Guard.getInt32(128), "c2.n.fr.eq"));
  IntegerChecks.push_back(
      Guard.CreateICmpEQ(P.GroupIDs[0], Guard.getInt32(0), "c2.group.z.eq"));
  IntegerChecks.push_back(
      Guard.CreateICmpEQ(P.GroupIDs[1], Guard.getInt32(0), "c2.group.x.eq"));
  Value *IntegerEligibility =
      AndChain(IntegerChecks, "c2.integer.and", "c2.integer.eligibility");

  auto CheckResource = [&](Value *Snapshot, unsigned AB) -> Value * {
    StringRef Name = AB ? "b" : "a";
    uint64_t Extent = AB ? 32768 : 65536;
    Value *Bits = Guard.CreatePtrToInt(Snapshot, Guard.getInt128Ty(),
                                       "c2.resource." + Name + ".bits");
    Value *Base = Guard.CreateAnd(
        Bits,
        ConstantInt::get(Guard.getInt128Ty(), APInt::getLowBitsSet(128, 48)),
        "c2.resource." + Name + ".base");
    Value *Aligned = Guard.CreateICmpEQ(
        Guard.CreateAnd(Base, ConstantInt::get(Guard.getInt128Ty(), 15)),
        ConstantInt::get(Guard.getInt128Ty(), 0),
        "c2.resource." + Name + ".aligned");
    Value *InAddressRange = Guard.CreateICmpULE(
        Base, ConstantInt::get(Guard.getInt128Ty(), (1ULL << 48) - Extent),
        "c2.resource." + Name + ".range");
    Value *Stride =
        Guard.CreateTrunc(Guard.CreateLShr(Bits, 48), Guard.getInt16Ty(),
                          "c2.resource." + Name + ".stride");
    Value *StrideOK = Guard.CreateICmpEQ(Stride, Guard.getInt16(0),
                                         "c2.resource." + Name + ".stride.eq");
    Value *ObservedExtent =
        Guard.CreateTrunc(Guard.CreateLShr(Bits, 64), Guard.getInt32Ty(),
                          "c2.resource." + Name + ".extent");
    Value *ExtentOK = Guard.CreateICmpEQ(ObservedExtent, Guard.getInt32(Extent),
                                         "c2.resource." + Name + ".extent.eq");
    Value *Configuration =
        Guard.CreateTrunc(Guard.CreateLShr(Bits, 96), Guard.getInt32Ty(),
                          "c2.resource." + Name + ".configuration");
    Value *ConfigurationOK =
        Guard.CreateICmpEQ(Configuration, Guard.getInt32(0x20000),
                           "c2.resource." + Name + ".configuration.eq");
    SmallVector<Value *, 5> Checks{Aligned, InAddressRange, StrideOK, ExtentOK,
                                   ConfigurationOK};
    return AndChain(Checks, "c2.resource." + Name + ".and",
                    "c2.resource." + Name + ".ok");
  };
  Value *ResourceA = CheckResource(Snapshots[0], 0);
  Value *ResourceB = CheckResource(Snapshots[1], 1);
  Value *ResourcesEligibility =
      Guard.CreateAnd(ResourceA, ResourceB, "c2.resources.eligibility");
  Value *LocalEligibility =
      Guard.CreateAnd(IntegerEligibility, ResourcesEligibility,
                      "c2.local.complete.eligibility");

  auto *Dispatch = Intrinsic::getOrInsertDeclaration(
      F.getParent(), Intrinsic::amdgcn_dispatch_ptr);
  Value *Packet = Guard.CreateCall(Dispatch, {}, "c2.geometry.packet");
  auto GeometryField = [&](unsigned Byte, Type *Ty, uint64_t Required,
                           Align Alignment, const Twine &Name) {
    Value *Pointer =
        Guard.CreateGEP(Guard.getInt8Ty(), Packet, Guard.getInt64(Byte));
    Value *Field = Guard.CreateAlignedLoad(Ty, Pointer, Alignment,
                                           "c2.geometry." + Name + ".value");
    return Guard.CreateICmpEQ(Field, ConstantInt::get(Ty, Required),
                              "c2.geometry." + Name);
  };
  SmallVector<Value *, 6> GeometryChecks{
      GeometryField(4, Guard.getInt16Ty(), 256, Align(2), "wg.x"),
      GeometryField(6, Guard.getInt16Ty(), 1, Align(2), "wg.y"),
      GeometryField(8, Guard.getInt16Ty(), 1, Align(2), "wg.z"),
      GeometryField(12, Guard.getInt32Ty(), 256, Align(4), "grid.x"),
      GeometryField(16, Guard.getInt32Ty(), 1, Align(4), "grid.y"),
      GeometryField(20, Guard.getInt32Ty(), 1, Align(4), "grid.z")};
  Value *GeometryEligibility =
      AndChain(GeometryChecks, "c2.geometry.and", "c2.geometry.eligibility");

  auto *VoteType = ArrayType::get(Guard.getInt32Ty(), 4);
  auto *Votes = new GlobalVariable(
      *F.getParent(), VoteType, false, GlobalValue::InternalLinkage,
      PoisonValue::get(VoteType),
      Twine("llvm.amdgcn.kernel.") + F.getName() + ".c2.votes", nullptr,
      GlobalVariable::NotThreadLocal, AMDGPUAS::LOCAL_ADDRESS);
  Votes->setAlignment(Align(16));
  Type *LocalIntPtr =
      F.getDataLayout().getIntPtrType(F.getContext(), AMDGPUAS::LOCAL_ADDRESS);
  auto *VoteMin = ConstantAsMetadata::get(ConstantInt::get(LocalIntPtr, 24576));
  auto *VoteMax = ConstantAsMetadata::get(ConstantInt::get(LocalIntPtr, 24577));
  Votes->setMetadata(LLVMContext::MD_absolute_symbol,
                     MDNode::get(F.getContext(), {VoteMin, VoteMax}));

  BasicBlock *Agreement =
      BasicBlock::Create(F.getContext(), "c2.agreement", &F, Classic);
  BasicBlock *VoteWrite =
      BasicBlock::Create(F.getContext(), "c2.agreement.write", &F, Classic);
  BasicBlock *VotePublish =
      BasicBlock::Create(F.getContext(), "c2.agreement.publish", &F, Classic);
  Prefix->getTerminator()->eraseFromParent();
  CondBrInst::Create(GeometryEligibility, Agreement, Classic, Prefix);

  IRBuilder<> Agree(Agreement);
  Value *Wave = Agree.CreateLShr(P.ThreadID, 6, "c2.agreement.wave");
  Value *Lane =
      Agree.CreateAnd(P.ThreadID, Agree.getInt32(63), "c2.agreement.lane");
  Value *Ballot =
      Agree.CreateIntrinsic(Intrinsic::amdgcn_ballot, Agree.getInt64Ty(),
                            {LocalEligibility}, nullptr, "c2.agreement.ballot");
  Value *WavePass = Agree.CreateICmpEQ(Ballot, Agree.getInt64(UINT64_MAX),
                                       "c2.agreement.wave.pass");
  Value *Vote =
      Agree.CreateZExt(WavePass, Agree.getInt32Ty(), "c2.agreement.vote");
  Value *Leader =
      Agree.CreateICmpEQ(Lane, Agree.getInt32(0), "c2.agreement.leader");
  Agree.CreateCondBr(Leader, VoteWrite, VotePublish);

  IRBuilder<> Write(VoteWrite);
  Value *Slot = Write.CreateInBoundsGEP(
      VoteType, Votes, {Write.getInt32(0), Wave}, "c2.agreement.slot");
  Write.CreateAlignedStore(Vote, Slot, Align(4));
  Write.CreateBr(VotePublish);

  IRBuilder<> Publish(VotePublish);
  const auto Scope = F.getContext().getOrInsertSyncScopeID("workgroup");
  Publish.CreateFence(AtomicOrdering::Release, Scope);
  Publish.CreateIntrinsic(Intrinsic::amdgcn_s_barrier, {});
  Publish.CreateFence(AtomicOrdering::Acquire, Scope);
  std::array<Value *, 4> VoteValues{};
  for (unsigned I = 0; I != VoteValues.size(); ++I) {
    Value *Pointer = Publish.CreateInBoundsGEP(
        VoteType, Votes, {Publish.getInt32(0), Publish.getInt32(I)});
    VoteValues[I] = Publish.CreateAlignedLoad(Publish.getInt32Ty(), Pointer,
                                              Align(I == 0   ? 16
                                                    : I == 2 ? 8
                                                             : 4),
                                              "c2.agreement.vote." + Twine(I));
  }
  Value *FirstPair =
      Publish.CreateAnd(VoteValues[0], VoteValues[1], "c2.agreement.and.0");
  Value *SecondPair =
      Publish.CreateAnd(VoteValues[2], VoteValues[3], "c2.agreement.and.1");
  Value *AllVotes =
      Publish.CreateAnd(FirstPair, SecondPair, "c2.agreement.all");
  Value *AgreedEligibility = Publish.CreateICmpNE(AllVotes, Publish.getInt32(0),
                                                  "c2.agreed.eligibility");
  Publish.CreateCondBr(AgreedEligibility, Fast[0], Classic);

  F.removeFnAttr("amdgpu-no-dispatch-ptr");
  F.addFnAttr("amdgpu-waves-per-eu", "2,2");
  F.addFnAttr("amdgpu-lds-size", "24592");
  auto *Direct = Intrinsic::getOrInsertDeclaration(
      F.getParent(), Intrinsic::amdgcn_gfx90a_as8_global_load_lds_x4);
  auto Layout = *DirectLDSLayout::create("gfx90a", 64, 16);
  Value *TID = P.ThreadID;
  SmallVector<CFGV2B128Pair, 24> Pairs;
  for (auto Pair : P.Pairs) {
    for (auto &Read : Pair.Reads)
      Read = cast<LoadInst>(Mapped(Read));
    Pairs.push_back(Pair);
  }
  for (unsigned S = 0; S != 4; ++S) {
    auto *Wait = cast<IntrinsicInst>(Mapped(P.PublicationWaits[S]));
    Wait->setArgOperand(
        0, ConstantInt::get(Wait->getArgOperand(0)->getType(), 112));
    IRBuilder<> B(cast<Instruction>(Mapped(P.Stores[S * 6])));
    for (unsigned G = 0; G != 6; ++G) {
      // The preflight proves this late expression equal to the exact original
      // raw i32 offset for every admitted lane, with no wrap and full range.
      Value *Row = B.CreateAdd(
          B.CreateMul(B.CreateLShr(TID, 2), B.getInt32(G < 4 ? 4 : 2)),
          B.getInt32(G < 4 ? G : G - 4));
      Value *Offset =
          B.CreateAdd(B.CreateMul(Row, B.getInt32(256)),
                      B.CreateAdd(B.CreateMul(B.CreateAnd(TID, B.getInt32(3)),
                                              B.getInt32(16)),
                                  B.getInt32(64 * S)));
      Value *WaveBase = B.CreateUDiv(TID, B.getInt32(64));
      Value *LDSOffset = B.CreateAdd(
          B.CreateMul(WaveBase, B.getInt32(Layout.getFootprintBytes())),
          B.getInt32(4096 * G));
      Value *Scalar = B.CreateIntrinsic(Intrinsic::amdgcn_readfirstlane,
                                        {B.getInt32Ty()}, {LDSOffset});
      Value *Dst = B.CreateGEP(B.getInt8Ty(), P.Tile, Scalar);
      // Never copy global-only alias metadata to this mixed read/write call.
      B.CreateCall(Direct,
                   {Snapshots[G < 4 ? 0 : 1], Dst, B.getInt32(16), Offset,
                    B.getInt32(0), B.getInt32(0), B.getInt32(0)});
    }
  }
  remapCFGV2B128Pairs(P.Tile, Pairs);
  for (const auto &Pair : Pairs)
    for (LoadInst *Read : Pair.Reads)
      Read->eraseFromParent();
  for (StoreInst *Store : P.Stores)
    cast<Instruction>(Mapped(Store))->eraseFromParent();
  for (PHINode *Phi : P.Payloads)
    cast<Instruction>(Mapped(Phi))->eraseFromParent();
  for (IntrinsicInst *Raw : P.Raw)
    cast<Instruction>(Mapped(Raw))->eraseFromParent();
}

// Compute the prospective budget without changing the original module,
// function, attributes, declarations, or metadata on a rejected transaction.
static bool checkCFGV2ActualB1Resources(Function &F, const GCNSubtarget &ST,
                                        StringRef &Reason) {
  const auto Group = ST.getFlatWorkGroupSizes(F);
  auto LDS = F.getFnAttribute("amdgpu-lds-size");
  auto Waves = F.getFnAttribute("amdgpu-waves-per-eu");
  if (!Waves.isStringAttribute() || Waves.getValueAsString() != "2" ||
      !LDS.isStringAttribute() || LDS.getValueAsString() != "24576" ||
      Group != std::pair(1U, 256U)) {
    Reason = "actual-b1-original-occupancy-contract";
    return false;
  }
  auto Requested = AMDGPU::getIntegerPairAttribute(
      F, "amdgpu-waves-per-eu", {1, ST.getMaxWavesPerEU()}, true);
  auto NonRegister = ST.getOccupancyWithWorkGroupSizes(24576, Group);
  auto Effective = ST.getWavesPerEU(Group, 24576, F);
  errs() << "AMDGPU-DIRECT-LDS-ACTUAL-B1-ORIGINAL-RESOURCE {\"function\":\""
         << F.getName() << "\",\"workgroup_min\":" << Group.first
         << ",\"workgroup_max\":" << Group.second << ",\"lds_bytes\":24576,"
         << "\"requested_min\":" << Requested.first
         << ",\"requested_max\":" << Requested.second
         << ",\"nonregister_min\":" << NonRegister.first
         << ",\"nonregister_max\":" << NonRegister.second
         << ",\"effective_min\":" << Effective.first
         << ",\"effective_max\":" << Effective.second << "}\n";
  if (Effective != std::pair(2U, 2U)) {
    Reason = "actual-b1-original-request-not-exact-two";
    return false;
  }
  Module Private("ck.b1.resource", F.getContext());
  Private.setDataLayout(F.getDataLayout());
  Private.setTargetTriple(F.getParent()->getTargetTriple());
  Function *View =
      Function::Create(F.getFunctionType(), GlobalValue::ExternalLinkage,
                       "ck.b1.resource", Private);
  View->copyAttributesFrom(&F);
  View->setVisibility(GlobalValue::DefaultVisibility);
  View->setLinkage(GlobalValue::PrivateLinkage);
  View->setComdat(nullptr);
  View->setCallingConv(F.getCallingConv());
  View->removeFnAttr("amdgpu-no-dispatch-ptr");
  View->addFnAttr("amdgpu-waves-per-eu", "2,2");
  View->addFnAttr("amdgpu-lds-size", "24592");
  ValueToValueMapTy Map;
  for (auto [OldArg, NewArg] : zip(F.args(), View->args()))
    Map[&OldArg] = &NewArg;
  SmallVector<BasicBlock *, 12> Blocks;
  for (BasicBlock &BB : F) {
    BasicBlock *Clone = CloneBasicBlock(&BB, Map, ".resource", View);
    Map[&BB] = Clone;
    Blocks.push_back(Clone);
  }
  for (BasicBlock *BB : Blocks)
    for (Instruction &I : *BB)
      RemapInstruction(&I, Map,
                       RF_IgnoreMissingLocals | RF_NoModuleLevelChanges);
  const auto Fresh = checkCFGV2Resources(*View, ST);
  errs() << "AMDGPU-DIRECT-LDS-ACTUAL-B1-PROSPECTIVE-RESOURCE {\"accepted\":"
         << (Fresh.Accepted ? "true" : "false") << ",\"reason\":\""
         << Fresh.Reason << "\",\"lds_bytes\":24592,\"vote_bytes\":16,"
         << "\"sgpr_budget\":" << Fresh.Facts.SGPRBudget.value_or(0)
         << ",\"vector_budget\":" << Fresh.Facts.VectorBudget.value_or(0)
         << "}\n";
  if (!Fresh.Accepted)
    Reason = Fresh.Reason;
  return Fresh.Accepted;
}

static bool runCFGV2ActualB1(Function &F, UniformityInfo &UI, DominatorTree &DT,
                             PostDominatorTree &PDT, const GCNSubtarget &ST,
                             bool DAG) {
  StringRef Reason;
  auto Plan = buildCFGV2ActualB1Plan(F, UI, DT, ST, DAG, Reason);
  if (Plan && !proveCFGV2ActualB1PrefixParticipation(F, *Plan, PDT)) {
    Reason = "actual-b1-prefix-participation";
    Plan.reset();
  }
  if (Plan && !proveCFGV2ActualB1Transport(*Plan)) {
    Reason = "actual-b1-transport-footprint";
    Plan.reset();
  }
  if (Plan && !proveCFGV2ActualB1Shuffle(F, *Plan)) {
    Reason = "actual-b1-shuffle-handoff";
    Plan.reset();
  }
  bool Selected = false;
  if (Plan) {
    bool Resources = checkCFGV2ActualB1Resources(F, ST, Reason);
    DirectLDSRegionCostFacts Unknown;
    auto Cost = evaluateDirectLDSRegionCost(Unknown);
    Selected = Resources && allowsDirectLDSUnknownCostExperiment(
                                DirectLDSCFGV2Atomic,
                                DirectLDSCFGV2AllowUnknownCost, Cost.Reason);
    if (Resources && !Selected)
      Reason = "actual-b1-unknown-cost-needs-override";
  }
  bool FinalIRResourceGate = false;
  if (Selected) {
    applyCFGV2ActualB1(F, *Plan);
    const auto Final = checkCFGV2Resources(F, ST);
    FinalIRResourceGate = Final.Accepted && Final.LDSBytes == 24592;
    if (!FinalIRResourceGate)
      report_fatal_error(Twine("actual B1 final resource invariant failed: ") +
                         Final.Reason);
  }
  errs() << "AMDGPU-DIRECT-LDS-ACTUAL-B1 {\"function\":\"" << F.getName()
         << "\",\"legal\":" << (Plan ? "true" : "false") << ",\"reason\":\""
         << Reason << "\",\"ir_changed\":" << (Selected ? "true" : "false")
         << ",\"producers\":" << (Plan ? 24 : 0)
         << ",\"pairs\":" << (Plan ? 24 : 0)
         << ",\"agreement\":\"g1-g2-and-256\",\"vote_bytes\":16,"
         << "\"cost_status\":\"unknown\",\"final_ir_resource_gate\":"
         << (FinalIRResourceGate ? "true" : "false")
         << ",\"final_allocation\":\"unproved\","
            "\"actual_residency\":\"unproved\","
            "\"spill_freedom\":\"unproved\"}\n";
  return Selected;
}

static bool runCFGV2B128(Function &F, ScalarEvolution &SE, UniformityInfo &UI,
                         DominatorTree &DT, PostDominatorTree &PDT,
                         AAResults &AA, const GCNSubtarget &ST,
                         bool LoopBackend) {
  StringRef Reason;
  const auto Plan =
      buildCFGV2B128Plan(F, SE, UI, DT, PDT, AA, ST, LoopBackend, Reason);
  const auto [Resources, Cost] =
      reportCFGV2ResourceCost(F, Plan ? &Plan->Publication : nullptr, ST);
  bool Selected =
      Plan && Resources &&
      allowsDirectLDSUnknownCostExperiment(
          DirectLDSCFGV2Atomic, DirectLDSCFGV2AllowUnknownCost, Cost);
  bool Changed = Selected && applyCFGV2B128Plan(F, *Plan, DT);
  errs() << "AMDGPU-DIRECT-LDS-CFG-V2-B128 {\"function\":\"" << F.getName()
         << "\",\"legal\":" << (Plan ? "true" : "false") << ",\"reason\":\""
         << (Plan ? "" : Reason)
         << "\",\"pairs\":" << (Plan ? Plan->Pairs.size() : 0)
         << ",\"producers\":" << (Plan ? Plan->Publication.Producers.size() : 0)
         << ",\"reader_width_bytes\":16,\"old_reads_per_stage\":12,"
            "\"transport_reads_per_stage\":24,\"used_words_per_transport\":2,"
            "\"unused_words_per_transport\":2,\"mfma_per_stage\":64,"
            "\"automatic_eligible\":false,\"ir_changed\":"
         << (Changed ? "true" : "false") << ",\"producer_proofs\":[";
  if (Plan) {
    const auto &P = Plan->Publication;
    for (unsigned I = 0; I != P.Producers.size(); ++I) {
      const auto &V = P.Producers[I];
      if (I)
        errs() << ',';
      errs() << "{\"index\":" << I << ",\"stage\":" << V.Stage
             << ",\"group_base\":" << V.GroupBase
             << ",\"old_load\":" << P.Ordinal.lookup(V.Load)
             << ",\"old_store\":" << P.Ordinal.lookup(V.Stores[0])
             << ",\"insert_before\":"
             << P.Ordinal.lookup(P.Stages[V.Stage].InsertBefore)
             << ",\"residual_min\":" << V.Address.Min
             << ",\"residual_max\":" << V.Address.Max
             << ",\"complete_max\":" << V.Address.Max + 15
             << ",\"source_equality\":true,\"motion_proved\":true}";
    }
  }
  errs() << ']';
  if (Plan && Plan->Publication.Repeated)
    errs() << ",\"loop_form\":\"ck-interwave-v2-full-step2\","
              "\"body_executions_min\":1,\"body_executions_max\":64,"
              "\"taken_backedges\":\"T-1\",\"dynamic_stages\":\"2*T+2\","
              "\"dynamic_producers\":\"6*(2*T+2)\","
              "\"dynamic_additional_b128_reads\":\"12*(2*T+2)\","
              "\"setup_base_work_cost\":null,\"dynamic_base_work_cost\":null,"
              "\"whole_symbol_cost\":null,\"loop_proofs_complete\":true";
  errs() << ",\"logical_words_per_workgroup_stage\":12288,"
            "\"physical_source_words_per_stage\":6144,"
            "\"additional_b128_reads_per_region\":"
         << (Plan && Plan->Publication.Repeated ? "null" : "48")
         << ","
            "\"publication_windows_proved\":"
         << (Plan ? 4 : 0) << "}\n";
  return Changed;
}

static bool runCFGV2Publication(Function &F, ScalarEvolution &SE,
                                UniformityInfo &UI, DominatorTree &DT,
                                PostDominatorTree &PDT, AAResults &AA,
                                const GCNSubtarget &ST, bool LoopBackend) {
  for (Instruction &I : instructions(F))
    if (auto *II = dyn_cast<IntrinsicInst>(&I))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_raw_ptr_buffer_load &&
          II->getType() == FixedVectorType::get(Type::getInt32Ty(F.getContext()), 4))
        return runCFGV2ActualB1(F, UI, DT, PDT, ST, LoopBackend);
  for (Instruction &I : instructions(F))
    if (auto *II = dyn_cast<IntrinsicInst>(&I))
      if (II->getIntrinsicID() == Intrinsic::amdgcn_mfma_i32_32x32x8i8)
        return runCFGV2B128(F, SE, UI, DT, PDT, AA, ST, LoopBackend);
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
        *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)),
        TM.getOptLevel() >= CodeGenOptLevel::Default &&
            !TM.Options.EnableGlobalISel &&
            getCGPassBuilderOption().EnableGlobalISelOption !=
                cl::boolOrDefault::BOU_TRUE);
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
          *static_cast<const GCNSubtarget *>(TM.getSubtargetImpl(F)),
          TM.getOptLevel() >= CodeGenOptLevel::Default &&
              !TM.Options.EnableGlobalISel &&
              getCGPassBuilderOption().EnableGlobalISelOption !=
                  cl::boolOrDefault::BOU_TRUE)) {
    return PreservedAnalyses::none();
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
