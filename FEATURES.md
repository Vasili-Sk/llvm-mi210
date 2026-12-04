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

Measured on MI210. Harness: `llvm/utils/mi210-cache-policy-ladder/lds.hip` with
`lds_host.cpp` and `build-lds.sh`. Shader clock is pinned at 1700 MHz, so
cycles = ns x 1.7.

LDS destination layout, measured by filling LDS with per-lane tagged data and reading
the tile back. The LDS destination is one wave-uniform value; hardware scatters the
lanes. With `w` the dword offset from that base, `n` the lane and `j` the payload word
index: size 4 gives `w = n`, a linear and byte-exact image. Size 8 gives
`w = 16*(n>>3) + (n&7) + 8*j`. Size 12 and 16 give
`w = 16*(n>>2) + (n&3) + 4*bitswap2(j)` with `bitswap2(j) = ((j&1)<<1) | (j>>1)`, so a
lane's bytes are scattered over a 1024-byte wavefront footprint, not written
contiguously. A consumer that expects a linear image reads the wrong bytes:
279 552 of 425 984 differ. Read the same layout back, or use the base form with
lane-uniform data.

| Measurement, one wavefront per CU unless stated | Result |
|---|---|
| direct fill of 4096 bytes per pass, L2-resident source | 203.8 ns per pass, 346 cycles, 2763 GB/s chip-wide |
| direct fill, HBM-resident source | 543.4 ns per pass, 841 GB/s chip-wide |
| direct fill, HBM source, 4 wavefronts per CU | 1540 GB/s chip-wide |
| direct fill, HBM source, 8 wavefronts per CU | 1303 GB/s chip-wide |
| register path `global_load_dwordx4` then `ds_write_b128`, HBM, 4 wavefronts per CU | 1010 GB/s chip-wide |
| direct fill with `slc`, against no bits | +3 % |
| direct fill with `glc slc`, against no bits | +4 % |
| dependent `ds_read_b32` in LDS | 38.9 ns, 66 cycles |
| `ds_write_b32` then dependent `ds_read_b32`, same address | 45.7 ns, 78 cycles |
| LDS copy `ds_read_b128` to `ds_write_b128`, 8 wavefronts per CU | 73.9 GB/s per CU, 7688 GB/s chip-wide |

One wavefront per CU reaches 841 GB/s of the about 1500 GB/s this card delivers, so a
direct-to-LDS producer needs at least four wavefronts per CU. At four wavefronts the
direct path is 52 % faster than the register path and uses no vector registers for the
data. The LDS copy figure is a loop-structure result, not an LDS peak: every pass
carries an `s_waitcnt`, and 73.9 GB/s per CU is about a third of the 128 bytes per
CU-cycle LDS port.

Known limitation. A function that holds both a direct global-to-LDS load and a
sub-word LDS read (`ds_read_u8` or `ds_read_u16`) stops the compiler with
`gfx90a direct-LDS hazard repair cannot split the DS read destination`. A 32-bit or
wider LDS read is accepted.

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

Measured on MI210 with this compiler: 104 CU, 1.7 GHz, L1 vector cache 16 KB per CU,
L2 8 MB, HBM2e rated at 1.6 TB/s. Method: one workgroup owns a private slice of a
buffer and re-reads that slice inside one kernel launch, so the slice size selects
the cache level. Bandwidth is bytes read divided by kernel duration. Bytes come from
the `TCP_TOTAL_READ` counter, duration from the kernel dispatch window, so no launch
or synchronization time sits inside any number. The HBM rows also match
`TCC_EA_RDREQ`, which counts 64-byte fetches from memory: at 4 MB per CU it reports
2.006 GB of the 2.181 GB read, so those rows really are memory-bound. Harness:
`llvm/utils/mi210-cache-policy-ladder/`.

| Bytes per CU | Wavefronts per CU | `L1_NORMAL L2_NORMAL` in GB/s | `L1_NO_REUSE` in GB/s | `L2_STREAM` in GB/s | Level in service |
|---|---|---:|---:|---:|---|
| 8 KB | 4 | 6138 GB/s | 3497 GB/s | 6126 GB/s | inside L1 |
| 16 KB | 4 | 9891 GB/s | 3626 GB/s | 9899 GB/s | L1 full |
| 16 KB | 8 | 10190 GB/s | 4098 GB/s | 10215 GB/s | L1 full |
| 32 KB | 8 | 3531 GB/s | 3543 GB/s | 3539 GB/s | just past L1 |
| 32 KB | 16 | 4413 GB/s | 4502 GB/s | 4563 GB/s | just past L1 |
| 256 KB | 16 | 5074 GB/s | 5082 GB/s | 5036 GB/s | L2 |
| 512 KB | 16 | 4922 GB/s | 4918 GB/s | 3938 GB/s | L2 with hits |
| 1 MB | 16 | 3181 GB/s | 3156 GB/s | 2237 GB/s | mostly memory |
| 2 MB | 8 | 1370 GB/s | 1418 GB/s | 1298 GB/s | memory |
| 4 MB | 16 | 1333 GB/s | 1326 GB/s | 1258 GB/s | memory |

Three rules follow.

1. `L1_NO_REUSE` gives up the L1 hit. On data that fits L1 the cost is 63 % at 4
   wavefronts per CU (9891 GB/s down to 3626 GB/s) and 60 % at 8 wavefronts per CU
   (10190 GB/s down to 4098 GB/s).
2. The L1 gain ends at 16 KB per CU. At 32 KB per CU all three policies agree within
   2 %. That is the L1 capacity, measured.
3. `L2_STREAM` gives up partial L2 hits. The cost is −19.9 % at 512 KB per CU,
   −29.7 % at 1 MB per CU, and −5.6 % at 4 MB per CU, where L2 has nothing left to
   keep.

No shape in this measurement ran faster with the no-reuse bits. The largest apparent
gain is 2.0 % (4502 GB/s against 4413 GB/s at 32 KB per CU and 16 wavefronts per CU),
inside the run-to-run scatter. Marking a read-once stream therefore buys nothing
measurable on this card, while the same bits on reused data cost a large part of the
bandwidth.

| Data pattern | Policy |
|---|---|
| read once per kernel | default is safe; no measured benefit for `L1_NO_REUSE` or `L2_STREAM` |
| read more than once | never set `L1_NO_REUSE` or `L2_STREAM`: measured cost 60 % to 63 % at L1 size, 20 % to 30 % at L2 size |

Read bandwidth is set by bytes in flight before anything else. A loop that keeps only
two loads in flight per lane reaches 963 GB/s from memory; the same loop with eight
independent loads reaches 1310 GB/s to 1342 GB/s.

The memory rate also needs a long window. The ladder reads 1333 GB/s inside its
1.6 ms to 2.2 ms window, and every launch carries about 194 microseconds of fixed
cost. The same shape, measured with more passes inside one launch:

| Passes per launch | 1 | 2 | 4 | 8 | 16 | 32 | 64 | 128 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Rate | 975 GB/s | 1113 GB/s | 1287 GB/s | 1429 GB/s | 1531 GB/s | 1619 GB/s | 1646 GB/s | 1684 GB/s |

That is a window effect, not heat. Temperature was read in the same process, before
and after every timed launch:

| Case | Memory temp | HBM temps | Rate |
|---|---|---|---|
| one pass after 90 s idle | 42 C to 43 C | 40 C to 43 C | 956 GB/s to 974 GB/s |
| 8 launches back to back, 20 s | 43 C to 46 C | 44 C to 46 C | 1422 GB/s to 1427 GB/s |
| 3 launches of 33 s each | 43 C to 54 C | 41 C to 46 C | 1655 GB/s to 1687 GB/s |

The card stays in its cool band. Plan with about 1500 GB/s for a memory read stream:
the sustained long-window rate is 1.42 TB/s to 1.69 TB/s against a 1.6 TB/s nominal
rating, and a single short pass pays about 194 microseconds before it reaches any of
that rate.

Measured latency of each level. Dependent pointer chase: every hop uses the address the
previous load returned, one wavefront per CU, so nothing hides the time. One round is
that load plus the address rebuild, about 6 VALU instructions, roughly 4 ns to 5 ns, so
7 to 9 cycles, of the total. The chain footprint selects the level. The shader clock is
pinned at 1700 MHz on this card, so cycles = ns x 1.7. Harness:
`llvm/utils/mi210-cache-policy-ladder/lat.hip`.

| Chain footprint per CU | `L1_NORMAL L2_NORMAL` | `L1_NO_REUSE` | `L2_STREAM` | Level |
|---|---:|---:|---:|---|
| 2 KB | 93.6 ns, 159 cycles | 171.3 ns, 291 cycles | 93.6 ns, 159 cycles | L1 |
| 16 KB | 95.3 ns, 162 cycles | 172.0 ns, 292 cycles | 95.3 ns, 162 cycles | L1 full |
| 64 KB | 218.5 ns, 371 cycles | 218.8 ns, 372 cycles | 189.0 ns, 321 cycles | L2 |
| 256 KB, 26 MB total | 338.9 ns, 576 cycles | 339.1 ns, 576 cycles | 297.6 ns, 506 cycles | memory |
| 1 MB, 104 MB total | 338.8 ns, 576 cycles | 339.1 ns, 576 cycles | 332.3 ns, 565 cycles | memory |

- L1 round: about 94 ns, about 160 cycles. L2 round: 190 ns to 219 ns, 321 to 372
  cycles. Memory round: 337 ns to 356 ns, 573 to 605 cycles.
- A memory read costs about 6 times an L1 read.
- `L1_NO_REUSE` on L1-resident data turns a 95 ns round into a 172 ns round, which is
  the L2 number. That is the mechanism behind the bandwidth cost above.
- `L2_STREAM` shortens the L2 round here, 189.0 ns against 218.5 ns, while it costs
  bandwidth on re-read data. Latency and bandwidth do not move together.

Latency is not what limits a bandwidth kernel; overlap is. With 8 independent chains
per lane the cost per issued load falls to 18.5 ns, 31 cycles, from L1, 45 ns, 77
cycles, from L2, and 54 ns, 92 cycles, from memory, at one wavefront per CU. At 8
wavefronts per CU the same measurements are 79 ns to 94 ns, 134 to 160 cycles, because
the wavefronts share the CU. A kernel needs about 8 loads in flight per lane to pay for
memory latency.

What the policy bits mean on gfx90a. `L1_NO_REUSE` sets `GLC` on the load: the load
misses L1 and fetches from L2, and the line does not persist in L1 across wavefronts.
Inside one wavefront the first lane still pulls the line and the other lanes hit it,
so coalescing inside a wavefront is unchanged. `L2_STREAM` sets `SLC`: L2 streaming
mode for non-temporal accesses. No numeric L2 replacement rule is defined, and
`SLC` without `GLC` is not a documented combination, so treat `L2_STREAM` alone as
measured behaviour and not as documented behaviour.

Not measured: per-level hit-rate counters, store policy behaviour, and any end-to-end
kernel.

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
