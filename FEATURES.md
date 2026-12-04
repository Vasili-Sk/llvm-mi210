# Added functions and features

All entries target `gfx90a` (AMD CDNA2, Instinct MI210).
`GLOBAL` = `__attribute__((address_space(1)))`, `LDS` = `__attribute__((address_space(3)))`.
The "Emits" column is real output from the staged compiler.

## 1. Direct global-to-LDS load functions

| Function | C signature | Accepted sizes | Emits | Support |
|---|---|---|---|---|
| `__builtin_amdgcn_global_load_lds` | `void (GLOBAL void *g, LDS void *lds, const unsigned size, const int offset, const unsigned aux)` | gfx90a: 1, 2, 4, 8, 12, 16 | `global_load_ubyte`, `global_load_ushort`, `global_load_dword`, `global_load_dwordx2`, `global_load_dwordx3`, `global_load_dwordx4` with `lds` | gfx90a accepts the wide sizes here; sizes 8 and 16 are invalid on gfx940 family, 8 is invalid on gfx950 |
| `__builtin_amdgcn_global_load_lds_base` (new) | `void (GLOBAL void *base, unsigned byte_offset, LDS void *lds_base, const unsigned size, const unsigned aux)` | 4, 8, 12, 16 | `global_load_dword v2, s[4:5] lds`, `global_load_dwordx2 v2, s[4:5] glc lds`, `global_load_dwordx3 v2, s[4:5] slc lds`, `global_load_dwordx4 v2, s[4:5] glc slc lds` | gfx90a only; other targets: `explicit global-to-LDS base contract requires gfx90a` |

`aux` is the cache-policy bit set: 0 none, 1 `glc`, 2 `slc`, 3 both.
The base form takes one wave-uniform LDS base plus a per-lane global byte
offset. Hardware adds `lane_id * 4` to the LDS destination.

```c
void wide(GLOBAL unsigned *g, LDS unsigned *lds) {
  __builtin_amdgcn_global_load_lds(g, lds, /*size=*/16, 0, 0);
}
void tile(GLOBAL unsigned *base, unsigned byte_offset, LDS unsigned *lds_base) {
  __builtin_amdgcn_global_load_lds_base(base, byte_offset, lds_base, 16, 3);
}
```

## 2. Cache-policy load and store functions

Twelve new builtins. Load signature: `T (T *p, const unsigned policy)`. Store
signature: `void (T *p, T v, const unsigned policy)`.

| Width | Type `T` | Bytes | Pointer align | Load emits | Store emits |
|---|---|---:|---:|---|---|
| `b8` | `unsigned char` | 1 | 1 | `global_load_ubyte` | `global_store_byte` |
| `b16` | `unsigned short` | 2 | 2 | `global_load_ushort` | `global_store_short` |
| `b32` | `unsigned int` | 4 | 4 | `global_load_dword` | `global_store_dword` |
| `b64` | `unsigned int __attribute__((ext_vector_type(2)))` | 8 | 4 | `global_load_dwordx2` | `global_store_dwordx2` |
| `b96` | `unsigned int __attribute__((ext_vector_type(3)))` | 12 | 4 | `global_load_dwordx3` | `global_store_dwordx3` |
| `b128` | `unsigned int __attribute__((ext_vector_type(4)))` | 16 | 4 | `global_load_dwordx4` | `global_store_dwordx4` |

Names: `__builtin_amdgcn_global_load_cache_b8`, `__builtin_amdgcn_global_load_cache_b16`,
`__builtin_amdgcn_global_load_cache_b32`, `__builtin_amdgcn_global_load_cache_b64`,
`__builtin_amdgcn_global_load_cache_b96`, `__builtin_amdgcn_global_load_cache_b128`,
plus the same six with `store` instead of `load`.

Allowed policy argument, all four compile:
`__AMDCACHE(L1_NORMAL, L2_NORMAL)`,
`__AMDCACHE(L1_NO_REUSE, L2_NORMAL)`,
`__AMDCACHE(L1_NORMAL, L2_STREAM)`,
`__AMDCACHE(L1_NO_REUSE, L2_STREAM)`.
Section 4 lists the macro.

| Rule | Behavior |
|---|---|
| Target | gfx90a only; other targets: `global cache b32 builtin requires gfx90a` |
| Language | C, C++, HIP device code; no header include |
| Memory | global memory; a generic pointer is accepted, the caller must guarantee global memory |
| `const` | loads accept `const`, stores reject it: `global cache b32 builtin rejects const store pointees` |
| `volatile`, atomic | rejected: `global cache b32 builtin rejects volatile and atomic pointees` |
| Ordering | no fence, no ordering, no fresh-value guarantee |

Note: the three diagnostics above all name `b32`, whatever width the source
uses. The check is shared.

```c
void copy32(GLOBAL const unsigned *p, GLOBAL unsigned *q) {
  unsigned x = __builtin_amdgcn_global_load_cache_b32(p, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b32(q, x, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
```

## 3. Existing buffer and image builtins: gfx90a policy check

The policy argument of the existing buffer, image, and to-LDS builtins is now
checked on `gfx90a`. A bad bit is a compile error, for example
`gfx90a cache policy has unsupported bits for s_buffer_load_i32`. The check runs
only when the target cpu is `gfx90a`.

Policy bits: `GLC` 1, `SLC` 2, `SWZ` 8, `SCC` 16, volatile `0x80000000`.
The added macro covers only the `GLC` and `SLC` pair:

| Macro | Hardware bits |
|---|---|
| `__AMDCACHE(L1_NORMAL, L2_NORMAL)` | none |
| `__AMDCACHE(L1_NO_REUSE, L2_NORMAL)` | `GLC` |
| `__AMDCACHE(L1_NORMAL, L2_STREAM)` | `SLC` |
| `__AMDCACHE(L1_NO_REUSE, L2_STREAM)` | `GLC` + `SLC` |

`SWZ`, `SCC`, and the volatile bit have no macro spelling. Write them as raw
bits in the policy argument, alone or added to a macro result.

| Family | Builtins | Allowed policy |
|---|---|---|
| MTBUF scalar | `s_buffer_load_i8`, `_u8`, `_i16`, `_u16`, `_i32`, `_f16`, `_f32`, and the `v2`, `v3`, `v4`, `v8`, `v16` forms — 23 names | `__AMDCACHE(L1_NO_REUSE, L2_NORMAL)` only |
| MUBUF raw | `raw_buffer_load_b{8,16,32,64,96,128}`, `raw_buffer_store_b{8,16,32,64,96,128}`, `raw_buffer_{load,store}_format_v4f{16,32}` — 16 names | `L1_NORMAL` or `L1_NO_REUSE`, with `L2_NORMAL` or `L2_STREAM`; plus `SWZ` 8, `SCC` 16, volatile |
| MUBUF struct format | `struct_buffer_{load,store}_format_v4f{16,32}` — 4 names | `L1_NORMAL` or `L1_NO_REUSE`, with `L2_NORMAL` or `L2_STREAM`; plus `SWZ` 8, `SCC` 16, volatile |
| MUBUF atomics | `raw_ptr_buffer_atomic_{add_i32,fadd_f32,fadd_f64,fadd_v2f16,fmin_f32,fmin_f64,fmax_f32,fmax_f64}` — 8 names | `L1_NORMAL` required, `L1_NO_REUSE` rejected; `L2_NORMAL` or `L2_STREAM`; plus `SWZ` 8, `SCC` 16, volatile |
| Buffer to LDS | `raw_ptr_buffer_load_lds`, `raw_ptr_buffer_load_async_lds`, `struct_ptr_buffer_load_lds`, `struct_ptr_buffer_load_async_lds` — 4 names | any `L1_*` with any `L2_*`; plus `SWZ` 8, `SCC` 16, volatile |
| Generic to LDS | `load_to_lds`, `load_async_to_lds` | any `L1_*` with any `L2_*`; plus `SCC` 16 and volatile; `SWZ` 8 only for an address-space 7 source; address space 9 is rejected with `gfx90a load to LDS does not support address space 9` |
| Direct to LDS | `global_load_lds`, `global_load_lds_base`, `global_load_async_lds` | any `L1_*` with any `L2_*`; plus `SCC` 16 and volatile |
| Image | 118 `image_*` builtins, except the 5 `image_bvh_*` forms | any `L1_*` with any `L2_*`; plus `SCC` 16 and volatile |
| Any other builtin | not checked | — |

The policy argument must stay a constant expression. All names carry the
`__builtin_amdgcn_` prefix. Evidence: `clang/test/Sema/amdgpu-cache-policy-validation.c`.

```c
void ok(__amdgpu_buffer_rsrc_t r, __amdgpu_texture_t img) {
  __builtin_amdgcn_raw_buffer_load_b32(r, 0, 0, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
  __builtin_amdgcn_raw_buffer_store_b32(1, r, 0, 0, 0x80000000 | 16); // volatile + SCC
  __builtin_amdgcn_s_buffer_load_i32(r, 0, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
  (void)__builtin_amdgcn_image_load_2d_f32_i32(1, 0, 0, img, 0, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
}

void bad(__amdgpu_buffer_rsrc_t r) {
  // error: gfx90a cache policy has unsupported bits for raw_buffer_load_b32
  __builtin_amdgcn_raw_buffer_load_b32(r, 0, 0, 4);
  // error: MTBUF takes GLC only
  __builtin_amdgcn_s_buffer_load_i32(r, 0, __AMDCACHE(L1_NORMAL, L2_STREAM));
}
```

## 4. Preprocessor macros

| Macro | Value |
|---|---|
| `__AMDCACHE_L1_L1_NORMAL__` | 0 |
| `__AMDCACHE_L1_L1_NO_REUSE__` | 1 |
| `__AMDCACHE_L2_L2_NORMAL__` | 0 |
| `__AMDCACHE_L2_L2_STREAM__` | 2 |
| `__AMDCACHE(l1,l2)` | `(L1 bits \| L2 bits)` |

Defined for C, C++, and HIP device code on gfx90a only.

## 5. First-read hazard repair

`SIInsertWaitcnts` repairs the first aliasing DS read after a direct write. It
tracks every DS read width and inserts the executed-confirmed reread and move.

| Case | Result |
|---|---|
| `ds_read_b32`, `ds_read2_b32`, `ds_read_b64`, `ds_read_b128`, other pure DS reads | repaired |
| Partial or full destination overwrite before the repair | handled, saved value is not reused |
| Returning LDS atomic after a direct write | stops with a fatal error, by design |

```c
void first_read(GLOBAL unsigned *g, LDS unsigned *lds, GLOBAL unsigned *out) {
  __builtin_amdgcn_global_load_lds(g, lds, 4, 0, 0);
  __builtin_amdgcn_s_barrier();
  *out = lds[0];   // reread plus v_mov_b32_e32 inserted here
}
```

## 6. Assembler directives

| Directive | Argument | Effect |
|---|---|---|
| `.amdgpu_gfx90a_direct_lds_hazard` | `automatic`, `manual`, `manual_no_warn` | selects the repair policy |
| `.amdgpu_gfx90a_direct_lds_read` | one dead VGPR | marks the next DS read and names the scratch register |

```asm
.amdgpu_gfx90a_direct_lds_hazard automatic
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v7, v8
// Emits: ds_read_b32 v24, v8 ; v_mov_b32_e32 v7, v24
```

`automatic` repairs in place, right after the marked read. `manual` and
`manual_no_warn` keep the deferred analysis, where a later DS operation can
satisfy the rule and `manual` warns when nothing does.

## 7. Pass and flags

| Flag | Effect |
|---|---|
| `-mllvm -amdgpu-direct-lds-cfg-v2-diagnostic` | report candidates, change nothing |
| `-mllvm -amdgpu-direct-lds-cfg-v2-atomic` | enable atomic `cfg_v2` lowering |
| `-mllvm -amdgpu-direct-lds-cfg-v2-allow-unknown-cost` | allow a legal plan of unknown cost |

`AMDGPUAutoDirectLDS` rewrites proven staged LDS tiles into direct loads.

## 8. AS8 x4 prototype intrinsic

```llvm
call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(
    ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16,
    i32 %raw_offset, i32 0, i32 0, i32 0)
```

Target-only intrinsic, no builtin. Reads 16 bytes through the AS8 resource and
writes four dwords to the native gfx90a LDS layout.

## 9. Documentation

| File | Topic |
|---|---|
| `llvm/docs/AMDGPUDirectLDSWaits.md` | counter model, first-read hazard, verified loops |
| `llvm/docs/AMDGPUDirectLDSProfitability.md` | cost model and measurements |
| `llvm/docs/AMDGPUCachePolicyB32.md` | b32 policy builtins |
| `llvm/docs/AMDGPUCachePolicyWidths.md` | all widths and alignment evidence |
| `llvm/docs/AMDGPUCachePolicyValidation.md` | validation rules |
| `llvm/docs/AMDGPUAS8DirectLDSPrototype.md` | AS8 x4 prototype |
| `llvm/docs/AMDGPUAS8B1CPUIntegration.md` | AS8 B1 CPU path |
| `undocumented.md` | MI210 instructions absent from the ISA manual |
