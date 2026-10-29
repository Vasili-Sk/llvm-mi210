//===- AMDGPUDirectLDSProfitability.cpp - Direct LDS cost model -----------===//
//
// Part of the LLVM Project, under the Apache License v2.0 with LLVM Exceptions.
// See https://llvm.org/LICENSE.txt for license information.
// SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
//
//===----------------------------------------------------------------------===//

#include "AMDGPUDirectLDSProfitability.h"
#include "llvm/Support/ErrorHandling.h"
#include <cassert>
#include <iterator>
#include <limits>

using namespace llvm;
using namespace llvm::AMDGPU;

StringRef AMDGPU::getDirectLDSProfitReasonName(DirectLDSProfitReason Reason) {
  switch (Reason) {
  case DirectLDSProfitReason::Profitable:
    return "profitable";
  case DirectLDSProfitReason::UnsupportedLayout:
    return "unsupported-layout";
  case DirectLDSProfitReason::IncompleteLayout:
    return "incomplete-layout";
  case DirectLDSProfitReason::UnknownFact:
    return "unknown-fact";
  case DirectLDSProfitReason::InvalidInput:
    return "invalid-input";
  case DirectLDSProfitReason::Overflow:
    return "overflow";
  case DirectLDSProfitReason::ZeroLoopTrips:
    return "zero-loop-trips";
  case DirectLDSProfitReason::NoDirectLoads:
    return "no-direct-loads";
  case DirectLDSProfitReason::NoRemovedDSWrites:
    return "no-removed-ds-writes";
  case DirectLDSProfitReason::NoRemovedStagingVGPRs:
    return "no-removed-staging-vgprs";
  case DirectLDSProfitReason::RegisterFactsInconsistent:
    return "register-facts-inconsistent";
  case DirectLDSProfitReason::OccupancyFactsInconsistent:
    return "occupancy-facts-inconsistent";
  case DirectLDSProfitReason::OccupancyLossUnpriced:
    return "occupancy-loss-unpriced";
  case DirectLDSProfitReason::NotProfitable:
    return "not-profitable";
  case DirectLDSProfitReason::OccupancyLossNotPaid:
    return "occupancy-loss-not-paid";
  case DirectLDSProfitReason::MissingResourceProof:
    return "missing-resource-proof";
  case DirectLDSProfitReason::UnenforcedOccupancyProof:
    return "unenforced-occupancy-proof";
  }
  llvm_unreachable("invalid direct LDS profit reason");
}

static DirectLDSProfitResult
result(DirectLDSProfitReason Reason,
       DirectLDSLayoutMatch Match = DirectLDSLayoutMatch::Match) {
  DirectLDSProfitResult Result;
  Result.Reason = Reason;
  Result.LayoutMatch = Match;
  return Result;
}

DirectLDSProfitResult AMDGPU::evaluateDirectLDSProfitability(
    StringRef GPU, unsigned WaveSize, unsigned WidthBytes,
    const DirectLDSLayoutProof &Proof, const DirectLDSCostFacts &F) {
  std::optional<DirectLDSLayout> Layout =
      DirectLDSLayout::create(GPU, WaveSize, WidthBytes);
  if (!Layout)
    return result(DirectLDSProfitReason::UnsupportedLayout);

  DirectLDSLayoutMatch Match = matchDirectLDSLayout(*Layout, Proof);
  if (Match != DirectLDSLayoutMatch::Match)
    return result(DirectLDSProfitReason::IncompleteLayout, Match);

#define REQUIRE_FACT(Name)                                                     \
  if (!F.Name)                                                                 \
  return result(DirectLDSProfitReason::UnknownFact)
  REQUIRE_FACT(LoopTripCount);
  REQUIRE_FACT(ClassicInstructionsPerTrip);
  REQUIRE_FACT(DirectInstructionsPerTrip);
  REQUIRE_FACT(SetupInstructions);
  REQUIRE_FACT(OneTimeM0SetupInstructions);
  REQUIRE_FACT(OneTimeOtherSetupInstructions);
  REQUIRE_FACT(DirectLoadsPerTrip);
  REQUIRE_FACT(ReplacedGlobalLoadInstructionsPerTrip);
  REQUIRE_FACT(ReplacedGlobalLoadBytesPerTrip);
  REQUIRE_FACT(RemovedDSWritesPerTrip);
  REQUIRE_FACT(RemovedGlobalAddressInstructionsPerTrip);
  REQUIRE_FACT(RemovedLDSAddressInstructionsPerTrip);
  REQUIRE_FACT(RemovedWaitInstructionsPerTrip);
  REQUIRE_FACT(RemovedOtherInstructionsPerTrip);
  REQUIRE_FACT(AddedDirectLoadInstructionsPerTrip);
  REQUIRE_FACT(AddedGlobalAddressInstructionsPerTrip);
  REQUIRE_FACT(AddedLDSAddressInstructionsPerTrip);
  REQUIRE_FACT(AddedWaitInstructionsPerTrip);
  REQUIRE_FACT(AddedHazardRepairInstructionsPerTrip);
  REQUIRE_FACT(AddedM0SetupInstructionsPerTrip);
  REQUIRE_FACT(AddedOtherInstructionsPerTrip);
#undef REQUIRE_FACT

  if (*F.LoopTripCount == 0)
    return result(DirectLDSProfitReason::ZeroLoopTrips);
  if (*F.DirectLoadsPerTrip == 0)
    return result(DirectLDSProfitReason::NoDirectLoads);
  uint64_t DirectLoadBytes;
  if (*F.DirectLoadsPerTrip > std::numeric_limits<uint64_t>::max() / WidthBytes)
    return result(DirectLDSProfitReason::Overflow);
  DirectLoadBytes = *F.DirectLoadsPerTrip * WidthBytes;
  if (*F.AddedDirectLoadInstructionsPerTrip != *F.DirectLoadsPerTrip ||
      DirectLoadBytes != *F.ReplacedGlobalLoadBytesPerTrip ||
      *F.OneTimeM0SetupInstructions > *F.SetupInstructions ||
      *F.OneTimeOtherSetupInstructions !=
          *F.SetupInstructions - *F.OneTimeM0SetupInstructions)
    return result(DirectLDSProfitReason::InvalidInput);
  if (*F.RemovedDSWritesPerTrip == 0)
    return result(DirectLDSProfitReason::NoRemovedDSWrites);
  bool HasOccupancyLoss = false;
  uint64_t OccupancyLossCost = 0;
  if (F.ResourceProofMode == DirectLDSResourceProofMode::ExactPostRAFacts) {
    if (!F.RemovedStagingVGPRs)
      return result(DirectLDSProfitReason::UnknownFact);
    if (*F.RemovedStagingVGPRs == 0)
      return result(DirectLDSProfitReason::NoRemovedStagingVGPRs);
#define REQUIRE_RESOURCE_FACT(Name)                                            \
  if (!F.Name)                                                                 \
  return result(DirectLDSProfitReason::UnknownFact)
    REQUIRE_RESOURCE_FACT(ClassicVGPRs);
    REQUIRE_RESOURCE_FACT(DirectVGPRs);
    REQUIRE_RESOURCE_FACT(ClassicOccupancyWaves);
    REQUIRE_RESOURCE_FACT(DirectOccupancyWaves);
    REQUIRE_RESOURCE_FACT(OccupancyLossInstructionCost);
#undef REQUIRE_RESOURCE_FACT
    if (*F.ClassicVGPRs == 0 || *F.DirectVGPRs == 0 ||
        (*F.ClassicVGPRs > *F.DirectVGPRs &&
         *F.ClassicVGPRs - *F.DirectVGPRs > *F.RemovedStagingVGPRs))
      return result(DirectLDSProfitReason::RegisterFactsInconsistent);
    if (*F.ClassicOccupancyWaves == 0 || *F.DirectOccupancyWaves == 0 ||
        (*F.DirectOccupancyWaves >= *F.ClassicOccupancyWaves &&
         *F.OccupancyLossInstructionCost != 0))
      return result(DirectLDSProfitReason::OccupancyFactsInconsistent);
    HasOccupancyLoss = *F.DirectOccupancyWaves < *F.ClassicOccupancyWaves;
    OccupancyLossCost = *F.OccupancyLossInstructionCost;
    if (HasOccupancyLoss && OccupancyLossCost == 0)
      return result(DirectLDSProfitReason::OccupancyLossUnpriced);
  } else {
    if (!F.RemovedExclusivePayloadDwords || !F.AddedDivergentOffsetDwords ||
        !F.NetDivergentDwordDelta || !F.TargetMaxOccupancyWaves ||
        !F.EffectiveOccupancyWaves || !F.NonRegisterOccupancyWaves ||
        !F.RegisterBudgetOccupancyWaves || !F.MaxVGPRsAtTargetOccupancy ||
        !F.MaxSGPRsAtTargetOccupancy)
      return result(DirectLDSProfitReason::MissingResourceProof);
    if (*F.RemovedExclusivePayloadDwords == 0 ||
        *F.AddedDivergentOffsetDwords == 0 ||
        *F.NetDivergentDwordDelta !=
            int64_t(*F.AddedDivergentOffsetDwords) -
                int64_t(*F.RemovedExclusivePayloadDwords) ||
        *F.NetDivergentDwordDelta > 0 || *F.TargetMaxOccupancyWaves == 0 ||
        *F.EffectiveOccupancyWaves != *F.TargetMaxOccupancyWaves ||
        *F.NonRegisterOccupancyWaves != *F.TargetMaxOccupancyWaves ||
        *F.RegisterBudgetOccupancyWaves != *F.TargetMaxOccupancyWaves ||
        *F.MaxVGPRsAtTargetOccupancy == 0 || *F.MaxSGPRsAtTargetOccupancy == 0)
      return result(DirectLDSProfitReason::UnenforcedOccupancyProof);
  }

  auto CheckedAdd = [](uint64_t A, uint64_t B, uint64_t &Sum) {
    if (B > std::numeric_limits<uint64_t>::max() - A)
      return false;
    Sum = A + B;
    return true;
  };
  uint64_t Removed = 0;
  uint64_t Added = 0;
  if (!CheckedAdd(*F.RemovedDSWritesPerTrip,
                  *F.ReplacedGlobalLoadInstructionsPerTrip, Removed) ||
      !CheckedAdd(Removed, *F.RemovedGlobalAddressInstructionsPerTrip,
                  Removed) ||
      !CheckedAdd(Removed, *F.RemovedLDSAddressInstructionsPerTrip, Removed) ||
      !CheckedAdd(Removed, *F.RemovedWaitInstructionsPerTrip, Removed) ||
      !CheckedAdd(Removed, *F.RemovedOtherInstructionsPerTrip, Removed) ||
      !CheckedAdd(*F.AddedDirectLoadInstructionsPerTrip,
                  *F.AddedGlobalAddressInstructionsPerTrip, Added) ||
      !CheckedAdd(Added, *F.AddedLDSAddressInstructionsPerTrip, Added) ||
      !CheckedAdd(Added, *F.AddedWaitInstructionsPerTrip, Added) ||
      !CheckedAdd(Added, *F.AddedHazardRepairInstructionsPerTrip, Added) ||
      !CheckedAdd(Added, *F.AddedM0SetupInstructionsPerTrip, Added) ||
      !CheckedAdd(Added, *F.AddedOtherInstructionsPerTrip, Added))
    return result(DirectLDSProfitReason::Overflow);
  uint64_t ClassicPlusAdded;
  uint64_t DirectPlusRemoved;
  if (!CheckedAdd(*F.ClassicInstructionsPerTrip, Added, ClassicPlusAdded) ||
      !CheckedAdd(*F.DirectInstructionsPerTrip, Removed, DirectPlusRemoved))
    return result(DirectLDSProfitReason::Overflow);
  if (ClassicPlusAdded != DirectPlusRemoved)
    return result(DirectLDSProfitReason::InvalidInput);

  auto CheckedMultiply = [](uint64_t A, uint64_t B, uint64_t &Product) {
    if (A != 0 && B > std::numeric_limits<uint64_t>::max() / A)
      return false;
    Product = A * B;
    return true;
  };
  uint64_t ClassicDynamic;
  uint64_t DirectLoop;
  uint64_t DirectDynamic;
  if (!CheckedMultiply(*F.ClassicInstructionsPerTrip, *F.LoopTripCount,
                       ClassicDynamic) ||
      !CheckedMultiply(*F.DirectInstructionsPerTrip, *F.LoopTripCount,
                       DirectLoop) ||
      *F.SetupInstructions > std::numeric_limits<uint64_t>::max() - DirectLoop)
    return result(DirectLDSProfitReason::Overflow);
  DirectDynamic = DirectLoop + *F.SetupInstructions;

  DirectLDSProfitResult Result;
  Result.ClassicDynamicInstructions = ClassicDynamic;
  Result.DirectDynamicInstructions = DirectDynamic;
  if (DirectDynamic >= ClassicDynamic) {
    Result.Reason = DirectLDSProfitReason::NotProfitable;
    return Result;
  }

  Result.InstructionSaving = ClassicDynamic - DirectDynamic;
  if (HasOccupancyLoss && Result.InstructionSaving <= OccupancyLossCost) {
    Result.Reason = DirectLDSProfitReason::OccupancyLossNotPaid;
    return Result;
  }

  Result.IsProfitable = true;
  Result.Reason = DirectLDSProfitReason::Profitable;
  return Result;
}

StringRef AMDGPU::getDirectLDSResourceReasonName(DirectLDSResourceReason R) {
  switch (R) {
  case DirectLDSResourceReason::Enforced:
    return "enforced-requested-allocation-target";
  case DirectLDSResourceReason::MissingFact:
    return "missing-resource-fact";
  case DirectLDSResourceReason::Unenforced:
    return "unenforced-requested-allocation-target";
  case DirectLDSResourceReason::Overflow:
    return "resource-arithmetic-overflow";
  }
  llvm_unreachable("invalid resource reason");
}

DirectLDSResourceReason AMDGPU::evaluateDirectLDSRequestedOccupancy(
    const DirectLDSRequestedOccupancyFacts &F) {
  if (!F.ArchitecturalMaxWaves || !F.RequestedWaves || !F.EffectiveWaves ||
      !F.NonRegisterMaxWaves || !F.RegisterBudgetMaxWaves || !F.SGPRBudget ||
      !F.VGPRBudget || !F.AGPRBudget || !F.VectorBudget)
    return DirectLDSResourceReason::MissingFact;
  if (*F.VGPRBudget > std::numeric_limits<uint64_t>::max() - *F.AGPRBudget)
    return DirectLDSResourceReason::Overflow;
  if (!*F.RequestedWaves || *F.RequestedWaves > *F.ArchitecturalMaxWaves ||
      *F.EffectiveWaves != *F.RequestedWaves ||
      *F.NonRegisterMaxWaves < *F.RequestedWaves ||
      *F.NonRegisterMaxWaves > *F.ArchitecturalMaxWaves ||
      *F.RegisterBudgetMaxWaves < *F.RequestedWaves ||
      *F.RegisterBudgetMaxWaves > *F.ArchitecturalMaxWaves ||
      *F.SGPRBudget > UINT32_MAX || *F.VectorBudget > UINT32_MAX ||
      !*F.SGPRBudget || !*F.VGPRBudget ||
      *F.VGPRBudget + *F.AGPRBudget > *F.VectorBudget)
    return DirectLDSResourceReason::Unenforced;
  return DirectLDSResourceReason::Enforced;
}

StringRef AMDGPU::getDirectLDSRegionCostTermName(DirectLDSRegionCostTerm Term) {
  static constexpr StringLiteral Names[] = {"removed-global-loads",
                                            "removed-ds-writes",
                                            "removed-address",
                                            "removed-waits",
                                            "removed-other",
                                            "added-direct-loads",
                                            "added-scalar-base-address",
                                            "added-residual-address",
                                            "added-lds-base-address",
                                            "added-m0",
                                            "added-waits",
                                            "added-hazard-repairs",
                                            "added-other",
                                            "one-time-setup"};
  static_assert(std::size(Names) == DirectLDSRegionCostTermCount);
  assert(unsigned(Term) < std::size(Names));
  return Names[unsigned(Term)];
}

DirectLDSRegionCostResult
AMDGPU::evaluateDirectLDSRegionCost(const DirectLDSRegionCostFacts &F) {
  DirectLDSRegionCostResult R;
  for (const auto &Term : F.Instructions)
    if (!Term)
      return R;
  for (unsigned I = 0; I != DirectLDSRegionCostTermCount; ++I) {
    uint64_t &Sum = I < unsigned(DirectLDSRegionCostTerm::AddedDirectLoads)
                        ? R.RemovedLowerBound
                        : R.AddedUpperBound;
    if (*F.Instructions[I] > std::numeric_limits<uint64_t>::max() - Sum) {
      R.Reason = DirectLDSProfitReason::Overflow;
      return R;
    }
    Sum += *F.Instructions[I];
  }
  if (R.RemovedLowerBound <= R.AddedUpperBound) {
    R.Reason = DirectLDSProfitReason::NotProfitable;
    return R;
  }
  R.SavingLowerBound = R.RemovedLowerBound - R.AddedUpperBound;
  R.IsBeneficial = true;
  R.Reason = DirectLDSProfitReason::Profitable;
  return R;
}

bool AMDGPU::allowsDirectLDSUnknownCostExperiment(
    bool Feature, bool Override, DirectLDSProfitReason CostReason) {
  return Feature && Override &&
         CostReason == DirectLDSProfitReason::UnknownFact;
}
