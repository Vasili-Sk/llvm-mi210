# Added features

All features target `gfx90a` (AMD CDNA2, Instinct MI210) only.
`GLOBAL` and `LDS` below mean `__attribute__((address_space(1)))` and
`__attribute__((address_space(3)))`.

## 1. Wide direct global-to-LDS loads

`global_load_dword{,x2,x3,x4} ... lds` move data from HBM into LDS with no VGPR
payload and no `ds_write`. Accepted sizes on `gfx90a`: 4, 8, 12, 16 bytes.

```c
void copy16(GLOBAL unsigned *g, LDS unsigned *lds) {
  __builtin_amdgcn_global_load_lds(g, lds, /*size=*/16, /*offset=*/0, /*aux=*/0);
}
```

Wide loads use a hardware LDS permutation: one lane does not receive one
contiguous block.

## 2. Explicit LDS base contract

One wave-uniform LDS base plus a per-lane global byte offset. Lowering runs
after scheduling.

```c
void tile(GLOBAL unsigned *base, unsigned byte_offset, LDS unsigned *lds_base) {
  __builtin_amdgcn_global_load_lds_base(base, byte_offset, lds_base,
                                        /*size=*/16, /*aux=*/0);
}
```

## 3. First-read hazard repair

The first aliasing DS read needs one more DS operation before its result is
consumed. `SIInsertWaitcnts` inserts the proven reread and move. It tracks every
DS read width.

```c
// The pass repairs the marked read in place, before its first use.
void first_read(GLOBAL unsigned *g, LDS unsigned *lds, GLOBAL unsigned *out) {
  __builtin_amdgcn_global_load_lds(g, lds, /*size=*/4, 0, 0);
  __builtin_amdgcn_s_barrier();
  *out = lds[0];
}
```

A returning LDS atomic after a direct write stops with a fatal error.

## 4. Hazard markers for hand-written assembly

```asm
.amdgpu_gfx90a_direct_lds_hazard automatic
.amdgpu_gfx90a_direct_lds_read v24   // dead scratch VGPR
ds_read_b32 v7, v8
// Emits: ds_read_b32 v24, v8 ; v_mov_b32_e32 v7, v24
```

`automatic` repairs in place. `manual` and `manual_no_warn` keep the deferred
analysis: a later DS operation can satisfy the rule, and `manual` warns when no
operation does.

## 5. Cache-policy load and store builtins

Exact `GLOBAL` cache policy at native widths: `b8`, `b16`, `b32`, `b64`, `b96`,
`b128`.

Where they work:

| Item | Rule |
|---|---|
| Target | `gfx90a` only; other GPUs are rejected at compile time |
| Triple form | `-mcpu=gfx90a` or the `amdgpu9.0a-amd-amdhsa` triple |
| Language | C, C++, and HIP device code; no header include is needed |
| Memory | global memory; a generic pointer is allowed and the caller must guarantee it points to global memory |
| Alignment | `b8` 1 byte, `b16` 2 bytes, `b32` to `b128` 4 bytes |
| Qualifiers | loads accept `const`, stores reject `const`; `volatile` and atomic pointees are rejected |
| Policy values | 0, `GLC` 1, `SLC` 2, `GLC\|SLC` 3 |
| Ordering | non-volatile and non-atomic; the policy gives no fence, ordering, or fresh-value guarantee |

```c
typedef unsigned u4 __attribute__((ext_vector_type(4)));

void copy32(GLOBAL const unsigned *p, GLOBAL unsigned *q) {
  unsigned x = __builtin_amdgcn_global_load_cache_b32(p, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b32(q, x, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}

void copy128(GLOBAL const u4 *p, GLOBAL u4 *q) {
  u4 v = __builtin_amdgcn_global_load_cache_b128(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b128(q, v, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
```

Unsupported policies and bad alignment are rejected at compile time.

## 6. `__AMDCACHE` policy macro

```c
#define STREAM  __AMDCACHE(L1_NO_REUSE, L2_STREAM)  // 3
#define DEFAULT __AMDCACHE(L1_NORMAL,   L2_NORMAL)  // 0
```

Tokens: `L1_NORMAL`, `L1_NO_REUSE`, `L2_NORMAL`, `L2_STREAM`. The macro is
defined for C, C++, and HIP device code on `gfx90a`.

## 7. Auto direct-LDS pass

`AMDGPUAutoDirectLDS` rewrites proven staged LDS tiles into direct loads.

```console
clang --target=amdgcn-amd-amdhsa -mcpu=gfx90a \
      -mllvm -amdgpu-direct-lds-cfg-v2-atomic kernel.c
```

| Flag | Effect |
|---|---|
| `-amdgpu-direct-lds-cfg-v2-diagnostic` | report candidates only |
| `-amdgpu-direct-lds-cfg-v2-atomic` | enable atomic lowering |
| `-amdgpu-direct-lds-cfg-v2-allow-unknown-cost` | allow a legal plan of unknown cost |

## 8. AS8 x4 prototype intrinsic

`llvm.amdgcn.gfx90a.as8.global.load.lds.x4` reads 16 bytes through the AS8
resource into LDS. It is a target-only intrinsic; it has no builtin.

## Documentation

| File | Topic |
|---|---|
| `llvm/docs/AMDGPUDirectLDSWaits.md` | counter model, first-read hazard, verified loops |
| `llvm/docs/AMDGPUDirectLDSProfitability.md` | cost model and measurements |
| `llvm/docs/AMDGPUCachePolicyB32.md` | b32 policy builtins |
| `llvm/docs/AMDGPUCachePolicyWidths.md` | all widths |
| `llvm/docs/AMDGPUCachePolicyValidation.md` | validation rules |
| `llvm/docs/AMDGPUAS8DirectLDSPrototype.md` | AS8 x4 prototype |
| `llvm/docs/AMDGPUAS8B1CPUIntegration.md` | AS8 B1 CPU path |
| `undocumented.md` | MI210 instructions absent from the ISA manual |
