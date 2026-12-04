# Added functions and features

All entries target `gfx90a` (AMD CDNA2, Instinct MI210).
`GLOBAL` = `__attribute__((address_space(1)))`, `LDS` = `__attribute__((address_space(3)))`.

## 1. Direct global-to-LDS load functions

| Function | C signature | Accepted sizes | Emits | Support |
|---|---|---|---|---|
| `__builtin_amdgcn_global_load_lds` | `void (GLOBAL void *g, LDS void *lds, const unsigned size, const int offset, const unsigned aux)` | 1, 2, 4 upstream; 8, 12, 16 added here | `global_load_{ubyte,ushort,dword,dwordx2,dwordx3,dwordx4} ... lds` | gfx90a |
| `__builtin_amdgcn_global_load_lds_base` (new) | `void (GLOBAL void *base, unsigned byte_offset, LDS void *lds_base, const unsigned size, const unsigned aux)` | 4, 8, 12, 16 | `global_load_dword{,x2,x3,x4} v2, s[4:5] [glc] [slc] lds` | gfx90a only, other targets: `explicit global-to-LDS base contract requires gfx90a` |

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

Names: `__builtin_amdgcn_global_{load,store}_cache_b{8,16,32,64,96,128}`.

Allowed policy: `L1=* L2=*`, written through
`__AMDCACHE(<L1 token>, <L2 token>)`. Section 4 lists the macro.

| Rule | Behavior |
|---|---|
| Target | gfx90a only; other targets: `global cache b32 builtin requires gfx90a` |
| Language | C, C++, HIP device code; no header include |
| Memory | global memory; a generic pointer is accepted, the caller must guarantee global memory |
| `const` | loads accept `const`, stores reject it: `global cache b32 builtin rejects const store pointees` |
| `volatile`, atomic | rejected: `global cache b32 builtin rejects volatile and atomic pointees` |
| Ordering | no fence, no ordering, no fresh-value guarantee |

The three diagnostics print `b32` for every width; the check is shared.

```c
void copy32(GLOBAL const unsigned *p, GLOBAL unsigned *q) {
  unsigned x = __builtin_amdgcn_global_load_cache_b32(p, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b32(q, x, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
```

### Measured policy cost on MI210

Measured on this card with this compiler: 104 CU, L1 vector cache 16 KB per CU,
L2 8 MB, HBM2e. Each kernel re-reads one private slice many times, so the slice
size selects the cache level in service. Every number is read bandwidth in GB/s,
mean of 3 repeats. Repeat spread stays under 5 % on every point, median 0.67 %.
Harness: `llvm/utils/mi210-cache-policy-ladder/`.

| Bytes per CU | Wavefronts per CU | `L1_NORMAL L2_NORMAL` | `L1_NO_REUSE` | `L2_STREAM` | Level in service |
|---|---|---:|---:|---:|---|
| 8 KB | 4 | 4492 | 2983 | 4492 | inside L1 |
| 16 KB | 4 | 4712 | 3118 | 4728 | L1 full |
| 16 KB | 8 | 7871 | 4373 | 7871 | L1 full |
| 32 KB | 8 | 3819 | 3803 | 3815 | L1 overflow, L2 |
| 32 KB | 16 | 4568 | 4564 | 4570 | L2 |
| 512 KB | 16 | 3939 | 4018 | 3119 | partial L2 hits |
| 1 MB | 16 | 2488 | 2445 | 1732 | mostly L2 misses |
| 4 MB | 16 | 971 | 972 | 944 | HBM |

Three rules follow.

1. `L1_NO_REUSE` removes the L1 hit across wavefronts. On data that fits L1 the
   cost is 33.6 % at 4 wavefronts per CU and 44.4 % at 8. At 16 KB per CU the
   default policy reaches 7871 GB/s and `L1_NO_REUSE` reaches 4373 GB/s.
2. The L1 gain ends at 16 KB per CU. At 32 KB per CU both policies agree within
   0.4 %. That is the L1 capacity, measured.
3. `L2_STREAM` removes partial L2 hits. The cost grows with occupancy:
   −5.4 % at 4 wavefronts per CU (1 MB per CU), −12.2 % at 8 (512 KB), −20.8 %
   and −30.4 % at 16 (512 KB and 1 MB). `L1_NO_REUSE` adds nothing to that loss.

Measured benefit: none. The test read one reused set next to a much larger
read-once stream, and it read the two sets in both orders. The policy of the
read-once stream changed the reused-set rate by less than 1 % in 8 of 10 shapes.
The other two shapes gave 2.6 % and 3.2 %. Those two deviations are repeatable,
not scatter: the sign follows the read order, not the policy. No shape in this
study ran faster because a read-once stream carried `L1_NO_REUSE` or
`L2_STREAM`.

| Data pattern | Policy |
|---|---|
| read once per kernel | default is safe; no measured benefit exists, all four policies sit within 3.1 % at 4 MB per CU |
| read more than once | never set `L1_NO_REUSE` or `L2_STREAM`: measured cost 33 % to 44 % at L1 size, 5 % to 30 % at L2 size |

Evidence class.

- Measured here: the table, the ratios, the read-once result. The mix result uses
  3 repeats with the stream read after the reuse set, and 2 repeats with the
  stream read first. Raw CSV, archived with the sources that produced it:
  `~/evidence/compiler/cache-ladder-raw-2026-12-05/`. Two independent verifier
  reports: `~/evidence/compiler/cache-ladder-number-check-2026-12-05.md` and
  `~/evidence/compiler/cache-ladder-isa-provenance-2026-12-05.md`.
- Decode-confirmed: every emitted load carries its intended bits. 184 loads
  across 16 kernels; a policy load differs from the policy-0 form only in bit 16
  (`glc`) and bit 17 (`slc`).
- ISA-confirmed, `~/docs-hw/mi200-isa.md`. With `GLC=1` a load "misses the GPU L1
  and reads from L2" (§9.1.10), and reads do not persist in L1 across
  wavefronts (§9.1.2 field table). One wavefront still coalesces: the first lane
  pulls the line and the other lanes read from it (§9.1.10, stated for a 1-byte
  read of a 64 B-aligned address). `SLC=1` "sets streaming mode in the L2 cache",
  for non-temporal accesses (§9.1.2). The ISA gives no numeric L2 replacement
  rule, and it does not document `SLC=1` with `GLC=0`.
- Not measured: hit-rate counters, store policy behaviour, and any end-to-end
  kernel. The HBM line above (971 GB/s at 4 MB per CU) sits at 64 % of the
  1506 GB/s anchor in `~/experiments/mi210_facts.md`. This study did not measure
  why. The anchor is the cool thermal stratum; the hot stratum reads 1349 GB/s.
  Use the ratios, not the absolute rate.

## 3. Existing buffer and image builtins: gfx90a policy check

The policy argument of the existing buffer, image, and to-LDS builtins is now
checked on `gfx90a`. A bad bit is a compile error, for example
`gfx90a cache policy has unsupported bits for s_buffer_load_i32`. The check runs
only when the target cpu is `gfx90a`.

Policy notation. `__AMDCACHE(L1, L2)` sets `L1_NORMAL` (no bit) or
`L1_NO_REUSE` (`GLC`), and `L2_NORMAL` (no bit) or `L2_STREAM` (`SLC`). A `*`
below means either token. `+SWZ`, `+SCC`, `+VOL` are the raw bits 8, 16, and
`0x80000000`; they have no macro spelling and are added to the macro result.

| Family | Builtins | Allowed policy |
|---|---|---|
| MTBUF scalar | `s_buffer_load_i8`, `_u8`, `_i16`, `_u16`, `_i32`, `_f16`, `_f32`, and the `v2`, `v3`, `v4`, `v8`, `v16` forms — 23 names | `L1=NO_REUSE L2=NORMAL` |
| MUBUF raw | `raw_buffer_load_b{8,16,32,64,96,128}`, `raw_buffer_store_b{8,16,32,64,96,128}`, `raw_buffer_{load,store}_format_v4f{16,32}` — 16 names | `L1=* L2=* +SWZ +SCC +VOL` |
| MUBUF struct format | `struct_buffer_{load,store}_format_v4f{16,32}` — 4 names | `L1=* L2=* +SWZ +SCC +VOL` |
| MUBUF atomics | `raw_ptr_buffer_atomic_{add_i32,fadd_f32,fadd_f64,fadd_v2f16,fmin_f32,fmin_f64,fmax_f32,fmax_f64}` — 8 names | `L1=NORMAL L2=* +SWZ +SCC +VOL` |
| Buffer to LDS | `raw_ptr_buffer_load_lds`, `raw_ptr_buffer_load_async_lds`, `struct_ptr_buffer_load_lds`, `struct_ptr_buffer_load_async_lds` — 4 names | `L1=* L2=* +SWZ +SCC +VOL` |
| Generic to LDS | `load_to_lds`, `load_async_to_lds` | `L1=* L2=* +SCC +VOL`; `SWZ` only for an address-space 7 source; address space 9 is rejected |
| Direct to LDS | `global_load_lds`, `global_load_lds_base`, `global_load_async_lds` | `L1=* L2=* +SCC +VOL` |
| Image | 118 `image_*` builtins, except the 5 `image_bvh_*` forms | `L1=* L2=* +SCC +VOL` |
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

| Macro | Value | Bits |
|---|---:|---|
| `__AMDCACHE(L1_NORMAL, L2_NORMAL)` | 0 | none |
| `__AMDCACHE(L1_NO_REUSE, L2_NORMAL)` | 1 | `GLC` |
| `__AMDCACHE(L1_NORMAL, L2_STREAM)` | 2 | `SLC` |
| `__AMDCACHE(L1_NO_REUSE, L2_STREAM)` | 3 | `GLC` and `SLC` |

Predefined for C, C++, and HIP device code on gfx90a only.

## 5. First-read hazard repair

`SIInsertWaitcnts` repairs the first aliasing DS read after a direct write. It
tracks every DS read width and inserts the reread and move proven on MI210.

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

`AMDGPUAutoDirectLDS` rewrites proven staged LDS tiles into direct loads. All
three flags are hidden and off by default.

## 8. Documentation

| File | Topic |
|---|---|
| `llvm/docs/AMDGPUDirectLDSWaits.md` | counter model, first-read hazard, verified loops |
| `llvm/docs/AMDGPUDirectLDSProfitability.md` | cost model and measurements |
| `llvm/docs/AMDGPUCachePolicyB32.md` | b32 policy builtins |
| `llvm/docs/AMDGPUCachePolicyWidths.md` | all widths and alignment evidence |
| `llvm/docs/AMDGPUCachePolicyValidation.md` | validation rules |
| `undocumented.md` | MI210 instructions absent from the ISA manual |
