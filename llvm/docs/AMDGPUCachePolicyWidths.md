# gfx90a native GLOBAL cache widths

## Scope

This is phase 2. It extends the exact b32 GLOBAL pointer API.
Source base: `d6fe5a5df127302ef96d42b1c6aec4d4683c8b8f`.
The [b32 contract](AMDGPUCachePolicyB32.md) still applies.
The [phase-1 validation boundaries](AMDGPUCachePolicyValidation.md) still apply.
Released code revision: `e6d7054e913a61d88d1777c4cf1ad8e869811dae`.
Installed tools are in `~/mi210_work/compiler/bin`.
`~/mi210_work/compiler/BUILD-INFO.txt` records the staged subset and checksums.
The retained Clang resource files match the reviewed build byte for byte.
The source build in `~/scratch/cache-policy-implementation/build` is disposable.
Worker scratch is `~/scratch/cache-policy-widths`.
Installed-release checks use `~/scratch/cache-policy-final-release`.
No `AGENTS.md` file changed.

## Public types and access range

The new names are `__builtin_amdgcn_global_load_cache_bN` and
`__builtin_amdgcn_global_store_cache_bN`.
The load takes `(pointer, constant_policy)`.
The store takes `(pointer, data, constant_policy)` and returns `void`.
The store data type matches the load result type.
The compiler does not add public typedefs.

| Suffix | Load result and store data | Bytes transferred | Pointer alignment | Native load / store |
|---|---|---:|---:|---|
| b8 | `unsigned char` | 1 | 1 | `GLOBAL_LOAD_UBYTE` / `GLOBAL_STORE_BYTE` |
| b16 | `unsigned short` | 2 | 2 | `GLOBAL_LOAD_USHORT` / `GLOBAL_STORE_SHORT` |
| b32, unchanged | `unsigned int` | 4 | 4 | `GLOBAL_LOAD_DWORD` / `GLOBAL_STORE_DWORD` |
| b64 | Extended vector of 2 `unsigned int` elements | 8 | 4 | `GLOBAL_LOAD_DWORDX2` / `GLOBAL_STORE_DWORDX2` |
| b96 | Extended vector of 3 `unsigned int` elements | 12 | 4 | `GLOBAL_LOAD_DWORDX3` / `GLOBAL_STORE_DWORDX3` |
| b128 | Extended vector of 4 `unsigned int` elements | 16 | 4 | `GLOBAL_LOAD_DWORDX4` / `GLOBAL_STORE_DWORDX4` |

The object must be live. All payload bytes must be accessible.
These are raw object-representation transfers, not numeric conversions.
Byte and short results zero-extend when promoted.
Use a bit-preserving conversion for signed or float wrappers.
The compiler does not impose an integer-pointee effective type.

The b96 operation transfers exactly 12 bytes.
The C/C++ vector object can have `sizeof` 16 and alignment 16.
Neither property widens the hardware access or its pointer alignment.
Do not use `sizeof` of that vector to specify a 12-byte payload copy.

### C and C++ examples

These examples also work in HIP device functions.
No include is needed for the builtins or `__AMDCACHE`.
The typedef below belongs to the example, not to the compiler namespace.

```c
typedef unsigned u3 __attribute__((ext_vector_type(3)));

void copy12(const void *src, void *dst) {
  u3 bits = __builtin_amdgcn_global_load_cache_b96(
      src, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
  __builtin_amdgcn_global_store_cache_b96(
      dst, bits, __AMDCACHE(L1_NORMAL, L2_STREAM));
}

unsigned read_byte(const void *src) {
  return __builtin_amdgcn_global_load_cache_b8(
      src, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
```

```cpp
using u2 = unsigned __attribute__((ext_vector_type(2)));
using GlobalVoid = void __attribute__((address_space(1)));

u2 read8(const GlobalVoid *src) {
  return __builtin_amdgcn_global_load_cache_b64(
      src, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
}

using Result = decltype(__builtin_amdgcn_global_load_cache_b16(
    (const void *)0, __AMDCACHE(L1_NORMAL, L2_NORMAL)));
static_assert(__is_same(Result, unsigned short));
```

Only gfx90a supports these checked operations.
Both the CPU spelling and the `amdgpu9.0a-amd-amdhsa` triple work.
Source pointers use AS0 or AS1 and point to object storage.
`void *` and `const void *` storage pointers also work.
An AS0 caller must guarantee GLOBAL memory. CodeGen casts AS0 to AS1.
Loads accept const storage. Stores reject const storage.
Both reject volatile and atomic pointees before implicit conversions.
Namespace-scope type queries and dependent templates work.

The same `__AMDCACHE(l1,l2)` macro supplies all policies.
The four documented values are exact: 0, GLC=1, SLC=2, and GLC|SLC=3.
No new selector, wrapper, target flag, SCC, or DLC support is added.
The frontend checks the full integer constant before conversion to i32.
High bits cannot disappear through truncation.
These operations are non-volatile and non-atomic.
Policy does not supply a fence, ordering, synchronization, or a fresh value.
Unused loads can disappear. SLC does not imply `nontemporal` metadata.

### Alignment evidence

Sema uses the declared object's alignment and a known byte offset.
It diagnoses an offset only when both prove misalignment for that width.
It does not infer pointer alignment from the vector ABI or a cast pointee.
It skips side effects and unknown addresses. It adds no runtime check.
Unknown alignment remains a caller precondition.

MI200 ISA sections 9.1.10 and 13.7 list the policy fields and native forms.
The opcode tables list native X2, X3, and X4 operations.
Section 9.1.7 discusses buffer Dword alignment.
That buffer text alone does not prove GLOBAL alignment behavior.
Existing GLOBAL compiler patterns admit four-byte-aligned wide operations.
The GPU tests execute native wide forms at allocation offsets 4 and 12,
with a 32-byte lane stride. These addresses are not aligned to 8 or 16 bytes.
Both selectors and their LTO images pass on MI210.
The byte tests use odd addresses. The short tests use offset 2.
No claim permits an address below the alignment in the table.

The native opcodes and policy fields are **decode-confirmed** from final
object words. The tested policies and alignments are **executed-confirmed**.
This is not a cache-effect measurement or proof of every ISA statement.

## IR and backend

Each width has a fixed intrinsic pair named
`llvm.amdgcn.global.{load,store}.cache.bN`.
Pointers use AS1. The policy is an i32 `immarg`.
The wide data types are `<2 x i32>`, `<3 x i32>`, and `<4 x i32>`.
The b8 and b16 intrinsics use legal i32 register carriers.
Their loads zero-extend the memory value. Their stores use the low 8 or 16 bits.
Clang truncates the load result to the public unsigned type.
Clang zero-extends subword store data to the carrier.
The b32 intrinsic signature does not change.

The shared target-memory path validates target, policy, and metadata.
It preserves the real pointer, offset zero, and exact memory size.
Memory alignment follows the table, not the data type's ABI alignment.
MMOs remain non-volatile and `NotAtomic`.
Loads read argument memory only. Stores write argument memory only.
Pointers do not escape. Neither operation is speculatable.
No integer-pointee TBAA or SLC-derived `MONonTemporal` is added.
The intrinsic survives until native instruction selection.

SelectionDAG shares one pattern class across all widths.
GlobalISel selects the native opcode from the exact MMO size.
The active rules and legacy mappings use the correct VGPR widths.
No new target node or custom legalization is needed.
The tests check MMOs and exact fields after `SIMemoryLegalizer`.

## Results

- All 69 phase-1 lit files pass. Seven new lit files also pass: 76 in total.
- The width harness passes 1,536 final-object access checks across O0/O2/O3
  and real LLD LTO, with both selectors. Strict GlobalISel disables fallback.
- It passes 200 policy rejections through direct IR and bitcode.
- It passes 270 additional target, metadata, policy, immediate, type, and address-space
  rejection checks. This includes 30 `llvm-as` verifier checks.
- It passes 20 real LLD LTO invalid-policy rejections.
- Each of eight width images passes 80 GPU kernels: 640 launches in the final
  group. The images cover O0/O2/O3 and LTO with both selectors.
- An earlier width group also passed 640 launches. The final group adds distinct
  subword lane values. The total new-width execution count is 1,280 launches.
- The unchanged b32 harness passes 128 object checks, 40 policy rejections,
  and 32 GPU launches, including both LTO paths.
- The unchanged existing-family harness passes 2,352 object checks and 840
  rejections. Its runtime builder passes 84 object checks. Both runtime images
  pass 30 kernels each: 60 GPU launches.
- The revised old probe still passes 53 positive object checks and three source
  rejections. It retains the phase-1 boundaries.

The final execution group has 732 launches, including 92 regression launches.
All execution in this worker has 1,372 successful launches.

The runtime checks exact integer bits and all output bytes after each launch.
It uses distinct lane/component values, zero, sign bits, all ones, and raw NaNs.
It checks subword promotion separately through an unsigned b32 output.
It checks all three b96 words and the following canary word.
The runtime uses exactly 12 payload bytes for b96, not vector `sizeof`.
Both source address spaces and uniform/divergent addresses execute.
Every final image passes opcode checks before it runs.
No rejected field, uncertain SCC request, or invalid encoding runs on the GPU.

The device is `AMD Instinct MI210 (gfx90a:sramecc+:xnack-)`.
No kernel crashes or fails synchronization.
No payload or output guard differs from the expected bytes.
No full LLVM/Clang suite or performance result is claimed.
The inherited LDS and AS7/AS9 limits remain outside this GLOBAL-p64 phase.

## Independent review and installed release

Independent review returned PASS for phase-1 validation and phase-2 widths.
It repeated all 76 focused lit files and the documented CPU harnesses.
All 732 launches in the mandatory GPU group passed on MI210.
Additional review cases checked adjacent 12-byte records, padded vector locals,
noinline vector arguments/results, component changes, and direct-IR subword
carriers. No release blocker remained.

The manager installed the reviewed tools and verified their file hashes or
symlink targets against the candidate. The installed tools repeated all width,
b32, existing-family, and baseline CPU checks. They generated fresh GPU images.
All 732 installed-release launches passed: 640 width, 32 b32, and 60 existing-family
launches. Values, promotion, guards, and synchronization all passed.
`toolchain-build.sh --verify-only` also passed. This does not fix the inherited
LDS/AS7/AS9 boundaries or establish SCC hardware effects.

## Reproduction

Run from the source root. Keep scratch outside every Git repository.
Every harness subprocess has an explicit 120-second timeout.
The commands below do not install tools or stop servers.

```bash
source ~/scratch/env.sh cache-policy-widths
ulimit -c 0
W=$HOME/scratch/cache-policy-widths
B=$HOME/scratch/cache-policy-implementation/build/bin
ninja -C "${B%/bin}" -j12 clang llc opt llvm-as llvm-dis llvm-link \
  llvm-mc llvm-objdump llvm-readelf lld
python3 llvm/utils/amdgpu-global-cache-widths-test.py --bin "$B" --scratch "$W/probe"
python3 llvm/utils/amdgpu-global-cache-b32-test.py --bin "$B" --scratch "$W/b32"
python3 llvm/utils/amdgpu-cache-policy-validation-test.py --bin "$B" --scratch "$W/validation"
python3 llvm/utils/amdgpu-cache-policy-probe.py --bin "$B" --scratch "$W/baseline"
python3 llvm/utils/amdgpu-cache-policy-runtime-test.py --bin "$B" --scratch "$W/runtime"
~/mi210_lock --status
# Each command waits for the GPU lock. Do not remove the wrapper.
for image in kernels-O{0,2,3}-{dag,gi} lto-{dag,gi}; do
  ~/mi210_lock "$W/probe/runtime" "$W/probe/$image.hsaco"
done
for image in kernels-{dag,gi} lto-{dag,gi}; do
  ~/mi210_lock "$W/b32/runtime" "$W/b32/$image.hsaco"
done
~/mi210_lock "$W/runtime/runtime" "$W/runtime/kernels-dag.hsaco"
~/mi210_lock "$W/runtime/runtime" "$W/runtime/kernels-gi.hsaco"
```

For installed-tool harness checks, use
`B=$HOME/mi210_work/compiler/bin` and
`W=$HOME/scratch/cache-policy-final-release`, then run the Python and GPU
commands above. Omit the source build command. Keep the source-build `B` for
lit: its generated site configuration selects the reviewed build.

Run the 76 focused lit files with these source-named groups:

```bash
"$B/llvm-lit" -sv \
  clang/test/CodeGen/amdgpu-global-cache-* \
  clang/test/Sema/amdgpu-global-cache-* \
  clang/test/SemaCXX/amdgpu-global-cache-* \
  clang/test/Preprocessor/{amdgpu-amdcache.c,init-amdgpu.c,amdgpu-subarch-cc1-target-cpu.cl} \
  clang/test/CodeGen/amdgpu-cache-policy-* \
  clang/test/Sema/amdgpu-cache-policy-* \
  clang/test/CodeGenHIP/{amdgpu-load-to-lds,builtins-amdgcn-buffer-format,builtins-amdgcn-global-load-lds-base}.hip \
  clang/test/SemaHIP/{amdgpu-global-load-lds-template,builtins-amdgcn-buffer-format,builtins-amdgcn-raw-buffer-atomic-add,builtins-amdgcn-raw-buffer-atomic-fmin-max}.hip \
  clang/test/CodeGenOpenCL/builtins-amdgcn-{global-load-lds,global-load-lds-base,global-load-store,global-async-load-lds,load-to-lds,raw-buffer-*,s-buffer-load,struct-buffer-*}.cl \
  clang/test/SemaOpenCL/builtins-amdgcn-{global-load-lds*,raw-buffer-*,raw-ptr-buffer-load-lds*,s-buffer-load-error,struct-buffer-format-error}.cl \
  llvm/test/CodeGen/AMDGPU/global-cache-*.ll \
  llvm/test/CodeGen/AMDGPU/GlobalISel/global-cache-*-regbank.mir \
  llvm/test/Transforms/InstCombine/AMDGPU/global-cache-*.ll \
  llvm/test/CodeGen/AMDGPU/cache-policy-*.ll \
  llvm/test/CodeGen/AMDGPU/gfx90a-as8-global-load-lds-x4{,-invalid}.ll \
  llvm/test/CodeGen/AMDGPU/{global-load-saddr-to-vaddr.ll,merge-global-load-store.mir} \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.image.atomic.dim.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.ptr.s.buffer.load{,-mmo,.illegal-types}.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.s.buffer.load{,.illegal-types}.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.raw.ptr.atomic.buffer.load.ll \
  llvm/test/CodeGen/AMDGPU/llvm.amdgcn.raw.tbuffer.load.ll
```
