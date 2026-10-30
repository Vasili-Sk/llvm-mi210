# gfx90a direct-to-LDS profitability

This API plans a future transform. It does not change emitted code. A caller can use `evaluateDirectLDSProfitability` only after it has a complete `DirectLDSLayoutProof`.

## Input contract

The model supports gfx90a wave64. It supports direct widths of 4, 8, 12, and 16 bytes. It calls `DirectLDSLayout::create` and `matchDirectLDSLayout`. It does not copy layout formulas.

All costs use executed instruction units for one consistent region. The caller supplies these facts:

- classic and direct instructions per trip;
- trip count and one-time setup instructions;
- one-time `m0` and other setup instructions;
- direct-load count;
- removed global-load instruction count and byte count;
- removed DS writes;
- removed global and LDS address work;
- removed waits and other instructions;
- added direct loads, address work, waits, hazard repairs, `m0` setup, and other instructions;
- removed staging VGPRs;
- classic and direct VGPR use;
- classic and direct occupancy;
- a separate instruction cost for an occupancy loss.

The direct byte count is `direct loads * direct width`. It must equal the removed global-load byte count. One x4 direct load can replace four dword loads. The removed and added details must reconcile with the per-trip totals. The one-time setup details must reconcile with the setup total. An absent fact returns `unknown-fact`. Unsigned types exclude negative counts. Checked arithmetic rejects overflow.

The candidate must remove at least one DS write and one staging VGPR. A comparison between two already-direct forms fails this rule.

## Decision rule

```text
classic dynamic = classic instructions per trip * loop trips
direct dynamic  = direct instructions per trip * loop trips + setup instructions
saving          = classic dynamic - direct dynamic
```

The model accepts only when `saving > 0`. Equality rejects. This rule makes setup amortization explicit.

If occupancy decreases, the caller must provide a nonzero occupancy-loss cost. The saving must be greater than this cost. Equality rejects.

## Counting helper

Use `llvm/utils/amdgpu-direct-lds-count.py` on `llvm-objdump -d` output. By default, it starts at the exact function symbol. It stops at the inclusive `s_endpgm`. It excludes alignment and linker padding. Optional offsets select an executed loop region inside that checked function range. The helper reports code bytes, opcode counts, direct loads, ordinary global loads, DS writes, waits, `m0` setup, address work, and `s_nop` instructions.

The repair evidence is under `/home/vasilisk/scratch/direct-lds-profit-repair-evidence/`. These files are reproducible scratch evidence. They are not compiler inputs.

## Calibration 1: one-stage reduction

The functions are `block_reduce_classic` and `block_reduce_direct`. The region is each full symbol through its inclusive `s_endpgm`.

| fact | classic | direct |
|---|---:|---:|
| instructions | 87 | 87 |
| code bytes | 436 | 428 |
| ordinary global loads | 1 | 0 |
| direct x4 loads | 0 | 1 |
| DS writes | 9 | 7 |
| waits | 11 | 11 |
| `m0` setup | 0 | 1 |
| VGPRs | 7 | 6 |
| occupancy waves | 8 | 8 |

The direct path removes one ordinary x4 load and two `ds_write2_b32` instructions. It adds one direct x4 load. Its two one-time setup instructions are one `v_readfirstlane_b32` and one `s_mov_b32 m0`. Therefore:

```text
classic recurring = 87
direct recurring  = 85
one-time setup    = 2
classic dynamic   = 87
direct dynamic    = 85 + 2 = 87
saving            = 0
```

The model returns `not-profitable`. The one saved VGPR and eight saved code bytes do not override the lack of an executed-instruction saving.

Evidence:

- `reduction-classic.json`
- `reduction-direct.json`

## Calibration 2: committed tiled fixture

The accepted calibration is in spec-test commit `fc28b24e0bdfd0433618370c4116d5d418688106`.

Source files:

- `asm/micro/direct_lds_profitability/kernels.cu`;
- `asm/micro/direct_lds_profitability/runner.cpp`;
- `asm/micro/direct_lds_profitability/run.sh`;
- `asm/notes/direct-lds-profitability-fixture.md`.

Reproduce it with the final patched compiler:

```bash
cd ~/llama_build/spec-test
DIRECT_LDS_PROFIT_ID=direct-lds-profitability-fixture-final \
  asm/micro/direct_lds_profitability/run.sh --run
```

The script puts generated files under `~/scratch/direct-lds-profitability-fixture-final/work/`. It uses `~/mi210_lock` for the runtime gate.

The compared functions are `tiled_staged_x4` and `tiled_direct_x4`. They perform the same tiled load, LDS placement, four-word LDS consume, and deterministic ALU reduction. The staged function uses an ordinary compiler-visible x4 load and normal LDS stores. The direct function uses `__builtin_amdgcn_global_load_lds_base`. Neither function uses inline assembly or raw instruction words.

The equal-work hot regions are:

- staged: `tiled_staged_x4+0x78` through inclusive `+0xf8`;
- direct: `tiled_direct_x4+0x68` through inclusive `+0xd8`.

Each region processes one 16-byte payload per lane.

| Fact per trip | Staged | Direct |
|---|---:|---:|
| Instructions | 22 | 20 |
| Code bytes | 132 | 116 |
| Ordinary global x4 loads | 1 | 0 |
| Direct x4 loads | 0 | 1 |
| DS-write instructions | 2 | 0 |
| DS-read instructions | 2 | 2 |
| Waits | 3 | 3 |
| Barriers | 2 | 2 |
| Recurring `m0` setup | 0 | 0 |
| Hazard `s_nop` | 0 | 1 |
| Transform-specific global address instructions | 2 | 1 |

The direct `s_mov_b32 m0` is in the preheader at `tiled_direct_x4+0x64`. It executes once per invocation.

Complete symbol facts are:

| Complete fact | Staged | Direct |
|---|---:|---:|
| Instructions | 52 | 46 |
| Code bytes | 280 | 252 |
| VGPRs | 10 | 8 |
| SGPRs | 9 | 9 |
| Fixed LDS | 1024 bytes | 1024 bytes |
| Blocks per CU | 32 | 32 |
| Waves per EU | 8 | 8 |

The staged load places four payload words in four staging VGPRs. The direct load has no payload destination VGPR. Other live values make the complete net VGPR change 10 to 8.

The exact same-region equation is:

```text
removed = 1 ordinary global load
        + 2 DS-write instructions
        + 2 global address instructions
        = 5
added   = 1 direct load
        + 1 global address instruction
        + 1 hazard repair
        = 3
recurring saving = 5 - 3 = 2
one-time setup   = 1 m0 instruction
```

For `T` trips:

```text
classic dynamic = 22*T
direct dynamic  = 20*T + 1
saving          = 2*T - 1
```

One trip saves one instruction. Thirty-two trips save 63 instructions. Both cases return `profitable`.

The runtime gate covers 72 cases. It uses trip counts 1, 2, 7, and 32. It uses block counts 1 and 3. It uses three seeds and three repeats. Both kernels match the host oracle and each other:

```text
TOTAL values=9216 staged_wrong=0 direct_wrong=0 pair_wrong=0
```

This fixture is tiled. It is not a performance model for a full GEMM.

## Calibration 3: g12 limit

The functions are `gemm_staged_2w` and `gemm_direct_builtin_base_2w`. They perform the same two-wave GEMM and passed the same correctness oracle. The compared region is one K=64 hot cycle on each side:

- staged: `gemm_staged_2w+0x258` through inclusive `+0x4ec`;
- direct: `gemm_direct_builtin_base_2w+0x268` through inclusive `+0x4dc`.

| fact per K=64 cycle | staged | direct |
|---|---:|---:|
| instructions | 101 | 101 |
| ordinary global loads | 4 | 2 |
| direct x4 loads | 0 | 2 |
| DS writes | 8 | 4 |
| waits | 10 | 9 |
| `m0` setup | 0 | 2 |
| `s_nop` | 1 | 2 |
| VGPRs | 66 | 60 |
| occupancy waves | 2 | 2 |

The exact opcode subtraction has 13 removed and 13 added instructions:

```text
removed = 2 global loads + 4 DS writes + 1 wait + 6 exact other opcodes = 13
added   = 2 direct loads + 2 m0 setup + 1 hazard s_nop + 8 exact other opcodes = 13
saving  = 0
```

The model returns `not-profitable`. This is a valid staged-to-direct comparison. It is not an accepted static candidate. The six saved VGPRs do not override the instruction tie. The complete functions are 509 staged instructions and 521 direct instructions. Those complete totals are not mixed with hot-cycle facts.

The prior 537-to-521 local-pointer-versus-explicit comparison is not a staged-to-direct calibration. Both forms contain direct loads and remove zero DS writes. The model returns `no-removed-ds-writes` for that misuse. The same rule rejects the prior 69-to-63 raw-direct-versus-explicit g10 comparison.

Evidence:

- `g12-staged-k64.json`
- `g12-direct-k64.json`
- `g12-staged-complete.json`
- `g12-direct-complete.json`

## Limits

Only the committed small tiled fixture is a profitable staged-to-direct calibration. It is not a full GEMM. The verified g12 staged/direct hot cycle ties in executed instruction count and rejects. The model does not use timing to override this result.

The model does not prove tile meaning. It does not predict cache effects, bandwidth, or timing. It does not perform fusion, selection, lowering, scheduling, wait insertion, or hazard repair.

## Pre-RA resource proof mode

Automatic IR fusion must not predict final allocated register counts.
It uses `GuaranteedPreRAOccupancy` mode.
The pass obtains the GCN subtarget from the target machine.
It uses the canonical AMDGPU integer-pair parser and occupancy helpers.
It requires an effective occupancy equal to the architectural maximum.
It also requires the exact 64-thread workgroup and sufficient static LDS, workgroup, and barrier resources.
The target occupancy contract limits the physical VGPR and SGPR allocation sets.
The pre-RA pressure proof counts four removed exclusive payload dwords and one added divergent offset dword.
The net divergent dword change is minus three.
The exact post-RA mode remains for measured machine facts and offline calibration.
Missing, malformed, clamped, unequal, unsupported, or impossible resource data rejects the candidate.

Malformed `amdgpu-waves-per-eu` text is outside valid code generation input.
The automatic transform uses a rejection-only syntax screen before it asks the target machine for a subtarget.
This screen can only return no change.
It cannot establish a resource fact.
A well-formed value must still pass the canonical AMDGPU parser and every GCNSubtarget occupancy check.

## Requested allocation targets for complete finite regions

The V02b checkpoint separates resource admission from profitability.
`evaluateDirectLDSRequestedOccupancy` uses an explicit requested target.
`ArchitecturalMaxWaves` retains the hardware maximum. It is not the request.
For the extraction, these values are 8 and 2 waves per EU, respectively.
The existing `GuaranteedPreRAOccupancy` mode keeps its architectural-maximum
rule. The existing exact-post-RA mode also remains unchanged.

The caller uses the function's actual GCN subtarget. It checks canonical effective
occupancy against the exact equal minimum/maximum request. It checks static LDS,
workgroup and barrier limits, and canonical SGPR/unified-vector allocation budgets.
It rejects malformed, unsupported, ignored, or clamped contracts.
VGPR/AGPR partition limits come from `getMaxNumVectorRegs`.
Their sum must fit the unified vector budget. They are not final allocation counts.
The combined vector budget, not each bank in isolation, enters the occupancy check.

This is an enforced pre-RA allocation target. It does not prove spill freedom,
final SGPR/VGPR/AGPR counts, or actual residency for every launch size.
The extraction permits workgroup sizes 1 through 256. The canonical occupancy
range can be 1 through 2 even when the accepted register-allocation target is 2.
Final actual-resource acceptance remains a machine-code gate.

## Conservative whole-region cost checkpoint

`evaluateDirectLDSRegionCost` uses executed instruction bounds per wave for the
complete finite region. All four stages execute once. Prologue and one-time setup
belong to this same region. There is no hidden loop-trip multiplier.

```text
R = sum(removed instruction lower-bound credits)
A = sum(added instruction upper-bound charges) + one-time setup upper bound
saving lower bound = R - A
```

Common unchanged work cancels. A positive decision requires every bound and
`R > A`. Equality and negative benefit reject. Missing bounds return `unknown-fact`.
Checked addition rejects overflow. A zero removed-work credit means that the
comparison takes no credit. It does not claim that no such machine work exists.
An unknown added charge is never zero.

The actual V02a plan supplies these bounds:

| Term | Bound | Derivation |
|---|---:|---|
| Removed global loads | at least 24 | 384 bytes per lane; gfx90a transfers at most 16 bytes per lane per load |
| Removed DS writes | at least 24 | Same total payload and maximum 16-byte DS write capacity |
| Removed address, waits, other work | credit 0 | No elimination credit is taken without a machine proof |
| Added direct x4 loads | at most 24 | One selected 16-byte direct operation for each complete producer |
| Added `m0` copies | at most 24 | `SILowerDirectLDS` emits at most one `s_mov_b32` per direct pseudo |
| Added scalar-base address work | unknown | No certified lowering upper bound |
| Added residual address work | unknown | No certified lowering upper bound |
| Added LDS-base address work | unknown | Includes the wave-uniform LDS-base computation |
| Added waits | unknown | Completion obligations are proved, but final wait count is not |
| Added hazard repairs | unknown | The future machine schedule and repair count are not certified |
| Added other backend work | unknown | No certified upper bound |
| One-time setup | unknown | The complete setup bound is not certified |

The known partial equation is `48 - (48 + unknown charges)`.
The complete saving bound is unknown, not zero and not positive.
The `m0` bound does not include base materialization or hazard padding.
The observed classic 48 DS writes do not replace the conservative 24-write credit.
The model does not count 96 scalar IR stores as 96 machine instructions.

The original exclusive payload intervals have a peak of 48 IR dwords.
The caller derives that peak from each load-to-store interval. It does not sum
all 24 payload widths into a 96-register saving. The peak is not a post-RA saving.
No added-address register pressure or timing benefit is inferred from it.
The loss of VGPR-prefetch overlap remains an unpriced performance risk.

For the real extraction, resource admission is accepted and cost is unknown.
Automatic eligibility stays false. Both `transform_ready` and `ir_changed` stay false.
This is a conservative policy checkpoint, not the original positive-profitability gate.
Generic positive unit cases test the arithmetic evaluator only. They do not certify
machine facts for this extraction. No experimental emission or cost override is added.

## Explicit unknown-cost extraction experiment

The hidden option `-amdgpu-direct-lds-cfg-v2-allow-unknown-cost` has no effect alone.
It requires `-amdgpu-direct-lds-cfg-v2-atomic`.
It permits only an `unknown-fact` cost result. A known tie, negative benefit,
overflow, invalid cost, or missing resource proof does not become unknown.
This is not ordinary automatic eligibility or a positive profitability certificate.

The experimental early pass consumes the complete immutable publication plan at
its proved point before argument lowering. It requires resource admission and
exact affine stage dependence after cancellation of a common uniform source base.
A and B keep separate original argument provenance. Unknown, divergent, nonlinear,
wrapping narrow, negative, and inconsistent stage coefficients reject.

The pass validates all 24 plans and every address expansion before it creates
instructions or declarations. It creates all explicit-base direct calls at the
stage publication points. Only then does it remove old payload loads, extracts,
and LDS stores. New arithmetic has no invented no-wrap or inbounds flags.
The target layout supplies each wave/group LDS base. An internal readfirstlane
operation expresses the proved within-wave equality without uniformity metadata.

Immutable proof reports still say `ir_changed=false`. A separate TRANSFORM report
states experimental selection and actual IR change. Both pass managers invalidate
changed value analyses while preserving the unchanged CFG.

The source MMO for a dynamic global offset has an unknown location in global
address space. It must not falsely describe a fixed-width access at the scalar
base. The separate LDS-store MMO covers the complete wave destination.
Late m0 setup, VMEM completion, DS completion, and useful first-read protection
remain required. Candidate machine facts do not fill generic cost bounds.
The maintained experiment refuses GPU launch on unsupported read geometry,
missing waits, missing m0 hazard gaps, spills, private memory, or invalid resources.

The shared legality builder also checks each complete publication window, from
its first old producer store up to its publish release fence. This is separate
from the global-read motion interval. All direct LDS writes move to that first
store point. An observer later in the final publication window must therefore
not be missed merely because no delayed global read crosses it.
Only exact proved producer stores, already validated simple AS1 producer reads,
and genuinely side-effect-free non-ordering computation are permitted.
Extra fences, unknown calls, convergent/synchronizing intrinsics, and other
unclassified memory effects reject before any IR or module mutation.

## Finite CK b128/MFMA pair bridge

The explicit two-option experiment can also accept one fixed real-CK-derived
M256/N128/K256 region. Four K64 publications each have six x4 producers.
The classic destination uses the CK layer-2 XOR descriptor, not the V03 layout.
Each stage has twelve b128 vectors and sixty-four 32x32x8 signed INT8 MFMA calls.
The complete coupled K-fragment pair is the unit of consumer reconstruction.
One original vector cannot map to one contiguous native direct-layout read.

For row R and producer K16 block H, the classic byte offset is
`128*(R/2) + 16*((2*H + R%2) XOR ((R/2)%8))`.
A producer has `R=4*(tid/4)+q`; B has `R=2*(tid/4)+q` and base 16384.
The original producer payload is one contiguous 16-byte vector.
The planner enumerates all producers and all reader words for all 256 threads.
The 6144 physical words have no hole or duplicate writer. Each has two logical
consumer uses. Every source retains the shared address, AA motion, provenance,
publication-window, fence, lifetime, target, and resource contracts.

Two K-fragment vectors use source producer K0 values {0,1} or {2,3}.
Four distinct aligned b128 planes reconstruct both vectors together.
AMDGPUDirectLDSLayout proves the exact source lane and payload word for each use.
Every plane supplies two useful words. Two additional words per lane are unused
transport payload. No wholly dead read, same-thread reread, cross-lane exchange,
extra tile, or independent hardware repair is part of this behavior.
Incomplete pairs, ambiguous identities, wrong word coverage, and unproved
footprints reject before mutation. The pass creates every call and remap before
it removes any old memory event.

Physical reads rise from 12 to 24 b128 operations per lane and stage.
Physical LDS read bytes rise from 49152 to 98304 per workgroup and stage.
There are 48 additional b128 operations per complete finite region.
Address arithmetic, dynamic local vector selection, waits, register pressure,
and first-read hazards also need actual machine checks.
These costs are not zero. Generic profitability remains unknown.
Normal automatic selection remains fail-closed.

The accepted numeric interface exposes raw int32 accumulators and all logical
MFMA input words. Host scale-1 rounding checks reproduce int32-to-fp32 followed
by finite BF16 RNE. This does not certify a device BF16 epilogue or real CK load.

## Repeated CK Full-tail experiment

The named `ck-interwave-v2-full-step2` region has one single-block hotloop.
The compiler proves a start-zero, step-two uniform stage counter.
An IR guard restricts body executions T to 1..64.
There are T body executions, T-1 taken backedges, and 2*T+2 K64 stages.
The prologue publishes stage0. Each body consumes two stages and publishes two.
The Full-tail drain consumes the last two stages. Other loop/tail forms reject.

The static region has 24 producers and 24 coupled reader pairs.
Those static counts are not dynamic cost bounds.
Dynamic producer instructions are `6*(2*T+2)` per wave.
The complete-pair transport adds `12*(2*T+2)` b128 reads per wave.
Charge all prologue, body, drain, scalar-base materialization, residual work,
`m0` setup, waits, hazard repairs, and diagnostic output work.
Final register allocation and spills remain machine admission checks.
The compiler reports all whole-dynamic-region cost terms as unknown.
It does not reuse finite-region payload intervals or claim a register saving.
Both existing experimental options remain necessary for unknown cost.
Known nonpositive cost cannot use that override.
This loop experiment has no automatic-selection or speed certificate.
