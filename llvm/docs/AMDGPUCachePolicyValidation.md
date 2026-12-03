# gfx90a existing cache-policy validation

## Scope

This is phase 1. It adds no public operation or policy operand.
Source base: `a4596bfbb7fdd3b3e02596ef0f30490458dbfafe`.
The fixed b32 API and `__AMDCACHE` remain unchanged.
Installed code revision: `e6d7054e913a61d88d1777c4cf1ad8e869811dae`.
`~/mi210_work/compiler/bin` includes this validation and phase-2 native widths.
See [AMDGPUCachePolicyWidths.md](AMDGPUCachePolicyWidths.md) for the release checks.
`~/mi210_work/compiler/BUILD-INFO.txt` lists the staged tools and hashes.
The Clang resource files are unchanged and match the reviewed build.
Source-build tools: `~/scratch/cache-policy-implementation/build/bin`.
Worker scratch: `~/scratch/cache-validation-implementation`.
Installed-release checks: `~/scratch/cache-policy-final-release`.

Sema rejects invalid constant policies before CodeGen emits an intrinsic.
One target-lowering checker runs before either selector removes auxiliary bits.
The buffer-fat-pointer IR pass rejects the unsupported AS9-to-LDS route early.
That check must run before SelectionDAG builds AS9 pointer arithmetic.
It also checks direct IR and bitcode, including live no-memory query results.
These checks run only for `gfx90a`, including its `amdgpu9.0a` triple form.
The pre-GFX12 operand mask is not an instruction-validity mask.
Other architectures keep their prior behavior.

## Per-family contract

Auxiliary values are GLC=1, SLC=2, SWZ=8, SCC=16, VOLATILE=0x80000000.
DLC=4 and unknown bits are rejected in every checked gfx90a policy operand.
SCC remains experimental. An encoding test does not prove its hardware effect.
SWZ is a separate buffer lowering control. It is not a cache field.
VOLATILE is a compiler control. It is not an instruction bit.
For volatile loads, existing memory legalization can also set GLC and add waits.
This change does not alter that behavior.

| Existing family | Accepted hardware fields | Accepted auxiliary controls | Evidence and boundary |
|---|---|---|---|
| Raw/structured buffer load/store, legacy vector and AS8 forms | GLC, SLC, SCC | SWZ, VOLATILE | All combinations reach object words through both selectors. Raw AS8 b32 load/store execute with policies 0..3. |
| MUBUF format load/store, raw/structured and vector/AS8 forms | GLC, SLC, SCC | SWZ, VOLATILE | All combinations reach object words. No separate format-conversion GPU claim. These are not MTBUF operations. |
| MTBUF typed load/store, raw/structured and vector/AS8 forms | GLC, SLC, SCC | SWZ, VOLATILE | All combinations reach object words. Raw AS8 32-bit UINT transfers execute with policies 0..3. |
| Scalar-buffer load, vector and AS8 forms | GLC only: aux 0 or 1 | None | Both SMEM and divergent VMEM fallback are checked. SMEM executes on immutable, four-byte-aligned i32 data. No SLC/SCC promise depends on divergence. |
| Raw/structured atomic buffer loads, vector and AS8 forms | GLC, SLC, SCC | SWZ, VOLATILE | Data-transfer opcodes, not RMW. All combinations reach object words. No separate atomic-load execution claim. |
| Buffer RMW atomics, raw/structured and vector/AS8 forms | SLC, SCC | SWZ, VOLATILE | Explicit aux GLC is rejected. Result use owns instruction GLC. Used/unused integer add encodings are checked. Raw AS8 integer add executes with aux 0/2. Ordering and scope do not change. |
| Image memory load/store/sample/gather and related forms | GLC, SLC, SCC | VOLATILE | Separate dmask, texture-failure, sampler, and opcode controls remain unchanged. 2D float load/store execute with policies 0..3. Other image operations have no execution claim. |
| Image RMW atomics | SLC, SCC | VOLATILE | Explicit aux GLC is rejected. Used/unused integer add object words are checked. No image-atomic execution claim. |
| Image getresinfo/getlod | GLC, SLC, SCC encodings | None | Their IR contract is `IntrNoMem`. VOLATILE is rejected. Query cache fields do not prove a cache-access effect. GET_LOD words are checked, but gfx90a objdump does not decode this tested form. Neither query executes here. |
| GLOBAL/load-to-LDS and local `global.load.lds.base` | GLC, SLC, SCC | VOLATILE | GLOBAL-to-LDS executes with policies 0..3 and asm LDS readback. The local base form retains SelectionDAG encoding evidence and its known strict-GI failure. |
| Raw/structured buffer-to-LDS, vector and AS8 forms | GLC, SLC, SCC | SWZ, VOLATILE | Raw vector/AS8 object words are checked. Raw AS8 b32 transfer executes with policies 0..3 and asm LDS readback. |
| AS7 `load.to.lds` buffer wrapper | GLC, SLC, SCC | SWZ, VOLATILE | Lowering preserves SWZ in the raw AS8 intrinsic. The runtime constructs AS7 with the existing IR resource intrinsic and executes policies 8..11 through both selectors. |
| AS9 `load.to.lds` buffer wrapper | None on gfx90a | None | The complete pipeline has no working AS9 route. Source and backend reject all policies, including zero. No AS9 execution. |
| Local AS8 `gfx90a.as8.global.load.lds.x4` prototype | Aux exactly zero | None | Its existing narrow validator and tests remain unchanged. No new policy support. |
| Older buffer APIs with separate i1 GLC/SLC inputs | Existing boolean controls | Existing opcode inputs | They have no combined auxiliary policy to validate. No signature change. |
| Plain/global/flat nontemporal accesses and ordinary atomics | Existing compiler selection | Existing memory semantics | No new interface. Uniform nontemporal loads can still select SMEM without GLC/SLC. |
| Scoped b128, cooperative, prefetch, and newer-architecture forms | Existing contracts | Existing opcode inputs | No reinterpretation. Prefetch length is not a policy. No unsupported-architecture operation is enabled. |

Hardware references: MI200 ISA sections 9.1.10, 13.2, and 13.5..13.7.
Compiler references: `SIDefines.h`, `BUFInstructions.td`, `SMInstructions.td`,
`FLATInstructions.td`, `SIInstrFormats.td`, and `IntrinsicsAMDGPU.td`.
MTBUF SCC uses object bit 53, not its MUBUF position.
MUBUF SCC uses bit 15. GLOBAL SCC uses bit 25. MIMG SCC uses bit 7.
Some of these positions are reserved or absent in the manual.
The compiler retains their existing experimental encodings.
No SCC, DLC, unknown bit, or rejected atomic GLC request runs on the GPU.
SMEM has no encoded SLC/SCC policy field in this compiler.
The manual's SMEM NV field is not a supported auxiliary option.

## Validation results

- Seven new lit files pass. They check C, C++, HIP device diagnostics, direct IR,
  bitcode, both selectors, no-memory image queries, and other architectures.
- The original 22 b32-related lit files pass.
- Forty additional related lit files pass: 32 Clang files and eight LLVM files.
  One combined final run passes all 69 lit files.
- The b32 harness passes 128 object checks and 40 IR/bitcode rejections.
- The existing-family harness passes 2352 object-word checks and 840 IR/bitcode
  rejections across 44 tested forms. It checks every admitted auxiliary
  combination for those forms. RMW forms test used and unused results.
- The revised old probe passes 53 positive encoding checks and three source
  rejections. It no longer expects scalar SLC/SCC or raw DLC to disappear.
- The runtime builder checks 84 policy-bearing instructions in its two images.
- The native runtime passes 30 kernels per selector: 60 launches in total.
  SelectionDAG and strict GlobalISel both pass. Fallback is disabled.
- The unchanged b32 runtime also passes 32 launches, including both LTO paths.

Independent review of `96450c92eb7225ac86e863f8662b68d8f9bcbd0b` returned
PASS for phase-1 policy validation only. It repeated all 69 lit files, 2352
existing-family object checks, 840 rejections, and the b32 and revised probes.
It ran the 60-case existing-family and 32-case b32 GPU groups twice: 184
successful launches with no crash or guard mismatch. Additional review probes
confirmed real LTO rejection, subarchitecture-only target checks, and unchanged
representative behavior on other GPUs. These results do not approve every
AS7 source form, ordinary C LDS readback, or SCC hardware behavior.

Runtime device: `AMD Instinct MI210 (gfx90a:sramecc+:xnack-)`.
The runtime reports `hipDeviceAttributeImageSupport=1`.
Each of these final selector runs reports:

```text
PASS raw_0..3, typed_0..3, scalar_0..1
PASS lds_0..3, buffer_lds_0..3, fat7_lds_0..3, image_0..3
PASS atomic_used_0/2, atomic_unused_0/2
PASS: 30 kernels; immutable aligned scalar data; exact access range
```

Each kernel synchronizes without a crash.
The host checks payload words and output guards.
Direct-LDS kernels also check both LDS guards.
Image tests use finite unique float values and a guarded 66-by-3 image.
The host creates image resources with HIP texture/surface allocation APIs.
The kernels read the image SRD at object offset zero.
This follows installed `texture_indirect_functions.h` and
`amd_surface_functions.h`. It does not guess descriptor bits or sampler offsets.
Scalar data remains immutable for the whole kernel.
The tested scalar base and byte offset satisfy four-byte alignment.
This is a correctness test, not a cache-effect or performance test.
No full LLVM/Clang suite pass is claimed.

## Retained failure evidence

The full old strict-GlobalISel probe still aborts at `@lds_base_0`.
Its exit status is 134. The assertion remains at
`AMDGPURegBankLegalizeHelper.cpp:2346`:

```text
Assertion `RB == getRegBankFromID(MethodIDs[i])' failed.
Running pass 'AMDGPU Register Bank Legalize' on function '@lds_base_0'
```

The policy checker rejects invalid local-base policies before that failure.
It does not fix the valid local-base register-bank path.

The AS9 wrapper boundary was tested with the released compiler.
All policies 0, 1, 2, and 3 failed through both selectors.
With a lane offset, DAG aborted at `SelectionDAG.cpp:7198` with
`Invalid SIGN_EXTEND`. Strict GI could not legalize a p9 `G_PTR_ADD`.
Without a lane offset, DAG could not select `make.buffer.rsrc`.
Strict GI asserted at `MachineIRBuilder.cpp:1421` because the input operands
did not cover the output register.
The retained `cache-policy-as9-lds-invalid.ll` contains the lane-offset case.
Remove its GEP and pass `%r` to reproduce the zero-offset case.
The candidate instead reports this early diagnostic for either case:

```text
gfx90a load to LDS does not support address space 9
```

No strided-pointer lowering or new public interface was added.
AS7 remains supported. Its buffer wrapper preserves auxiliary SWZ.
GLOBAL and FLAT wrapper sources still reject SWZ.

A non-inreg C++ AS7 parameter route also fails strict GlobalISel in both the
released compiler and the phase-1 candidate. The retained source is
`llvm/test/CodeGen/AMDGPU/Inputs/cache-policy-as7-parameter.cpp`.
At O0 and O2, both tool versions exit 134 at
`AMDGPURegBankLegalizeHelper.cpp:2346`, with the assertion
`RB == getRegBankFromID(MethodIDs[i])`.
The executed AS7 kernels construct their resource inside the kernel instead.
That passing route does not prove that all AS7 C++ parameter/ABI forms work.
The manager accepted this unchanged failure as a phase-1 boundary, not a
validation regression or a working source interface. It must be fixed and
GPU-tested before that parameter route is used for new public support.

A normal C LDS readback also fails in the released compiler and the candidate.
The retained harness can reproduce it with `--c-lds-readback`.
Both the initial test and the test with an explicit completion wait report:

```text
lds_0 word 1: 55555555 != 3fa00000
C readback rc=1
```

The finalize-isel MIR contains the intended lane-addressed read at offset 4.
The final SelectionDAG object contains these additional steps:

```text
ds_read_b32 v1, v2 offset:4
ds_read_b32 v4, v4
s_waitcnt lgkmcnt(0)
v_mov_b32_e32 v1, v4
global_store_dword v2, v1, s[4:5] offset:4
```

The second LDS read uses lane*4, not lane*4+4.
The following copy selects that second value for the output store.
This inherited late-lowering defect is not a validation fix.
The passing LDS tests keep the existing transfer intrinsic.
They use documented `ds_read_b32` asm for readback, with VGPR constraints,
a memory clobber, and explicit completion waits.
The final object reads lane*4+4 and the guard addresses 0 and 260.
No C-generated LDS read replaces the asm readback.
Do not interpret this pass as a fix for ordinary C LDS reads.

## Reproduction

Run from the source repository. Use native ROCm, not Docker.
Every generated file and cache must remain outside Git.
Every harness subprocess has an explicit 120-second timeout.
The GPU wrapper waits for the lock. It does not stop other work.

```bash
source ~/scratch/env.sh cache-validation-implementation
ulimit -c 0
B=$HOME/scratch/cache-policy-implementation/build/bin
W=$HOME/scratch/cache-validation-implementation
ninja -C "$HOME/scratch/cache-policy-implementation/build" -j12 clang llc
"$B/llvm-lit" -sv clang/test/Sema/amdgpu-cache-policy-*.c \
  clang/test/CodeGen/amdgpu-cache-policy-buffer-lds.c \
  llvm/test/CodeGen/AMDGPU/cache-policy-*.ll
python3 llvm/utils/amdgpu-cache-policy-validation-test.py \
  --bin "$B" --scratch "$W/validation-final"
python3 llvm/utils/amdgpu-cache-policy-probe.py \
  --bin "$B" --scratch "$W/baseline"
python3 llvm/utils/amdgpu-global-cache-b32-test.py \
  --bin "$B" --scratch "$W/b32-final"
python3 llvm/utils/amdgpu-cache-policy-runtime-test.py \
  --bin "$B" --scratch "$W/runtime-final"
~/mi210_lock --status
~/mi210_lock "$W/runtime-final/runtime" "$W/runtime-final/kernels-dag.hsaco"
~/mi210_lock "$W/runtime-final/runtime" "$W/runtime-final/kernels-gi.hsaco"
```

The earlier b32 note lists the original 22 lit tests and b32 GPU commands.
To reproduce the C readback boundary, build the same runtime with
`--c-lds-readback --scratch "$W/runtime-c-readback"`.
Run its SelectionDAG image under `~/mi210_lock`. Expect exit status 1 above.
To compare MIR, use `llc -mcpu=gfx90a -stop-after=finalize-isel` on its
`kernels.ll`. Compare that with its retained `kernels-dag.dump`.
To reproduce the old full strict-GI failure, emit optimized IR from the revised
probe's generated `cache-policy-probe.c`. Compile it with
`llc -mcpu=gfx90a -global-isel -global-isel-abort=1` and core dumps disabled.

To reproduce the inherited C++ AS7 parameter boundary:

```bash
source ~/scratch/env.sh cache-validation-as7-boundary
ulimit -c 0
B=$HOME/scratch/cache-policy-implementation/build/bin
R=$HOME/mi210_work/compiler/bin
W=$HOME/scratch/cache-validation-as7-boundary
for O in 0 2; do
  "$B/clang" -cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a \
    -x c++ -O"$O" -emit-llvm \
    llvm/test/CodeGen/AMDGPU/Inputs/cache-policy-as7-parameter.cpp \
    -o "$W/as7-O$O.ll"
  for T in "$B/llc" "$R/llc"; do
    "$T" -mcpu=gfx90a -global-isel -global-isel-abort=1 \
      "$W/as7-O$O.ll" -o /dev/null
  done
done
```

The `llc` commands above are expected failures. They do not execute a GPU kernel.
The released comparison at review time was `cbebd5fc298443a9497046c973f41bc3c028bb71`.

The additional 40 related lit files use this command:

```bash
"$B/llvm-lit" -sv \
  clang/test/CodeGenOpenCL/builtins-amdgcn-{raw-buffer-*,s-buffer-load.cl,struct-buffer-*,load-to-lds.cl,global-async-load-lds.cl} \
  clang/test/SemaOpenCL/builtins-amdgcn-{raw-buffer-*,s-buffer-*,struct-buffer-*,raw-ptr-buffer-*,global-load-lds*-err.cl} \
  clang/test/CodeGenHIP/{amdgpu-load-to-lds.hip,builtins-amdgcn-buffer-format.hip,builtins-amdgcn-global-load-lds-base.hip} \
  clang/test/SemaHIP/{amdgpu-global-load-lds-template.hip,builtins-amdgcn-buffer-format.hip,builtins-amdgcn-raw-buffer-atomic*.hip} \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.s.buffer.load{,.illegal-types}.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.ptr.s.buffer.load{,-mmo,.illegal-types}.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.raw.ptr.atomic.buffer.load.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.image.atomic.dim.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.raw.tbuffer.load.ll
```
