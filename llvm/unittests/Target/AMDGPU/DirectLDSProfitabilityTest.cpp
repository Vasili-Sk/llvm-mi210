//===- DirectLDSProfitabilityTest.cpp -------------------------------------===//

#include "AMDGPUDirectLDSProfitability.h"
#include "gtest/gtest.h"
#include <limits>
#include <vector>

using namespace llvm;
using namespace llvm::AMDGPU;

namespace {

struct Candidate {
  DirectLDSLayout Layout;
  std::vector<DirectLDSWord> Words;
  DirectLDSLayoutProof Proof;

  explicit Candidate(unsigned Width)
      : Layout(*DirectLDSLayout::create("gfx90a", 64, Width)),
        Proof{Words, Words, Layout.getFootprintBytes()} {
    for (unsigned Lane = 0; Lane != 64; ++Lane)
      for (unsigned Word = 0; Word != Width / 4; ++Word)
        Words.push_back({Lane, Word, *Layout.getByteOffset(Lane, Word)});
    Proof.ProducerDestinations = Words;
    Proof.ConsumerAddresses = Words;
  }
};

static DirectLDSCostFacts baseFacts() {
  DirectLDSCostFacts F;
  F.LoopTripCount = 2;
  F.ClassicInstructionsPerTrip = 10;
  F.DirectInstructionsPerTrip = 9;
  F.SetupInstructions = 1;
  F.DirectLoadsPerTrip = 1;
  F.ReplacedGlobalLoadInstructionsPerTrip = 1;
  F.ReplacedGlobalLoadBytesPerTrip = 16;
  F.RemovedDSWritesPerTrip = 1;
  F.RemovedWaitInstructionsPerTrip = 0;
  F.RemovedGlobalAddressInstructionsPerTrip = 0;
  F.RemovedLDSAddressInstructionsPerTrip = 0;
  F.RemovedOtherInstructionsPerTrip = 1;
  F.AddedGlobalAddressInstructionsPerTrip = 0;
  F.AddedLDSAddressInstructionsPerTrip = 0;
  F.AddedWaitInstructionsPerTrip = 1;
  F.AddedHazardRepairInstructionsPerTrip = 0;
  F.AddedOtherInstructionsPerTrip = 0;
  F.AddedDirectLoadInstructionsPerTrip = 1;
  F.AddedM0SetupInstructionsPerTrip = 0;
  F.OneTimeM0SetupInstructions = 1;
  F.OneTimeOtherSetupInstructions = 0;
  F.RemovedStagingVGPRs = 1;
  F.ClassicVGPRs = 16;
  F.DirectVGPRs = 16;
  F.ClassicOccupancyWaves = 4;
  F.DirectOccupancyWaves = 4;
  F.OccupancyLossInstructionCost = 0;
  return F;
}

static DirectLDSProfitResult evaluate(Candidate &C, DirectLDSCostFacts F) {
  if (F.DirectLoadsPerTrip == 1 && F.ReplacedGlobalLoadBytesPerTrip == 16)
    F.ReplacedGlobalLoadBytesPerTrip = C.Layout.getWidthBytes();
  return evaluateDirectLDSProfitability("gfx90a", 64, C.Layout.getWidthBytes(),
                                        C.Proof, F);
}

TEST(DirectLDSProfitabilityTest, SupportsOnlyExactGfx90aWave64Widths) {
  for (unsigned Width : {4u, 8u, 12u, 16u}) {
    Candidate C(Width);
    EXPECT_EQ(evaluate(C, baseFacts()).Reason,
              DirectLDSProfitReason::Profitable);
  }
  Candidate C(16);
  EXPECT_EQ(
      evaluateDirectLDSProfitability("gfx900", 64, 16, C.Proof, baseFacts())
          .Reason,
      DirectLDSProfitReason::UnsupportedLayout);
  EXPECT_EQ(
      evaluateDirectLDSProfitability("gfx90a", 32, 16, C.Proof, baseFacts())
          .Reason,
      DirectLDSProfitReason::UnsupportedLayout);
  EXPECT_EQ(
      evaluateDirectLDSProfitability("gfx90a", 64, 20, C.Proof, baseFacts())
          .Reason,
      DirectLDSProfitReason::UnsupportedLayout);
}

TEST(DirectLDSProfitabilityTest, RequiresCompleteLayoutProof) {
  Candidate C(16);
  C.Proof.ConsumerAddresses = ArrayRef<DirectLDSWord>(C.Words).drop_back();
  auto R = evaluate(C, baseFacts());
  EXPECT_EQ(R.Reason, DirectLDSProfitReason::IncompleteLayout);
  EXPECT_EQ(R.LayoutMatch, DirectLDSLayoutMatch::IncompleteConsumer);
}

TEST(DirectLDSProfitabilityTest, RejectsVerifiedOneStageReduction) {
  Candidate C(16);
  auto F = baseFacts();
  F.LoopTripCount = 1;
  F.ClassicInstructionsPerTrip = 87;
  F.DirectInstructionsPerTrip = 85;
  F.SetupInstructions = 2;
  F.OneTimeM0SetupInstructions = 1;
  F.OneTimeOtherSetupInstructions = 1;
  F.RemovedDSWritesPerTrip = 2;
  F.ReplacedGlobalLoadInstructionsPerTrip = 1;
  F.RemovedOtherInstructionsPerTrip = 0;
  F.AddedWaitInstructionsPerTrip = 0;
  F.ClassicVGPRs = 7;
  F.DirectVGPRs = 6;
  F.ClassicOccupancyWaves = 8;
  F.DirectOccupancyWaves = 8;
  auto R = evaluate(C, F);
  EXPECT_EQ(R.Reason, DirectLDSProfitReason::NotProfitable);
  EXPECT_EQ(R.ClassicDynamicInstructions, 87u);
  EXPECT_EQ(R.DirectDynamicInstructions, 87u);
}

TEST(DirectLDSProfitabilityTest, AcceptsCommittedTiledFixture) {
  Candidate C(16);
  auto F = baseFacts();
  F.LoopTripCount = 1;
  F.ClassicInstructionsPerTrip = 22;
  F.DirectInstructionsPerTrip = 20;
  F.SetupInstructions = 1;
  F.OneTimeM0SetupInstructions = 1;
  F.OneTimeOtherSetupInstructions = 0;
  F.DirectLoadsPerTrip = 1;
  F.ReplacedGlobalLoadInstructionsPerTrip = 1;
  F.ReplacedGlobalLoadBytesPerTrip = 16;
  F.RemovedDSWritesPerTrip = 2;
  F.RemovedGlobalAddressInstructionsPerTrip = 2;
  F.RemovedLDSAddressInstructionsPerTrip = 0;
  F.RemovedWaitInstructionsPerTrip = 0;
  F.RemovedOtherInstructionsPerTrip = 0;
  F.AddedDirectLoadInstructionsPerTrip = 1;
  F.AddedGlobalAddressInstructionsPerTrip = 1;
  F.AddedLDSAddressInstructionsPerTrip = 0;
  F.AddedWaitInstructionsPerTrip = 0;
  F.AddedHazardRepairInstructionsPerTrip = 1;
  F.AddedM0SetupInstructionsPerTrip = 0;
  F.AddedOtherInstructionsPerTrip = 0;
  F.RemovedStagingVGPRs = 4;
  F.ClassicVGPRs = 10;
  F.DirectVGPRs = 8;
  F.ClassicOccupancyWaves = 8;
  F.DirectOccupancyWaves = 8;
  auto OneTrip = evaluate(C, F);
  EXPECT_TRUE(OneTrip.IsProfitable);
  EXPECT_EQ(OneTrip.ClassicDynamicInstructions, 22u);
  EXPECT_EQ(OneTrip.DirectDynamicInstructions, 21u);
  EXPECT_EQ(OneTrip.InstructionSaving, 1u);

  F.LoopTripCount = 32;
  auto ManyTrips = evaluate(C, F);
  EXPECT_TRUE(ManyTrips.IsProfitable);
  EXPECT_EQ(ManyTrips.InstructionSaving, 63u);
}

TEST(DirectLDSProfitabilityTest, RejectsVerifiedStagedToDirectG12Tie) {
  Candidate C(16);
  auto F = baseFacts();
  F.LoopTripCount = 1;
  F.ClassicInstructionsPerTrip = 101;
  F.DirectInstructionsPerTrip = 101;
  F.SetupInstructions = 0;
  F.OneTimeM0SetupInstructions = 0;
  F.OneTimeOtherSetupInstructions = 0;
  F.DirectLoadsPerTrip = 2;
  F.ReplacedGlobalLoadInstructionsPerTrip = 2;
  F.ReplacedGlobalLoadBytesPerTrip = 32;
  F.RemovedDSWritesPerTrip = 4;
  F.RemovedWaitInstructionsPerTrip = 1;
  F.RemovedOtherInstructionsPerTrip = 6;
  F.AddedDirectLoadInstructionsPerTrip = 2;
  F.AddedWaitInstructionsPerTrip = 0;
  F.AddedHazardRepairInstructionsPerTrip = 1;
  F.AddedM0SetupInstructionsPerTrip = 2;
  F.AddedOtherInstructionsPerTrip = 8;
  F.RemovedStagingVGPRs = 6;
  F.ClassicVGPRs = 66;
  F.DirectVGPRs = 60;
  F.ClassicOccupancyWaves = 2;
  F.DirectOccupancyWaves = 2;
  auto R = evaluate(C, F);
  EXPECT_EQ(R.Reason, DirectLDSProfitReason::NotProfitable);
  EXPECT_EQ(R.ClassicDynamicInstructions, 101u);
  EXPECT_EQ(R.DirectDynamicInstructions, 101u);
}

TEST(DirectLDSProfitabilityTest, RejectsAlreadyDirectG10AndG12Misuse) {
  Candidate C(16);
  for (auto Pair : {std::pair<uint64_t, uint64_t>{69, 63},
                    std::pair<uint64_t, uint64_t>{537, 521}}) {
    auto F = baseFacts();
    F.ClassicInstructionsPerTrip = Pair.first;
    F.DirectInstructionsPerTrip = Pair.second;
    F.RemovedDSWritesPerTrip = 0;
    EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NoRemovedDSWrites);
  }
}

TEST(DirectLDSProfitabilityTest, ChecksThresholdAndTripAmortization) {
  Candidate C(8);
  auto F = baseFacts();
  F.ClassicInstructionsPerTrip = 10;
  F.DirectInstructionsPerTrip = 9;
  F.SetupInstructions = 2;
  F.OneTimeM0SetupInstructions = 1;
  F.OneTimeOtherSetupInstructions = 1;
  F.LoopTripCount = 1;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NotProfitable);
  F.LoopTripCount = 2;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NotProfitable);
  F.LoopTripCount = 3;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::Profitable);
  F.LoopTripCount = 0;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::ZeroLoopTrips);
  F.LoopTripCount = 1000;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::Profitable);
}

TEST(DirectLDSProfitabilityTest, RequiresStructuralSavings) {
  Candidate C(4);
  auto F = baseFacts();
  F.DirectLoadsPerTrip = 0;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NoDirectLoads);
  F = baseFacts();
  F.RemovedDSWritesPerTrip = 0;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NoRemovedDSWrites);
  F = baseFacts();
  F.RemovedStagingVGPRs = 0;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::NoRemovedStagingVGPRs);
}

TEST(DirectLDSProfitabilityTest, AccountsForAllAddedInstructionClasses) {
  Candidate C(12);
  auto F = baseFacts();
  F.ClassicInstructionsPerTrip = 12;
  F.DirectInstructionsPerTrip = 12;
  F.SetupInstructions = 1;
  F.RemovedGlobalAddressInstructionsPerTrip = 2;
  F.AddedGlobalAddressInstructionsPerTrip = 1;
  F.AddedLDSAddressInstructionsPerTrip = 1;
  F.AddedWaitInstructionsPerTrip = 1;
  F.AddedHazardRepairInstructionsPerTrip = 1;
  F.AddedDirectLoadInstructionsPerTrip = 1;
  F.AddedM0SetupInstructionsPerTrip = 0;
  F.OneTimeM0SetupInstructions = 1;
  F.OneTimeOtherSetupInstructions = 0;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NotProfitable);
}

TEST(DirectLDSProfitabilityTest, ValidatesRegisterAndOccupancyFacts) {
  Candidate C(16);
  auto F = baseFacts();
  F.ClassicVGPRs = 16;
  F.DirectVGPRs = 15;
  F.DirectOccupancyWaves = 5;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::Profitable);

  F = baseFacts();
  F.DirectVGPRs = 17;
  F.DirectOccupancyWaves = 3;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::OccupancyLossUnpriced);
  F.OccupancyLossInstructionCost = 1;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::OccupancyLossNotPaid);
  F.LoopTripCount = 3;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::Profitable);

  F = baseFacts();
  F.ClassicVGPRs = 18;
  F.DirectVGPRs = 16;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::RegisterFactsInconsistent);
  F = baseFacts();
  F.DirectOccupancyWaves = 3;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::OccupancyLossUnpriced);
  F = baseFacts();
  F.OccupancyLossInstructionCost = 1;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::OccupancyFactsInconsistent);
}

TEST(DirectLDSProfitabilityTest, RejectsEveryUnknownFact) {
  Candidate C(16);
  using Member = std::optional<uint64_t> DirectLDSCostFacts::*;
  const Member Members[] = {
      &DirectLDSCostFacts::LoopTripCount,
      &DirectLDSCostFacts::ClassicInstructionsPerTrip,
      &DirectLDSCostFacts::DirectInstructionsPerTrip,
      &DirectLDSCostFacts::SetupInstructions,
      &DirectLDSCostFacts::OneTimeM0SetupInstructions,
      &DirectLDSCostFacts::OneTimeOtherSetupInstructions,
      &DirectLDSCostFacts::DirectLoadsPerTrip,
      &DirectLDSCostFacts::ReplacedGlobalLoadInstructionsPerTrip,
      &DirectLDSCostFacts::ReplacedGlobalLoadBytesPerTrip,
      &DirectLDSCostFacts::RemovedDSWritesPerTrip,
      &DirectLDSCostFacts::RemovedGlobalAddressInstructionsPerTrip,
      &DirectLDSCostFacts::RemovedLDSAddressInstructionsPerTrip,
      &DirectLDSCostFacts::RemovedWaitInstructionsPerTrip,
      &DirectLDSCostFacts::RemovedOtherInstructionsPerTrip,
      &DirectLDSCostFacts::AddedDirectLoadInstructionsPerTrip,
      &DirectLDSCostFacts::AddedGlobalAddressInstructionsPerTrip,
      &DirectLDSCostFacts::AddedLDSAddressInstructionsPerTrip,
      &DirectLDSCostFacts::AddedWaitInstructionsPerTrip,
      &DirectLDSCostFacts::AddedHazardRepairInstructionsPerTrip,
      &DirectLDSCostFacts::AddedOtherInstructionsPerTrip,
      &DirectLDSCostFacts::AddedM0SetupInstructionsPerTrip,
      &DirectLDSCostFacts::RemovedStagingVGPRs,
      &DirectLDSCostFacts::ClassicVGPRs,
      &DirectLDSCostFacts::DirectVGPRs,
      &DirectLDSCostFacts::ClassicOccupancyWaves,
      &DirectLDSCostFacts::DirectOccupancyWaves,
      &DirectLDSCostFacts::OccupancyLossInstructionCost,
  };
  for (Member M : Members) {
    auto F = baseFacts();
    (F.*M).reset();
    EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::UnknownFact);
  }
}

TEST(DirectLDSProfitabilityTest, HasStableDeterministicReasonCodes) {
  EXPECT_EQ(getDirectLDSProfitReasonName(DirectLDSProfitReason::Profitable),
            "profitable");
  EXPECT_EQ(getDirectLDSProfitReasonName(DirectLDSProfitReason::UnknownFact),
            "unknown-fact");
  EXPECT_EQ(getDirectLDSProfitReasonName(DirectLDSProfitReason::NotProfitable),
            "not-profitable");
  EXPECT_EQ(
      getDirectLDSProfitReasonName(DirectLDSProfitReason::OccupancyLossNotPaid),
      "occupancy-loss-not-paid");

  Candidate C(16);
  auto F = baseFacts();
  F.LoopTripCount.reset();
  F.RemovedDSWritesPerTrip = 0;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::UnknownFact);
  C.Proof.HasUnknownAlias = true;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::IncompleteLayout);
  EXPECT_EQ(evaluateDirectLDSProfitability("gfx900", 64, 16, C.Proof, F).Reason,
            DirectLDSProfitReason::UnsupportedLayout);
}

TEST(DirectLDSProfitabilityTest, RejectsUnknownInconsistentAndOverflowFacts) {
  Candidate C(16);
  auto F = baseFacts();
  F.AddedWaitInstructionsPerTrip.reset();
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::UnknownFact);
  F = baseFacts();
  F.ReplacedGlobalLoadInstructionsPerTrip = 2;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::InvalidInput);
  F = baseFacts();
  F.AddedM0SetupInstructionsPerTrip = 2;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::InvalidInput);
  F = baseFacts();
  F.LoopTripCount = std::numeric_limits<uint64_t>::max();
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::Overflow);
}

TEST(DirectLDSProfitabilityTest, IsMonotonic) {
  Candidate C(16);
  auto F = baseFacts();
  auto Accepted = evaluate(C, F);
  ASSERT_TRUE(Accepted.IsProfitable);
  F.ClassicInstructionsPerTrip = *F.ClassicInstructionsPerTrip + 1;
  F.RemovedOtherInstructionsPerTrip = *F.RemovedOtherInstructionsPerTrip + 1;
  EXPECT_TRUE(evaluate(C, F).IsProfitable);
  F.RemovedStagingVGPRs = *F.RemovedStagingVGPRs + 1;
  EXPECT_TRUE(evaluate(C, F).IsProfitable);

  F = baseFacts();
  F.DirectInstructionsPerTrip = 11;
  F.AddedGlobalAddressInstructionsPerTrip = 2;
  ASSERT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NotProfitable);
  F.DirectInstructionsPerTrip = 12;
  F.SetupInstructions = 2;
  F.OneTimeM0SetupInstructions = 1;
  F.OneTimeOtherSetupInstructions = 1;
  F.AddedWaitInstructionsPerTrip = 2;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::NotProfitable);
}

TEST(DirectLDSProfitabilityTest, RequiresEnforcedPreRAResourceProof) {
  Candidate C(16);
  auto F = baseFacts();
  F.ResourceProofMode = DirectLDSResourceProofMode::GuaranteedPreRAOccupancy;
  F.ClassicVGPRs = 4;
  F.DirectVGPRs = 1;
  F.ClassicOccupancyWaves = 8;
  F.DirectOccupancyWaves = 8;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::MissingResourceProof);

  F.RemovedExclusivePayloadDwords = 4;
  F.AddedDivergentOffsetDwords = 1;
  F.NetDivergentDwordDelta = -2;
  F.TargetMaxOccupancyWaves = 8;
  F.EffectiveOccupancyWaves = 8;
  F.NonRegisterOccupancyWaves = 8;
  F.RegisterBudgetOccupancyWaves = 8;
  F.MaxVGPRsAtTargetOccupancy = 32;
  F.MaxSGPRsAtTargetOccupancy = 102;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::UnenforcedOccupancyProof);

  F.RegisterBudgetOccupancyWaves.reset();
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::MissingResourceProof);
  F.RegisterBudgetOccupancyWaves = 8;

  F.NetDivergentDwordDelta = -3;
  EXPECT_EQ(evaluate(C, F).Reason, DirectLDSProfitReason::Profitable);
  F.EffectiveOccupancyWaves = 7;
  EXPECT_EQ(evaluate(C, F).Reason,
            DirectLDSProfitReason::UnenforcedOccupancyProof);
}

static DirectLDSRequestedOccupancyFacts requestedFacts() {
  DirectLDSRequestedOccupancyFacts F;
  F.ArchitecturalMaxWaves = 8;
  F.RequestedWaves = 2;
  F.EffectiveWaves = 2;
  F.NonRegisterMaxWaves = 2;
  F.RegisterBudgetMaxWaves = 2;
  F.SGPRBudget = 102;
  F.VectorBudget = 256;
  F.VGPRBudget = 256;
  F.AGPRBudget = 0;
  return F;
}

TEST(DirectLDSProfitabilityTest, ExplicitRequestedTargetIsNotArchitecturalMax) {
  auto F = requestedFacts();
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Enforced);
  EXPECT_EQ(*F.ArchitecturalMaxWaves, 8u);
  EXPECT_EQ(*F.RequestedWaves, 2u);
  F.EffectiveWaves = 1;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Unenforced);
  F = requestedFacts();
  F.RequestedWaves = 9;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Unenforced);
  F = requestedFacts();
  F.SGPRBudget = 0;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Unenforced);
  F = requestedFacts();
  F.VGPRBudget = 257;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Unenforced);
  F = requestedFacts();
  F.NonRegisterMaxWaves = 1;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Unenforced);
  F = requestedFacts();
  F.RegisterBudgetMaxWaves = 1;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Unenforced);
  F = requestedFacts();
  F.VGPRBudget = UINT64_MAX;
  F.AGPRBudget = 1;
  EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
            DirectLDSResourceReason::Overflow);
}

TEST(DirectLDSProfitabilityTest, RequestedTargetRequiresEveryCanonicalFact) {
  using Member = std::optional<uint64_t> DirectLDSRequestedOccupancyFacts::*;
  Member Members[] = {&DirectLDSRequestedOccupancyFacts::ArchitecturalMaxWaves,
                      &DirectLDSRequestedOccupancyFacts::RequestedWaves,
                      &DirectLDSRequestedOccupancyFacts::EffectiveWaves,
                      &DirectLDSRequestedOccupancyFacts::NonRegisterMaxWaves,
                      &DirectLDSRequestedOccupancyFacts::RegisterBudgetMaxWaves,
                      &DirectLDSRequestedOccupancyFacts::SGPRBudget,
                      &DirectLDSRequestedOccupancyFacts::VGPRBudget,
                      &DirectLDSRequestedOccupancyFacts::AGPRBudget,
                      &DirectLDSRequestedOccupancyFacts::VectorBudget};
  for (Member M : Members) {
    auto F = requestedFacts();
    (F.*M).reset();
    EXPECT_EQ(evaluateDirectLDSRequestedOccupancy(F),
              DirectLDSResourceReason::MissingFact);
  }
}

static DirectLDSRegionCostFacts regionFacts() {
  DirectLDSRegionCostFacts F;
  for (auto &T : F.Instructions)
    T = 0;
  F.Instructions[unsigned(DirectLDSRegionCostTerm::RemovedGlobalLoads)] = 24;
  F.Instructions[unsigned(DirectLDSRegionCostTerm::RemovedDSWrites)] = 48;
  F.Instructions[unsigned(DirectLDSRegionCostTerm::AddedDirectLoads)] = 24;
  F.Instructions[unsigned(DirectLDSRegionCostTerm::AddedM0)] = 24;
  return F;
}

TEST(DirectLDSProfitabilityTest, RegionCostReconcilesBoundsAndOneTimeSetup) {
  // Generic supplied facts, NOT a lowering certificate for the extraction.
  auto F = regionFacts();
  F.Instructions[unsigned(DirectLDSRegionCostTerm::OneTimeSetup)] = 3;
  auto R = evaluateDirectLDSRegionCost(F);
  ASSERT_TRUE(R.IsBeneficial);
  EXPECT_EQ(R.RemovedLowerBound, 72u);
  EXPECT_EQ(R.AddedUpperBound, 51u);
  EXPECT_EQ(R.SavingLowerBound, 21u);
  F.Instructions[unsigned(DirectLDSRegionCostTerm::OneTimeSetup)] = 24;
  EXPECT_EQ(evaluateDirectLDSRegionCost(F).Reason,
            DirectLDSProfitReason::NotProfitable);
  F.Instructions[unsigned(DirectLDSRegionCostTerm::OneTimeSetup)] = 25;
  EXPECT_FALSE(evaluateDirectLDSRegionCost(F).IsBeneficial);
}

TEST(DirectLDSProfitabilityTest, RegionUnknownTermsNeverBecomeZero) {
  for (unsigned I = 0; I != DirectLDSRegionCostTermCount; ++I) {
    auto F = regionFacts();
    F.Instructions[I].reset();
    auto R = evaluateDirectLDSRegionCost(F);
    EXPECT_FALSE(R.IsBeneficial);
    EXPECT_EQ(R.Reason, DirectLDSProfitReason::UnknownFact);
    EXPECT_FALSE(
        getDirectLDSRegionCostTermName(DirectLDSRegionCostTerm(I)).empty());
  }
}

TEST(DirectLDSProfitabilityTest, RegionArithmeticOverflowRejects) {
  auto F = regionFacts();
  F.Instructions[unsigned(DirectLDSRegionCostTerm::RemovedDSWrites)] =
      UINT64_MAX;
  EXPECT_EQ(evaluateDirectLDSRegionCost(F).Reason,
            DirectLDSProfitReason::Overflow);
  F = regionFacts();
  F.Instructions[unsigned(DirectLDSRegionCostTerm::OneTimeSetup)] = UINT64_MAX;
  EXPECT_EQ(evaluateDirectLDSRegionCost(F).Reason,
            DirectLDSProfitReason::Overflow);
}

TEST(DirectLDSProfitabilityTest, ExperimentalOverrideAllowsOnlyUnknownCost) {
  for (bool Feature : {false, true})
    for (bool Override : {false, true}) {
      EXPECT_EQ(allowsDirectLDSUnknownCostExperiment(
                    Feature, Override, DirectLDSProfitReason::UnknownFact),
                Feature && Override);
      for (auto Reason : {DirectLDSProfitReason::Profitable,
                          DirectLDSProfitReason::NotProfitable,
                          DirectLDSProfitReason::OccupancyLossNotPaid,
                          DirectLDSProfitReason::Overflow,
                          DirectLDSProfitReason::InvalidInput,
                          DirectLDSProfitReason::MissingResourceProof})
        EXPECT_FALSE(
            allowsDirectLDSUnknownCostExperiment(Feature, Override, Reason));
    }
}

TEST(DirectLDSProfitabilityTest, EvaluatedNonpositiveCostCannotUseOverride) {
  for (uint64_t Setup : {24u, 25u}) {
    auto F = regionFacts();
    F.Instructions[unsigned(DirectLDSRegionCostTerm::OneTimeSetup)] = Setup;
    auto Cost = evaluateDirectLDSRegionCost(F);
    ASSERT_EQ(Cost.Reason, DirectLDSProfitReason::NotProfitable);
    EXPECT_FALSE(allowsDirectLDSUnknownCostExperiment(true, true, Cost.Reason));
  }
}

} // namespace
