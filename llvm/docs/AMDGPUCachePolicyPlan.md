# MI210 cache-policy control from C and HIP

## Scope and decision

This is an implementation plan. It does not change compiler behavior.

Target: MI210, `gfx90a`.
Source: `llvm-as8-b1-cpu` at `e1d0ff2803b174d23fd4ebd11e72a815eac1e4b6`.
Released tools: `/home/vasilisk/mi210_work/compiler/bin`.

The initial claim needs a correction. This compiler already exposes cache-policy arguments for buffer, image, and direct-to-LDS operations. Ordinary pointer loads and stores lack independent GLC/SLC selection.

Recommended order:

1. Expose the existing policy argument in application macros and wrappers.
2. Add target-specific pointer load/store builtins with an immediate policy operand.
3. Add a pragma only if ordinary dereference syntax is required.
4. Keep exact instruction-bit control separate from advisory cache hints.

Do not implement a new policy argument on an intrinsic that already has one.

## 1. ISA fields and limits

The local MI200 ISA reference is `/home/vasilisk/docs-hw/mi200-isa.md`.
Use section 9.1.10 for GLC behavior. Use sections 13.2 and 13.5 through 13.7 for instruction fields.

| Field | Meaning and limit |
|---|---|
| GLC on vector loads | Section 9.1.10 says the access misses L1 and fetches from L2. It can invalidate a matching L1 line. It does not fetch separately for every lane. |
| GLC on vector stores | Write combining still occurs. The combined line does not remain in L1. |
| GLC on RMW atomics | Selects whether the instruction returns the old value. It is not an independent L1-cache switch. |
| SLC | The narrative describes L2 streaming policy. Some encoding tables call it L2 bypass. Do not promise that it disables L2 or sends each access to HBM. |
| SCC | LLVM exposes an additional `scc` field on several gfx90a VMEM families. Object decoding confirms the field below. Its hardware cache effect was not tested here. |
| DLC | LLVM defines this bit for other targets. It is not a valid general gfx90a policy choice. |
| NV in SMEM | The MI200 field table lists NV at bit 15. The local gfx90a SMEM encoder does not map an NV cache-policy operand there. Treat this as a separate ISA/backend investigation. Do not reuse the GFX12 NV flag. |

LLVM policy values are not instruction bit positions:

```c
enum {
    MI210_CP_DEFAULT = 0,
    MI210_CP_GLC = 1,
    MI210_CP_SLC = 2,
    MI210_CP_SCC = 16
};
```

`SIDefines.h:593-605` defines these values. The real bit positions differ by instruction family.

The MI200 tables mark some positions as reserved where LLVM encodes SCC. For example, LLVM puts SCC at MUBUF bit 15 and GLOBAL bit 25. Label this result **encoding/decode-confirmed**, not **executed-confirmed**. Do not infer SCC behavior from its name.

`SWZ`, `LDS`, `ACC`, offsets, and the descriptor fields are separate controls. Bit 31 of several intrinsic auxiliary operands records compiler volatility. It is not a hardware cache bit.

Cache bits do not replace fences, atomic ordering, synchronization scope, or completion waits.

## 2. What already works

The reproducible probe is `llvm/utils/amdgpu-cache-policy-probe.py`.
It compiles C with the released tools. It checks object-code words after disassembly.
It does not execute GPU code.

Result: **56 encoded-instruction checks passed**.

| Access path | Current result on gfx90a | Evidence level |
|---|---|---|
| Raw buffer loads and stores | Existing last `aux` argument selects GLC, SLC, and SCC. All eight combinations of these bits encode. | C compile and object decode |
| Global-to-LDS builtin | Existing last argument selects the same eight combinations. | C compile and object decode |
| Local `global_load_lds_base` builtin | Existing last argument selects the same eight combinations. | C compile and object decode |
| Image loads and stores | Existing last argument selects all four GLC/SLC combinations. | C compile and object decode |
| Scalar buffer load | GLC encodes. SLC and SCC can appear in `-S` output but disappear from the object code. | C compile and object decode |
| Ordinary global load/store | The probe emits no cache bits. There is no explicit independent-bit argument on a dereference. | C compile and object decode |
| Non-temporal global load/store | `__builtin_nontemporal_load/store` emits GLC plus SLC. | C compile and object decode |
| Non-temporal generic-pointer load | Emits `flat_load_dword glc slc`. | C compile and object decode |
| Volatile global load | Emits GLC and a completion wait. This is not a general cache-control interface. | C compile and object decode |
| Buffer atomic add with `aux=2` | Used result emits GLC plus SLC. Unused result emits SLC. | C compile and object decode |
| Typed buffer, structured buffer, and buffer-to-LDS IR forms | Existing IR forms carry policy operands. Add missing C wrappers only where required. MUBUF format builtins are not MTBUF typed-buffer builtins. | Source inspection |
| Scratch instructions | The ISA shares the FLAT format. Existing MC tests cover scratch GLC/SLC. A C pointer API must treat address space 5 separately. Compiler spill traffic needs a separate policy decision. | ISA and source inspection |

Do not classify all scalar-buffer policy values as supported because Clang accepts them.
For example:

```text
aux=0:  s_buffer_load_dword ...     word0 = C0220102
aux=1:  s_buffer_load_dword ... glc word0 = C0230102
aux=2:  s_buffer_load_dword ...     word0 = C0220102
aux=16: s_buffer_load_dword ...     word0 = C0220102
```

The assembly printer can show modifiers that the encoder does not implement for SMEM. The assembler parser rejects invalid SMEM cache policies. Add diagnostics before promising a common wrapper contract.

### Existing C interface example

These calls work now. `rsrc` has type `__amdgpu_buffer_rsrc_t`.
`byte_offset` selects the per-lane byte address.

```c
unsigned x = __builtin_amdgcn_raw_buffer_load_b32(
    rsrc, byte_offset, 0, MI210_CP_GLC | MI210_CP_SLC);

__builtin_amdgcn_raw_buffer_store_b32(
    x, rsrc, byte_offset, 0, MI210_CP_SLC);
```

The policy must be a compile-time constant. A runtime policy requires separate constant-policy paths, selected by a branch or specialization.

The existing `__builtin_amdgcn_av_load_b128` and `__builtin_amdgcn_av_store_b128` select available/visible memory operations by scope. The gfx90a load-visible lowering can set GLC. These are memory-model operations, not independent cache-bit interfaces. Do not use them as general cache hints. See `BuiltinsAMDGPU.td:321-330` and the available/visible tables in `llvm/docs/AMDGPUUsage.rst`.

## 3. Interface options

All new names and pragma syntax in this section are proposals.

### A. Add a policy argument to application macros or wrappers

Example API:

```c
x = MI210_BUFFER_LOAD_CP(rsrc, offset, MI210_CP_SLC);
MI210_BUFFER_STORE_CP(rsrc, offset, x, MI210_CP_GLC);
```

Map the new argument to the existing builtin `aux` argument. Add `_CP` forms and keep old names as wrappers with policy zero. C has no default function arguments. C++ templates can provide a default and preserve the immediate operand.

**Advantages:** Smallest change. No compiler rebuild for existing buffer or LDS paths. Per-access control. Easy migration. Existing IR and scheduling remain available.

**Disadvantages:** Does not add independent control to `*p` or `p[i]`. Buffer wrappers need valid descriptors and correct bounds/address rules. Type conversion and single evaluation need care. A normal C function parameter does not satisfy an immediate-argument builtin, even if callers usually pass a constant.

**Use:** First step for existing low-level kernels. Do not silently turn ordinary pointer accesses into descriptor accesses.

### B. Add pointer load/store builtins and LLVM intrinsics

Example API:

```c
x = __builtin_amdgcn_load_cache(p, MI210_CP_SLC);
__builtin_amdgcn_store_cache(x, p, MI210_CP_GLC);
```

Start with explicit width-specific forms if generic type checking makes the first patch too large. Provide typed wrappers above them. Use an immediate policy operand on the IR intrinsic.

**Advantages:** Best interface for exact control of retained pointer accesses. The policy remains an IR operand. Alias analysis can still use the real pointer. No buffer descriptor is required. C and HIP can share the lowering.

**Disadvantages:** Requires frontend and backend work. Must define types, alignment, address spaces, volatility, and both instruction-selection paths. Generic intrinsics cannot reuse a buffer descriptor operand without changing address semantics.

**Use:** Recommended compiler extension.

### C. Add a scoped pragma for ordinary accesses

Proposed syntax:

```c
#pragma clang amdgpu cache_policy push
#pragma clang amdgpu cache_policy(load = slc, store = glc)
/* Ordinary accesses in this lexical scope. */
#pragma clang amdgpu cache_policy pop
```

Define whether this is an exact request or a hint before implementation.
For exact requests, lower each eligible source access through the explicit operations from option B. For hints, use option D.

**Advantages:** Keeps normal C expressions. Applies to loops with many accesses. Can give loads and stores different defaults.

**Disadvantages:** Larger frontend change. Requires parser state and AST persistence. Must define templates, PCH/modules, nested scopes, lambdas, and inlining. A policy on the current CodeGen state alone is unsafe. It may affect local variables, descriptor reads, or hidden accesses unless the rules exclude them.

**Use:** Add after option B. Limit the first version to explicit global-memory accesses. Exclude compiler spills, ABI traffic, atomics, and memory-library expansions until their rules exist. A pragma around a call must not silently change accesses in the callee.

### D. Add advisory metadata on ordinary LLVM loads/stores

This revision already has `!mem.cache_hint`. It is a possible transport for target-specific keys.
SelectionDAG carries it in `MachineMemOperand`. GlobalISel ordinary loads/stores do not yet populate that field. AMDGPU has no consumer found in this investigation.

**Advantages:** Reuses metadata infrastructure. Fits a pragma that promises only a hint. Keeps ordinary loads/stores available to optimizers.

**Disadvantages:** Unequal hints can be discarded during IR combination. Existing DAG merge checks do not fully compare this field. GlobalISel needs propagation. The target MMO flag slots are already assigned. This route does not currently give exact-bit preservation.

**Use:** Optional hint mode. Do not repurpose `!nontemporal` as a numeric GLC/SLC bitmask. Its current gfx90a meaning selects both bits together.

### E. Add pointer, variable, or function attributes

A function attribute can define a policy default. A pointer or variable attribute can describe a preferred access policy.

**Advantages:** Less source text than per-access builtins. Useful for a function-wide streaming default.

**Disadvantages:** A declaration is not a memory operation. Aliases and pointer casts complicate propagation. A pointer parameter attribute can be confused with a property of the pointee. Function cloning and inlining need explicit rules. Cannot replace per-access overrides when one pointer needs two policies.

**Use:** Convenience defaults only. Lower them through option B or D. Do not implement policy as a new address space solely to carry cache hints.

### F. Use inline assembly wrappers

Insert `glc`, `slc`, or supported `scc` modifiers into a selected opcode.

**Advantages:** Immediate access to a specific instruction without a compiler rebuild. Useful as a reference for encoding and later hardware tests.

**Disadvantages:** Must model memory effects, registers, address form, waits, and clobbers correctly. Weak optimizer visibility. Separate forms for widths and instruction families. `asm volatile` alone does not model all memory effects or provide a fence.

**Use:** Temporary low-level method and validation reference. Not the preferred public C interface.

### G. Add a target compiler flag

A flag could give all eligible accesses one default policy.

**Advantages:** Small application change. Useful for controlled whole-kernel comparisons.

**Disadvantages:** Too broad for mixed hot and streaming data. Must exclude spills and ABI traffic. Needs per-access overrides and the same backend checks. A late blanket bit rewrite can break atomic return selection.

**Use:** Optional diagnostic or experiment interface. Not the main implementation.

## 4. Recommended implementation sequence

### Phase 1: Existing interfaces and validation

1. Add named gfx90a policy constants to a small application header.
2. Pass the constants through existing buffer, image, and LDS wrappers.
3. Keep old wrapper behavior unchanged with policy zero.
4. Validate by target, opcode family, and operation kind.
5. Reject unsupported bits instead of masking them away.
6. Reject invalid SMEM combinations before object emission.
7. Keep the local AS8 direct-to-LDS prototype separate. Its current contract requires auxiliary flags to be zero.

Frontend validation belongs in `clang/lib/Sema/SemaAMDGPU.cpp`.
Do not use `ALL_pregfx12` as a gfx90a validity mask.
Audit the actual selected family, including uniform scalar lowering and divergent fallback.
A scalar-buffer API must not promise SLC merely because a divergent offset can select VMEM.

### Phase 2: Explicit global and flat pointer operations

Proposed IR shape:

```text
T llvm.amdgcn.load.cache(ptr, i32 immediate_policy)
void llvm.amdgcn.store.cache(T value, ptr, i32 immediate_policy)
```

These names are not current intrinsics. Use pointer type overloading or distinct forms for global and flat pointers. Preserve alignment with parameter attributes or an explicit checked contract. Specify non-volatile behavior for the first forms. Reject volatile pointees initially, or add distinct volatile operations with real IR volatility semantics. Do not remove volatility by a hidden cast.

Start with global address space 1. Add flat address space 0 with explicit segment rules. A flat pointer can address LDS or private memory. Its cache policy applies only to the memory path that has the relevant cache. Reject an LDS-specific pointer policy instead of claiming an LDS cache effect.

Add private address space 5 support as a separate step. This does not automatically control register spills. Treat scalar loads and stores as separate operations where hardware supports them. Never invent SMEM SLC support.

Required changes:

| Area | Files and work |
|---|---|
| Builtin declarations and docs | `clang/include/clang/Basic/BuiltinsAMDGPU.td`, `BuiltinsAMDGPUDocs.td` |
| Type and constant checks | `clang/lib/Sema/SemaAMDGPU.cpp`; add diagnostics in `DiagnosticSemaKinds.td` |
| C/HIP to IR | `clang/lib/CodeGen/TargetBuiltins/AMDGPU.cpp` |
| Intrinsic contract | `llvm/include/llvm/IR/IntrinsicsAMDGPU.td`; declare immediate policy and correct read/write effects |
| SelectionDAG | `SIISelLowering.cpp`, `SIISelLowering.h`, selection nodes/patterns, and `FLATInstructions.td` |
| GlobalISel | `AMDGPULegalizerInfo.cpp` and `AMDGPUInstructionSelector.cpp` |
| Final policy handling | `SIMemoryLegalizer.cpp`; preserve required cache bits and waits |
| Load/store combination | `SILoadStoreOptimizer.cpp` and relevant DAG/IR transforms |

Use `nocapture`, pointer read/write attributes, and memory effects that match the operation. Do not mark memory accesses as pure arithmetic operations. Keep the immediate policy on target operations until instruction selection. Do not replace the intrinsic early with an unannotated ordinary load/store.

Prevent uniform-load scalarization when it would lose VMEM policy fields. A uniform GLOBAL load remains valid. No new MC encoding is required for GLC/SLC on families that already encode them.

Define exact control this way: every retained access must use the requested legal policy. This does not require an unused non-volatile load to execute. Normal dead-code removal and legal motion remain possible. Users who need observable access events need a separate volatile contract.

Splitting a wide operation must copy its policy to every part. Combining operations requires compatible policy, alignment, volatility, and ordering. Do not merge unequal policies. The existing machine-level `cpol` comparison is useful but does not protect earlier stages.

### Phase 3: Atomic operations

Keep GLC under compiler control for RMW return selection. Reject it as a user cache switch. Separate returning and non-returning API contracts if exact return-form selection is required.

For existing low-level buffer atomics, reuse the auxiliary policy operand. For ordinary C/HIP atomics, any new cache interface must retain the memory order and synchronization scope. Replacing an ordered atomic with a raw low-level intrinsic is not a valid implementation.

Audit SLC and SCC by atomic opcode. Preserve all waits and cache actions required by the memory model. Distinguish atomic loads/stores from atomic RMW operations. The latter use GLC for a returned value.

### Phase 4: Optional pragma or attribute

Implement lexical state in the parser and Sema. Store the chosen policy in the AST before CodeGen. Serialize it for PCH/modules. Specify policy at the access definition site, not at an arbitrary inlined call site.

Use `clang/lib/Parse/ParsePragma.cpp` and the existing scoped pragma machinery as starting points. Add Sema, AST, serialization, and CodeGen support. For hint mode, add GlobalISel `MemCacheHint` propagation and an AMDGPU consumer. For exact mode, lower through phase 2 operations.

Do not change the existing volatile/non-temporal precedence by accident. Current gfx90a volatile handling returns before the non-temporal branch. Diagnose exact requests that conflict with required memory behavior. Do not clear required bits to satisfy a cache preference.

## 5. Acceptance tests

- Compile C, C++, OpenCL, and HIP device tests without a GPU runtime dependency.
- Test policy zero, each legal bit, and each legal combination by instruction family.
- Reject nonconstant policy values and unsupported target/opcode combinations.
- Test unsupported DLC, invalid SMEM SLC/SCC, and atomic GLC misuse.
- Test scalar and vector types, alignment, sub-dword accesses, and wide splitting.
- Test uniform and divergent addresses. Check that policy survives scalarization decisions.
- Test global, flat, private, and LDS address-space diagnostics separately.
- Run SelectionDAG and GlobalISel. Disable GlobalISel fallback in its tests.
- Test optimization levels, LTO, cloning, dead-code removal, and load/store merging.
- Test used and unused atomic results, memory orders, and scopes.
- Test volatility and conflicts with non-temporal defaults.
- For pragmas, test nested push/pop, templates, inlining, PCH/modules, and hidden accesses.
- Check final encoded instruction words. Printed assembly modifiers are insufficient.
- Run separate GPU correctness/cache-effect tests before making hardware performance claims.

The current probe is a baseline evidence tool. It intentionally records the current SMEM defect. Update that expected behavior when diagnostics are added. It is not a substitute for the future regression tests above.

## 6. Source evidence map

Line numbers refer to the source revision in the scope section.

| Evidence | Source location |
|---|---|
| Existing raw-buffer C policy arguments | `clang/include/clang/Basic/BuiltinsAMDGPU.td:250-280` |
| Existing scalar-buffer and LDS builtins | `BuiltinsAMDGPU.td:291-314,442-447` |
| Existing image C builtins | `BuiltinsAMDGPU.td:1302` onward |
| Existing C buffer lowering | `clang/lib/CodeGen/TargetBuiltins/AMDGPU.cpp:2130-2242` |
| Image policy argument forwarding | `TargetBuiltins/AMDGPU.cpp:335-380` |
| Buffer/typed-buffer policy IR | `llvm/include/llvm/IR/IntrinsicsAMDGPU.td:1568-2186` |
| LDS IR and local prototype restrictions | `IntrinsicsAMDGPU.td:2905-2977` |
| Policy constants | `llvm/lib/Target/AMDGPU/SIDefines.h:593-659` |
| Buffer and typed-buffer encoded fields | `BUFInstructions.td:3400-3437,3669-3703` |
| GLOBAL/FLAT SCC field | `FLATInstructions.td:2758-2782` |
| SMEM GLC field | `SMInstructions.td:532-557` |
| Non-temporal and volatile policy | `SIMemoryLegalizer.cpp:1190-1240` |
| Atomic GLC restriction | `SIMemoryLegalizer.cpp:1153-1165` |
| Existing cache-hint metadata extraction | `llvm/lib/CodeGen/CodeGenCommonISel.cpp:31-45` |
| Cache-hint metadata verification | `llvm/lib/IR/Verifier.cpp:5841-5922` |
| Unequal hints can be dropped | `llvm/lib/Transforms/Utils/Local.cpp:3389-3393` |
| GlobalISel ordinary load/store propagation gap | `llvm/lib/CodeGen/GlobalISel/IRTranslator.cpp:2135-2228` |
| Existing machine policy mismatch check | `SILoadStoreOptimizer.cpp:1155` |

Existing test starting points include `memory-legalizer-flat-nontemporal.ll`, `llvm.amdgcn.raw.buffer.load.ll`, `llvm.amdgcn.image.atomic.dim.gfx90a.ll`, and `llvm.amdgcn.global.load.lds.base-invalid.ll` under `llvm/test/CodeGen/AMDGPU/`.

## 7. Reproduce the baseline

Run from this LLVM repository:

```bash
source ~/scratch/env.sh cache-policy-plan
python3 llvm/utils/amdgpu-cache-policy-probe.py \
  --bin ~/mi210_work/compiler/bin \
  --scratch ~/scratch/cache-policy-plan/reproduce
```

The script generates C in scratch. It invokes Clang with `--target=amdgcn-amd-amdhsa -mcpu=gfx90a -nogpulib -O2`. It checks object words with `llvm-objdump -d --mcpu=gfx90a`. Each subprocess has an explicit 120-second timeout.

The final lines must report 56 passing encoded-instruction checks and the known SMEM defect. Scratch output is disposable. The source, expected results, and reproduction command are retained here and in the probe.

No new compiler implementation or GPU cache-effect result is claimed.
