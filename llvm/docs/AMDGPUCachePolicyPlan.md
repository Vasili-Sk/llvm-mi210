# MI210 cache-policy control from C and HIP

Current existing-family validation is recorded in
[AMDGPUCachePolicyValidation.md](AMDGPUCachePolicyValidation.md).
It replaces the old silent-drop expectations below.
The old release results below remain historical evidence.

## 1. Scope and decision

This is the approved initial implementation plan.
The installed release now includes existing-family validation and exact GLOBAL
load/store interfaces at 8, 16, 32, 64, 96, and 128 bits.
See [AMDGPUCachePolicyWidths.md](AMDGPUCachePolicyWidths.md) for the current API,
independent review, and GPU release checks. The initial b32 contract remains in
[AMDGPUCachePolicyB32.md](AMDGPUCachePolicyB32.md).

Target: MI210, `gfx90a` only.
Source base: `e1d0ff2803b174d23fd4ebd11e72a815eac1e4b6`.
Released tools: `/home/vasilisk/mi210_work/compiler/bin`.

The compiler already exposed policy operands for buffer, image, and direct-to-LDS operations. The initial gap was independent GLC/SLC selection for plain global pointer loads and stores. The installed GLOBAL interfaces now cover that gap at the native widths.

Build one explicit global pointer load/store mechanism first. Do not make buffer-wrapper changes a prerequisite. Do not add a pragma, attribute, compiler flag, or metadata consumer in the first release.

The first release had two fixed 32-bit builtins. The native-width extension is now installed. Both accept normal C/HIP pointers with a documented global-memory precondition and emit exact GLC/SLC bits. Other memory semantics remain separate work.

## 2. Hardware fields and support boundary

Use `/home/vasilisk/docs-hw/mi200-isa.md`, section 9.1.10 and sections 13.2, 13.5, 13.6, and 13.7.

| Field | Meaning and support boundary |
|---|---|
| GLC on vector loads | The access misses L1 and fetches from L2. This does not mean a separate L2 fetch for each lane. |
| GLC on vector stores | Write combining remains enabled. The combined line does not remain in L1. |
| GLC on RMW atomics | Selects whether the instruction returns the old value. It is not an independent cache switch. |
| SLC | The narrative describes L2 streaming policy. Some tables call it bypass. Do not promise disabled L2 or one HBM access per source access. |
| SCC | LLVM encodes this field on several gfx90a families. Hardware cache behavior and the manual discrepancies remain unresolved. Keep it experimental. |
| DLC | Not a supported gfx90a policy choice. Do not use the broad LLVM pre-GFX12 mask as a validity check. |
| SMEM NV | The MI200 table lists NV at bit 15. The local gfx90a encoder does not map a policy operand there. This needs separate research. Do not reuse the GFX12 NV flag. |

LLVM auxiliary values are GLC=1, SLC=2, DLC=4, and SCC=16. They are not encoded bit positions. See `llvm/lib/Target/AMDGPU/SIDefines.h:593-659`.

LLVM encodes SCC at MUBUF bit 15, GLOBAL bit 25, and MIMG bit 7. The MI200 tables mark these positions as reserved. MTBUF also needs its own field audit. Encoding and decoding prove neither legal hardware behavior nor cache effect. Do not expose SCC as a stable option in the first pointer API.

`SWZ`, `LDS`, `ACC`, and descriptor fields are separate controls. Intrinsic auxiliary bit 31 can record compiler volatility. It is not a hardware cache bit.

Cache policy does not replace fences, ordering, synchronization scope, or completion waits.

## 3. Existing interfaces and measured limits

The probe is `llvm/utils/amdgpu-cache-policy-probe.py`. It compiles C with the released compiler and checks object words. It does not run GPU code.

The revised baseline has **60 encoded-instruction checks** under the default SelectionDAG path. This count includes known defects and experimental encodings. A passing baseline does not mean all requests are supported.

| Path | Current result | Evidence |
|---|---|---|
| Raw buffer load/store | Existing last `aux` argument encodes all eight GLC/SLC/SCC combinations. SCC remains experimental. | C compile and decode |
| Global-to-LDS and local `global_load_lds_base` | Existing last argument encodes the same combinations under SelectionDAG. | C compile and decode |
| Image load/store | Existing last argument encodes GLC/SLC combinations. SCC also encodes at MIMG bit 7, which the manual marks reserved. | C compile and decode |
| Scalar buffer load | GLC encodes. SLC/SCC can appear in assembly text but disappear from object code. | C compile and decode |
| Divergent global non-temporal load/store | The tested VMEM accesses emit GLC plus SLC. | C compile and decode |
| Generic-pointer non-temporal load | The tested divergent access emits `flat_load_dword glc slc`. | C compile and decode |
| Uniform non-temporal kernel load | Can select `s_load_dword` with no GLC/SLC. The non-temporal builtin does not guarantee a VMEM instruction. | Both selectors |
| Volatile global load | The tested load emits GLC and a completion wait. This is not an independent policy interface. | C compile and decode |
| Buffer atomic add, `aux=2` | Used result emits GLC plus SLC. Unused result emits SLC. | C compile and decode |
| Raw buffer load, `aux=4` | Unsupported DLC disappears. It can encode identically to `aux=0`. | Both selectors |
| Typed/structured buffer and buffer-to-LDS IR forms | Existing forms carry auxiliary policy operands. Add missing C wrappers only where needed. MUBUF format builtins are not MTBUF typed-buffer builtins. | Source inspection |
| Scratch | The ISA shares the FLAT format. Existing MC tests cover policy fields. Source private accesses and compiler spills need separate contracts. | ISA and source inspection |

Scalar-buffer loads require invariant data and the specified alignment. Their scalar cache is not coherent with ordinary vector accesses during kernel execution. They are not a general replacement for mutable pointer loads. See `llvm/include/llvm/IR/IntrinsicsAMDGPU.td:1530-1553` and the scalar-buffer builtin documentation.

Some scalar-buffer `-S` output is misleading:

```text
aux=0:  word0 C0220102
aux=1:  word0 C0230102  (GLC)
aux=2:  word0 C0220102  (SLC lost)
aux=16: word0 C0220102  (SCC lost)
```

Check object words, not only assembly modifiers.

A full strict-GlobalISel run of this baseline currently aborts in register-bank legalization at the local `lds_base_0` function. The assertion is in `AMDGPURegBankLegalizeHelper.cpp:2346`. Preserve the passing SelectionDAG evidence. Do not claim a full GlobalISel pass. Targeted raw-DLC, image-SCC, and uniform non-temporal probes passed through both selectors. Fixing the existing local LDS extension is not a prerequisite for the new pointer API.

Existing C buffer calls already accept a constant policy:

```c
unsigned x = __builtin_amdgcn_raw_buffer_load_b32(rsrc, byte_offset, 0, 2);
__builtin_amdgcn_raw_buffer_store_b32(x, rsrc, byte_offset, 0, 3);
```

`rsrc` is `__amdgpu_buffer_rsrc_t`. These are descriptor accesses, not arbitrary pointer accesses. Runtime policies need branches between constant-policy operations.

The available/visible and scoped b128 operations have memory-model contracts. They are not neutral templates for the new operations. Some b128 lowering deliberately uses fake monotonic ordering. Do not copy that ordering into the new cache API.

## 4. Interface choices

All new names and syntax below are proposals.

| Option | Advantages | Disadvantages | Decision |
|---|---|---|---|
| Policy argument in existing macros | Reuses current auxiliary operands. No compiler rebuild for valid existing paths. | Cannot add independent control to a plain pointer access. Descriptors retain their own bounds and addressing rules. | Useful independent application change. |
| Explicit pointer builtins | Per-access control. Real pointer alias identity. Policy remains an IR operand. | Requires frontend and both backend paths. Intrinsics can reduce ordinary load/store optimization. | First compiler implementation. |
| Scoped pragma | Keeps ordinary expression syntax. Covers many accesses. | Needs AST persistence, serialization, scope rules, and exclusions for hidden accesses. | Defer. Lower through the explicit operations if exact control is required. |
| Advisory metadata | Existing `!mem.cache_hint` transport can retain ordinary IR loads/stores. | Hints can be dropped. GlobalISel propagation and an AMDGPU consumer are missing. | Separate future hint interface. Not an exact-bit contract. |
| Pointer/function attributes | Convenient defaults. | Aliases, casts, inlining, and overrides complicate propagation. | Defer. Do not invent an address space just for policy. |
| Inline assembly | Immediate opcode control without a compiler change. | Register, address, memory-effect, and wait handling are error-prone. Weak optimizer visibility. | Reference method, not the public compiler interface. |
| Compiler flag | Small application change. | Too broad for mixed data. Needs spill, ABI, and atomic exclusions. | Defer. |

Do not implement several policy transports at once. Do not teach every generic IR optimizer a new mechanism. Use conservative intrinsic semantics first. Add special transforms only when required.

## 5. Fixed first-release contract

### Public C/HIP interface

Proposed logical signatures:

```c
unsigned __builtin_amdgcn_global_load_cache_b32(pointer, constant_policy);
void __builtin_amdgcn_global_store_cache_b32(pointer, unsigned_bits, constant_policy);
```

These are checked builtins, not ordinary function declarations. Data width is fixed. Pointer checking is explicit. A wrapper may name types, but must not replace an immediate policy with a runtime C function parameter.

Required rules:

- Accept normal C/HIP address-space-0 object pointers and explicit address-space-1 object pointers. This includes pointers to object storage passed as `void *` or `const void *`. It does not make `void` an object type. The same qualifier checks apply.
- A caller who passes an AS0 pointer must guarantee that it points to global memory. This is an explicit global-only operation, not a claim that every generic pointer is global.
- CodeGen converts an accepted AS0 pointer to AS1 with `addrspacecast`. Preserve the pointer value. Do not round-trip it through an integer or construct a buffer descriptor.
- Reject known LDS, private, constant, resource, function, and other unsupported pointer address spaces in the first release.
- Accept const pointees for loads. Reject const pointees for stores.
- Reject volatile and atomic pointees before implicit conversion can erase their qualifiers.
- Require four readable bytes for a load or four writable bytes for a store. Require four-byte alignment. Misaligned calls violate the documented precondition. Diagnose known object-base offsets that prove misalignment. Unknown alignment remains a caller precondition. Do not add a runtime alignment check.
- Transfer the four-byte object representation. Do not attach false integer-pointee TBAA. Typed float and signed wrappers use bit-preserving conversions, not numeric conversion or an incompatible lvalue cast.
- The object must be live and the access must follow ordinary non-atomic race rules. Policy bits do not make unsynchronized communication valid.
- Support exactly policies 0, 1, 2, and 3: NONE, GLC, SLC, and GLC|SLC.
- Zero means exact zero policy bits. It does not mean that the compiler can choose another policy. An old wrapper may choose zero as its default argument, but its meaning remains exact zero.
- Reject SCC, DLC, software volatile bits, and every unknown bit. SCC is experimental, not a stable pointer-API option.
- Require a compile-time integer constant. Reject other targets.

Ordinary HIP pointers use AS0. An AS1-only builtin would not meet the normal HIP-pointer requirement. This public contract resolves that issue without adding a general FLAT policy interface.

### IR contract

Use two fixed intrinsics with AS1 pointer operands:

```text
i32 llvm.amdgcn.global.load.cache.b32(ptr addrspace(1), i32 immediate_policy)
void llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32 bits, i32 immediate_policy)
```

No pointer or result type overloading is needed for this release. Their pointer arguments carry four-byte alignment. The operations are non-volatile and `NotAtomic`.

Declare correct argument-memory read/write effects, no capture, and appropriate no-callback/no-free/will-return properties. Do not mark loads as arbitrary speculatable arithmetic or stores as pure operations. The policy remains an operand until target instruction selection.

An exact request applies to every retained access. It does not force an unused non-volatile load to execute. It does not provide a fence or a fresh value from another thread. Legal dead-code removal and motion remain possible. Do not merge unequal policies or convert an operation early to an unannotated ordinary load/store.

The first release need not add custom vectorization or load/store merging. Conservative handling is acceptable. A uniform pointer must not select SMEM and lose a VMEM policy.

### Two validation layers

1. Sema checks source types, original qualifiers, constant policy, target, and pointer address spaces.
2. Backend lowering checks the IR target, intrinsic types, address space, immediate value, and complete supported mask. This covers direct `.ll`, bitcode, and LTO input.

Use one target-lowering validation helper for both selectors. Do not add a general multi-architecture policy framework for four values. Sema may perform its small source-level checks separately. LLVM verification enforces intrinsic types and `immarg`; target lowering must still reject invalid policy values. Do not silently mask them.

## 6. Backend implementation and invariants

| Area | Required work |
|---|---|
| Builtin declarations/docs | `clang/include/clang/Basic/BuiltinsAMDGPU.td` and `BuiltinsAMDGPUDocs.td`. Declare fixed b32 data forms and custom pointer checks. |
| Sema | `clang/lib/Sema/SemaAMDGPU.cpp` and diagnostics. Check qualifiers before erasure, pointer spaces, constants, and target. |
| C/HIP CodeGen | `clang/lib/CodeGen/TargetBuiltins/AMDGPU.cpp`. Emit the AS0-to-AS1 cast only under the explicit global-memory contract. Carry alignment and honest alias metadata. |
| IR definitions | `llvm/include/llvm/IR/IntrinsicsAMDGPU.td`. Fixed types, immediate operand, alignment, and true memory effects. |
| Shared machine-memory description | Add `SITargetLowering::getTgtMemIntrinsic` entries. Set the actual pointer, offset zero, size four bytes, alignment four, load/store flags, `NotAtomic`, and non-volatile semantics. |
| SelectionDAG | Add legal intrinsic lowering and patterns in `SIISelLowering.cpp` and `FLATInstructions.td`. Reuse existing GLOBAL encodings. Add a target node only if the current intrinsic pattern path needs it. |
| GlobalISel legalization/selection | `AMDGPULegalizerInfo.cpp` and `AMDGPUInstructionSelector.cpp`. Keep the policy and exact memory operand. |
| GlobalISel register banks | Cover the active register-bank legalization path and the legacy mapping path where supported. Inspect `AMDGPURegBankLegalizeHelper`/its rule tables and `AMDGPURegisterBankInfo.cpp`. Do not assume an unknown intrinsic receives a valid mapping. |
| Late memory policy | Audit `SIMemoryLegalizer.cpp`. Final instruction policy must equal the request. Do not copy fake monotonic ordering from b128 memory-model operations. |
| Combining | Reuse existing equal-`cpol` checks where applicable. Do not add an unequal-policy merge or an early plain-load rewrite. |

Correct IR memory effects alone do not establish the machine memory operand. Both selectors must receive the real address, size, alignment, and access kind. An immediate alone does not guarantee preservation.

Do not set `MONonTemporal` merely because policy SLC is present. Current non-temporal lowering adds GLC|SLC. That would corrupt an exact SLC-only request. Reject conflicting metadata or memory semantics rather than silently adding bits. The initial builtin has no volatile or atomic form.

Keep these invariants:

1. Different policies remain distinguishable IR operations.
2. No early rewrite loses the policy operand.
3. A retained access reads or writes exactly four bytes.
4. Uniformity cannot select a family that loses the requested fields.
5. Combining requires equal policy and compatible memory semantics.
6. Final memory legalization preserves exact policy, including zero.
7. Both selectors attach accurate MMOs and use valid register-bank mappings.

No new MC encoding is needed for documented GLC/SLC on GLOBAL instructions.

## 7. Acceptance tests for the first release

- Compile C and HIP device tests. Prove that ordinary HIP AS0 pointers work without a user cast. Test explicit AS1 pointers too.
- Reject unsupported targets and pointer address spaces. Test const loads, const-store rejection, volatile/atomic rejection, and original qualifier handling.
- Test all four policies on loads and stores with uniform and divergent addresses.
- Check exact zero and SLC-only policies after `SIMemoryLegalizer`.
- Check real machine addresses, size four, alignment four, read/write flags, non-volatility, and `NotAtomic`.
- Exercise active GlobalISel register-bank legalization and any supported legacy path. Disable fallback.
- Test direct IR and bitcode with unsupported DLC/SCC, unknown bits, bad types/spaces, and nonconstant operands. Do not rely on C diagnostics alone.
- Test aliasing, store-to-load dependencies, live and dead results, policy distinction, and no unequal-policy merges.
- Test optimization levels and LTO. Do not require a dead load to remain.
- Check signed/float wrapper bit preservation. Do not widen the access or attach false TBAA.
- Decode final object words. Printed modifiers alone are not acceptance evidence.
- Before shipping the new implementation, run GPU correctness tests under the MI210 mutex. Cache-effect and performance claims need separate hardware experiments.

The existing baseline tests current compiler behavior. It does not validate unimplemented builtins or hardware cache effects.

## 8. Later work, not MVP prerequisites

### Existing-family wrappers

Reuse current auxiliary arguments. Preserve descriptor bounds, offset semantics, alignment, and invariant-data requirements. Keep old wrappers compatible. Add new `_CP` forms where useful. A normal C parameter cannot replace an immediate policy argument. C++ compile-time template parameters can preserve it.

Do not add duplicate policy arguments to existing intrinsics. Keep the local AS8 direct-to-LDS prototype separate; its current auxiliary contract requires zero.

### Other widths

Add widths one at a time. Define alignment and exact access ranges. Intrinsic vector results do not automatically inherit ordinary-load splitting. Do not widen beyond the source object. Copy policy, pointer offset, alignment, and access flags to every split part.

### FLAT, private, volatile, and atomic operations

A true AS0/FLAT interface needs rules for global, LDS, and private segments. Cache bits do not imply an LDS cache effect. Private source accesses do not automatically define compiler spill policy.

Volatile forms need real volatile semantics and conflict rules for compiler-required bits and waits. Ordinary C/HIP atomics need preserved ordering and scope. Do not replace them with raw intrinsics. RMW GLC remains under return-value selection. Audit SLC/SCC per atomic opcode.

### SCC and NV

Keep SCC experimental until its hardware contract is established. Add no stable API promise based only on an LLVM encoding. Investigate SMEM NV independently.

### Syntax convenience

Add no pragma, attribute, or compiler flag without a demonstrated need. For an exact pragma, persist lexical policy in the AST and lower through the explicit operations. Define template, PCH/module, lambda, inlining, and hidden-access rules. A pragma around a call must not change a separately defined callee.

A future hint mode may use `!mem.cache_hint`. SelectionDAG carries that metadata; ordinary GlobalISel load/store translation does not currently populate it. Unequal hints can be dropped, and no AMDGPU consumer was found. This is not an exact-bit transport. Do not add target MMO flag bits casually; the existing target slots are assigned.

Address-space inference for future overloaded AS0 intrinsics must preserve policy in `collectFlatAddressOperands` and `rewriteIntrinsicWithAddressSpace`. The first fixed AS1 IR contract does not require those hooks.

## 9. Reduced implementation order

1. Approve the fixed C/HIP and IR contracts above.
2. Implement the two b32 operations with both selectors, MMOs, register banks, and target validation.
3. Pass strict backend and object-code acceptance tests. Then run GPU correctness tests.
4. Add existing-family application wrappers independently where needed.
5. Extend widths and memory semantics in separate changes.
6. Consider syntax convenience last.

## 10. Source evidence and reproduction

Important source locations at the source-base revision:

| Evidence | Location |
|---|---|
| Existing C policy arguments | `clang/include/clang/Basic/BuiltinsAMDGPU.td:250-314,442-447,1302` onward |
| Buffer/image argument forwarding | `clang/lib/CodeGen/TargetBuiltins/AMDGPU.cpp:335-380,2130-2242` |
| Scalar-buffer restrictions | `llvm/include/llvm/IR/IntrinsicsAMDGPU.td:1530-1553` |
| Buffer/LDS policy operands | `IntrinsicsAMDGPU.td:1568-2186,2905-2977` |
| Policy constants | `llvm/lib/Target/AMDGPU/SIDefines.h:593-659` |
| MUBUF/MTBUF fields | `BUFInstructions.td:3400-3437,3669-3703` |
| GLOBAL SCC field | `FLATInstructions.td:2758-2782` |
| MIMG SCC field | `SIInstrFormats.td:385-390`; compare MI200 ISA lines 8387-8394 |
| SMEM GLC encoding | `SMInstructions.td:532-557` |
| Late bit additions | `SIMemoryLegalizer.cpp:1017-1024,1190-1240` |
| RMW GLC meaning | `SIMemoryLegalizer.cpp:1153-1165` |
| Existing fake atomic b128 lowering | `SIISelLowering.cpp:1872-1916` |
| GlobalISel intrinsic MMO construction | `llvm/lib/CodeGen/GlobalISel/IRTranslator.cpp:3676-3679,3733-3751` |
| Legacy register-bank intrinsic handling | `AMDGPURegisterBankInfo.cpp:5707-5711` |
| Address-space inference hooks | `AMDGPUTargetTransformInfo.cpp:1347-1414` |
| Uniform-load selection | `AMDGPUISelDAGToDAG.cpp:4758-4782` |
| Machine policy equality check | `SILoadStoreOptimizer.cpp:1155` |
| Cache-hint extraction/verification | `llvm/lib/CodeGen/CodeGenCommonISel.cpp:31-45`; `llvm/lib/IR/Verifier.cpp:5841-5922` |
| Unequal hint removal | `llvm/lib/Transforms/Utils/Local.cpp:3389-3393` |
| Vector intrinsic expansion failure | `llvm/lib/CodeGen/SelectionDAG/LegalizeVectorTypes.cpp:1375-1391` |

Run the retained baseline from this LLVM repository:

```bash
source ~/scratch/env.sh cache-policy-plan
ulimit -c 0
python3 llvm/utils/amdgpu-cache-policy-probe.py \
  --bin ~/mi210_work/compiler/bin \
  --scratch ~/scratch/cache-policy-plan/reproduce
```

The script uses `--target=amdgcn-amd-amdhsa -mcpu=gfx90a -nogpulib -O2` and checks `llvm-objdump` output. Every subprocess has a 120-second timeout. It checks 60 memory instructions: eight policies across five paths, six pointer cases, two atomic cases, five image policies across two paths, one unsupported-DLC case, and one uniform non-temporal kernel case.

It reports the scalar-policy and unsupported-DLC defects, the uniform non-temporal limit, and the experimental SCC status. Scratch is disposable. The retained source and expected results are the evidence.

To reproduce the plain-HIP pointer issue without a runtime, compile a HIP source with `int generic(int *p)` and `int global(int __attribute__((address_space(1))) *p)` device functions. Use the released compiler with `-cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -emit-llvm`. Their arguments are `ptr` and `ptr addrspace(1)`. Calling the AS1 function with the ordinary pointer gives an address-space conversion diagnostic. The proposed checked builtin must handle this case explicitly.

This baseline does not test the new pointer interface. It makes no GPU cache-effect claim.
