# gfx90a global cache b32 builtins

## Public interface

```c
unsigned __builtin_amdgcn_global_load_cache_b32(pointer, constant_policy);
void __builtin_amdgcn_global_store_cache_b32(pointer, unsigned_bits, constant_policy);
```

These checked builtins support C, C++, and HIP device code on `gfx90a` only.
The pointer must point to object storage in address space 0 or 1.
The interface also accepts storage pointers passed as `void *` or `const void *`.
This does not make `void` an object type.
Const-store and volatile/atomic restrictions still apply.
An AS0 caller must guarantee that the object is in global memory.
CodeGen converts AS0 to AS1 with `addrspacecast`.
It keeps the source pointer as the alias identity.
It does not create a resource descriptor or integer-pointee TBAA.

Each access transfers four bytes of object representation.
The object must be live and aligned to four bytes.
A load requires four readable bytes.
A store requires four writable bytes.
Misaligned calls violate the precondition.
Sema diagnoses known object-base offsets that prove misalignment.
It uses the declared object's actual alignment, not a cast pointer type.
It skips side-effecting expressions and unknown object addresses.
Unknown alignment remains a caller precondition.
The compiler does not add a runtime alignment check.
Loads accept const pointees.
Stores reject const pointees.
Both operations reject volatile and atomic pointees before implicit conversions.
Use a bit-preserving conversion for signed or float wrappers.

### Named cache policy

The compiler predefines the function-like macro `__AMDCACHE(l1,l2)`.
No include is needed in `gfx90a` device C, C++, or HIP code.
The macro and its reserved helpers are absent for other architectures and HIP
host compilation. They are also absent in OpenCL, assembly preprocessing,
Objective-C, CUDA, and HLSL.
Pass the selector tokens exactly as shown below.
The compiler does not define bare `L1_NORMAL`, `L1_NO_REUSE`, `L2_NORMAL`, or
`L2_STREAM` macros.

| Policy expression | Value | Exact fields |
|---|---|---|
| `__AMDCACHE(L1_NORMAL, L2_NORMAL)` | 0 | None |
| `__AMDCACHE(L1_NO_REUSE, L2_NORMAL)` | 1 | GLC |
| `__AMDCACHE(L1_NORMAL, L2_STREAM)` | 2 | SLC |
| `__AMDCACHE(L1_NO_REUSE, L2_STREAM)` | 3 | GLC and SLC |

Each expansion is an integer constant expression.
Existing numeric policies remain supported.
Unknown or swapped selector tokens produce invalid C/C++ policy expressions.

These names describe non-atomic VMEM loads and stores on `gfx90a` only.
`L1_NO_REUSE` requests GLC.
For loads, GLC makes the access miss L1 and fetch from L2.
For stores, write combining remains enabled, but the combined line does not
remain in L1.
`L2_STREAM` requests the documented SLC L2 streaming policy.
It does not promise bypass, disabled L2, or an HBM transaction per access.
The names do not describe RMW atomics, where GLC selects the return value.
They do not imply SMEM support for SLC.

```c
unsigned bits = __builtin_amdgcn_global_load_cache_b32(
    src, __AMDCACHE(L1_NORMAL, L2_STREAM));
__builtin_amdgcn_global_store_cache_b32(
    dst, bits, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
```

The policy must be an integer constant expression.
The compiler rejects all other bits, including DLC, SCC, and software bits.
Zero means exact zero, not a compiler-selected default.

These accesses are non-volatile and non-atomic.
Normal data-race rules apply.
The policy does not provide a fence, ordering, synchronization, or a fresh value.
An unused load can be removed.
SLC does not promise disabled L2 or one HBM transaction per access.

## IR and machine operations

```llvm
i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1), i32 immarg)
void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32, i32 immarg)
```

The pointer argument has alignment 4 and does not escape.
The load reads argument memory only.
The store writes argument memory only.
Neither operation is speculatable.
The intrinsic keeps its policy until instruction selection.

The shared `SITargetLowering::getTgtMemIntrinsic` path validates the target and policy.
LLVM verification checks fixed types, address spaces, and `immarg`.
The shared path rejects `!nontemporal` metadata.
It supplies the real pointer, offset 0, size 4, alignment 4, and access flags.
Its MMOs are non-volatile and `NotAtomic`.
It does not derive `MONonTemporal` from SLC.

Both selectors use existing `GLOBAL_LOAD_DWORD` and `GLOBAL_STORE_DWORD` encodings.
Uniform addresses also use VMEM.
The active register-bank rules and legacy mappings put these operands in VGPRs.
Generic GlobalISel intrinsic legalization already keeps the fixed types and immediate.
No custom legalization or new target node is needed.
Late memory legalization keeps the exact fields.
No changes to ordinary memory operations or atomics are required.

## Test evidence

Source base before this change: `787c45052394e4ddc5a1f2262c317806a5860c3b`.
Prior released code revision: `a2805bdd8f27de3d51de144429b4e51d732dd5d0`.
Released tools: `~/mi210_work/compiler/bin`.
The source build is `~/scratch/cache-policy-implementation/build`; it is disposable.
`~/mi210_work/compiler/BUILD-INFO.txt` lists the staged tools and checksums.
Other tools remain from the prior release. This task did not rebuild every installed helper.
The retained `lib/clang/24` resource files matched the prior candidate byte for byte.
The named-macro extension is a new candidate at
`~/scratch/cache-policy-implementation/build/bin`.
It has not been installed into the released tools.
The prior release does not predefine `__AMDCACHE`.

- Thirteen new lit files pass. They cover C, HIP, templates, diagnostics, both selectors, MMOs after memory legalization, both register-bank paths, direct IR/bitcode rejection, dead loads, alias dependencies, and distinct policies.
- The new harness uses all four named policy expressions for device source and passes 128 object-word checks. It covers all four policies, uniform/divergent addresses, O0/O2/O3, and real linker LTO. It tests both selectors. GlobalISel fallback is disabled.
- The harness passes 40 invalid-policy checks. Each backend rejects five invalid values for each operation through both IR and bitcode.
- GPU correctness passes 32 kernel launches on `AMD Instinct MI210 (gfx90a:sramecc+:xnack-)`. This includes eight kernels per image for SelectionDAG, strict GlobalISel, and both LTO paths. The tests check raw values and the four-byte access range.
- Seven related existing lit files pass.
- The old-interface probe passes its 60 SelectionDAG encoding checks. It retains its known SMEM SLC/SCC loss, unsupported raw-DLC loss, and uniform non-temporal limitation. It does not test the new API.

The frontend review fixes also pass namespace-scope load/store `decltype` tests.
These include dependent and nondependent templates in C++ and HIP.
Alignment tests cover known offsets 1, 2, and 3, explicit void casts, aligned
offsets 0 and 4, unknown pointers, weak base alignment, and side effects.
Independent implementation review returned PASS after the frontend fixes.
It repeated ten new and seven related lit files, 128 object checks, 40 policy
rejections, 32 supplied GPU launches, and 16 extra offset GPU launches.
It also checked namespace queries, SFINAE, original qualifiers, wide policies,
and conservative alignment handling. No implementation blocker remained.

The manager refreshed the release revision stamp without changing source code.
The release build passed all 17 focused lit files again.
Installed tool files then matched that build by SHA-256 or symlink target.
The installed tools passed the 128 encoding checks, 40 policy rejections,
32 GPU launches, and 60 old-interface encoding checks again.
`toolchain-build.sh --verify-only` also passed after staging.

The named-macro candidate passes the thirteen new and seven related lit files.
It passes the 128 encoding checks, 40 invalid-policy checks, and 32 GPU launches
with macro-generated images. Three new lit files check macro availability,
integer constant expressions, namespace isolation, bad selector tokens, and
C/C++/HIP builtin calls. Two existing AMDGPU preprocessing files also pass.
The backend is unchanged.
The first naming-extension review repeated all 22 lit files, 128 encoding checks,
40 policy rejections, and 32 GPU launches. It also passed 12 target-ID feature
cases, 24 invalid-selector cases, and seven host/target absence cases.
It found macro exposure in OpenCL and assembly preprocessing.
The language guard now excludes these modes and other unsupported dialects.
Availability tests check that all five definitions are absent there.
This scope fix still needs independent review.

The full old strict-GlobalISel baseline still has the previously recorded unrelated
`lds_base_0` failure in `AMDGPURegBankLegalizeHelper.cpp:2346`.
This change does not fix that failure.
No full LLVM/Clang suite pass or cache-effect measurement is claimed.

## Reproduction

All commands run from this source repository.
Build outputs, caches, and logs stay outside the repository.

```bash
source ~/scratch/env.sh cache-policy-implementation
ulimit -c 0
W=$HOME/scratch/cache-policy-implementation
B=$W/build/bin
cmake -S llvm -B "$W/build" -G Ninja \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_C_COMPILER=/opt/rocm-7.2.1/llvm/bin/clang \
  -DCMAKE_CXX_COMPILER=/opt/rocm-7.2.1/llvm/bin/clang++ \
  -DLLVM_ENABLE_PROJECTS='clang;lld' -DLLVM_TARGETS_TO_BUILD=AMDGPU \
  -DLLVM_ENABLE_ASSERTIONS=ON -DLLVM_INCLUDE_TESTS=ON \
  -DLLVM_PARALLEL_LINK_JOBS=1 -DLLVM_USE_LINKER=lld
ninja -C "$W/build" -j20 clang llc opt llvm-as llvm-dis llvm-objdump \
  llvm-mc llvm-readelf llvm-link lld llvm-config FileCheck count not split-file
"$B/llvm-lit" -sv clang/test/Preprocessor/amdgpu-amdcache.c \
  clang/test/CodeGen/amdgpu-global-cache-b32* \
  clang/test/Sema/amdgpu-global-cache-b32*.c \
  clang/test/SemaCXX/amdgpu-global-cache-b32-type-query.cpp \
  llvm/test/CodeGen/AMDGPU/global-cache-b32*.ll \
  llvm/test/CodeGen/AMDGPU/GlobalISel/global-cache-b32-regbank.mir \
  llvm/test/Transforms/InstCombine/AMDGPU/global-cache-b32.ll
python3 llvm/utils/amdgpu-global-cache-b32-test.py \
  --bin "$B" --scratch "$W/probe"
~/mi210_lock --status
# Run each command only when the GPU is available.
~/mi210_lock "$W/probe/runtime" "$W/probe/kernels-dag.hsaco"
~/mi210_lock "$W/probe/runtime" "$W/probe/kernels-gi.hsaco"
~/mi210_lock "$W/probe/runtime" "$W/probe/lto-dag.hsaco"
~/mi210_lock "$W/probe/runtime" "$W/probe/lto-gi.hsaco"
"$B/llvm-lit" -sv \
  clang/test/CodeGenOpenCL/builtins-amdgcn-global-load-store.cl \
  clang/test/CodeGenOpenCL/builtins-amdgcn-global-load-lds{,-base}.cl \
  llvm/test/CodeGen/AMDGPU/global-load-saddr-to-vaddr.ll \
  llvm/test/CodeGen/AMDGPU/merge-global-load-store.mir \
  llvm/test/CodeGen/AMDGPU/gfx90a-as8-global-load-lds-x4{,-invalid}.ll
"$B/llvm-lit" -sv clang/test/Preprocessor/init-amdgpu.c \
  clang/test/Preprocessor/amdgpu-subarch-cc1-target-cpu.cl
python3 llvm/utils/amdgpu-cache-policy-probe.py \
  --bin "$B" --scratch "$W/old-interface-baseline"
```

After independent review and manager staging, use these commands to check the
installed naming extension. The current prior release cannot run the updated
macro-based probe. Its recorded checks above used the numeric-policy probe.

```bash
source ~/scratch/env.sh cache-policy-release
ulimit -c 0
B=$HOME/mi210_work/compiler/bin
W=$HOME/scratch/cache-policy-release/installed
python3 llvm/utils/amdgpu-global-cache-b32-test.py --bin "$B" --scratch "$W"
~/mi210_lock --status
~/mi210_lock "$W/runtime" "$W/kernels-dag.hsaco"
~/mi210_lock "$W/runtime" "$W/kernels-gi.hsaco"
~/mi210_lock "$W/runtime" "$W/lto-dag.hsaco"
~/mi210_lock "$W/runtime" "$W/lto-gi.hsaco"
~/mi210_work/compiler/toolchain-build.sh --verify-only
```

The runtime harness needs native ROCm headers and `libamdhip64`.
Its default ROCm path is `/opt/rocm-7.2.1`.
It uses the system `g++` for host code and the candidate tools for device code.
The LLVM target-triple deprecation warning does not change the test results.
