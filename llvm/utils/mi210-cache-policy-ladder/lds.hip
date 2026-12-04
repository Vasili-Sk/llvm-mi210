// MI210 LDS and direct-global-to-LDS probe: latency and bandwidth.
// Build with the staged gfx90a toolchain. Run only under ~/mi210_lock.
//
// Two spelling rules that decide whether any of this is real:
//   LDS storage  = __attribute__((shared)). static __attribute__((address_space(3)))
//                  is WRONG: clang emits an addrspace(1) global plus an
//                  addrspacecast and .group_segment_fixed_size stays 0.
//   LDS target of global_load_*_lds = wave-uniform. The ISA encodes it as
//                  LDS_BASE + M0 + instruction offset, so a per-lane LDS address
//                  cannot exist; the lane spread comes from the hardware.
//
// All kernels are 64 threads (one wavefront). LENB = 4096 LDS bytes per workgroup.
// Rate kernels move LENB bytes per pass per wavefront with four 16-byte operations.

#define KERNEL extern "C" __attribute__((reqntid(64))) __attribute__((global)) void
#define GLOBAL __attribute__((address_space(1)))
#define SHARED __attribute__((shared))
typedef unsigned uint4v __attribute__((ext_vector_type(4)));
// Pointer types into LDS. The address-space attribute must sit between the type and
// the star, otherwise clang mis-parses the cast.
#define VOIDP3 void __attribute__((address_space(3))) *
#define U8P3 unsigned char __attribute__((address_space(3))) *
#define U32P3 unsigned __attribute__((address_space(3))) *
#define U4P3 uint4v __attribute__((address_space(3))) *
#define BARRIER __builtin_amdgcn_s_barrier()

#define LENCH 1024u  // dwords = 4 KB
#define LENB 4096u   // bytes per pass per wavefront

SHARED static unsigned Chase[LENCH];
SHARED static unsigned char Tile[LENB];

// ---- latency -----------------------------------------------------------------

// Dependent ds_read_b32 chain. Table comes from global memory so the compiler cannot
// fold the chase into arithmetic.
KERNEL lat_lds_read(GLOBAL const unsigned *table, unsigned hops,
                    GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  table += 1ull * __builtin_amdgcn_workgroup_id_x() * LENCH;
  for (unsigned i = lane; i < LENCH; i += 64u)
    Chase[i] = table[i];
  BARRIER;
  unsigned idx = lane;
  for (unsigned h = 0; h < hops; ++h)
    idx = Chase[idx];
  if (idx == 0xdeadbeefu)
    out[0] = 1u;
}

// ds_write then a dependent ds_read of the same address, compiler barrier between.
KERNEL lat_lds_store_read(GLOBAL const unsigned *seed, unsigned hops,
                          GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  unsigned v = *seed;
  Chase[lane] = lane;
  BARRIER;
  unsigned idx = lane;
  for (unsigned h = 0; h < hops; ++h) {
    Chase[idx] = v + idx;
    asm volatile("" ::: "memory");
    idx = Chase[idx];
  }
  if (idx == 0xdeadbeefu)
    out[0] = 1u;
}

// Direct global-to-LDS fill, wait, then one dependent ds_read of what was filled.
// srcBlocks selects how many distinct LENB slices the source cycles through.
KERNEL lat_fill_read(GLOBAL unsigned char *src, unsigned passes, unsigned srcMask,
                     GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  src += 1ull * __builtin_amdgcn_workgroup_id_x() * (srcMask + 1u) * LENB;
  unsigned sum = 0;
  for (unsigned p = 0; p < passes; ++p) {
    GLOBAL unsigned char *s = src + (p & srcMask) * LENB;
    _Pragma("unroll")
    for (unsigned k = 0; k < 4u; ++k)
      __builtin_amdgcn_global_load_lds(s + k * 1024u + lane * 16u,
                                       (VOIDP3)(Tile + k * 1024u), 16, 0, 0);
    asm volatile("s_waitcnt vmcnt(0)" ::: "memory");
    sum += *(U32P3)(Tile + (3u * 64u + lane) * 16u);
  }
  if (sum == 0xdeadbeefu)
    out[0] = 1u;
}

// ---- LDS bandwidth -----------------------------------------------------------

// Independent ds_read_b128 stream: 4 reads of 16 bytes per lane per pass.
KERNEL bw_lds_read(unsigned passes, GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  BARRIER;
  unsigned sum = 0;
  for (unsigned p = 0; p < passes; ++p) {
    _Pragma("unroll")
    for (unsigned k = 0; k < 4u; ++k) {
      unsigned off = (k * 64u + lane) * 16u;
      sum += (*(U4P3)(Tile + off)).x;
    }
  }
  if (sum == 0xdeadbeefu)
    out[0] = 1u;
}

// Independent ds_write_b128 stream.
KERNEL bw_lds_write(unsigned passes, GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  uint4v v = {lane, lane + 1u, lane + 2u, lane + 3u};
  BARRIER;
  for (unsigned p = 0; p < passes; ++p) {
    _Pragma("unroll")
    for (unsigned k = 0; k < 4u; ++k) {
      unsigned off = (k * 64u + lane) * 16u;
      *(U4P3)(Tile + off) = v;
    }
    asm volatile("s_waitcnt lgkmcnt(0)" ::: "memory");
  }
  if (lane == 0xffffffffu)
    out[0] = 1u;
}

// ---- direct global-to-LDS versus the register path ---------------------------

// global_load_dwordx4 ... lds: 16 bytes per lane, wave-uniform LDS target.
#define DIRECT(NAME, AUX)                                                      \
  KERNEL NAME(GLOBAL unsigned char *src, unsigned passes, unsigned srcMask,     \
              GLOBAL unsigned long *out) {                                      \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                            \
    src += 1ull * __builtin_amdgcn_workgroup_id_x() * (srcMask + 1u) * LENB;     \
    for (unsigned p = 0; p < passes; ++p) {                                      \
      GLOBAL unsigned char *s = src + (p & srcMask) * LENB;                      \
      _Pragma("unroll")                                                          \
      for (unsigned k = 0; k < 4u; ++k)                                          \
        __builtin_amdgcn_global_load_lds(s + k * 1024u + lane * 16u,             \
                                         (VOIDP3)(Tile + k * 1024u), 16, 0,     \
                                         (AUX));                                 \
      asm volatile("s_waitcnt vmcnt(0)" ::: "memory");                            \
    }                                                                           \
    unsigned sum = 0;                                                            \
    for (unsigned i = lane * 4u; i < LENB; i += 256u)                            \
      sum += *(U32P3)(Tile + i);                                   \
    if (sum == 0xdeadbeefu)                                                      \
      out[0] = 1u;                                                               \
  }

DIRECT(bw_direct, 0)
DIRECT(bw_direct_glc, 1)
DIRECT(bw_direct_slc, 2)
DIRECT(bw_direct_both, 3)

// Register path: global_load_dwordx4 into registers, then ds_write_b128 into LDS.
KERNEL bw_reg(GLOBAL const unsigned char *src, unsigned passes, unsigned srcMask,
              GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  src += 1ull * __builtin_amdgcn_workgroup_id_x() * (srcMask + 1u) * LENB;
  for (unsigned p = 0; p < passes; ++p) {
    GLOBAL const unsigned char *s = src + (p & srcMask) * LENB;
    _Pragma("unroll")
    for (unsigned k = 0; k < 4u; ++k) {
      unsigned off = (k * 64u + lane) * 16u;
      *(U4P3)(Tile + off) = *(GLOBAL const uint4v *)(s + off);
    }
    asm volatile("s_waitcnt lgkmcnt(0)" ::: "memory");
  }
  unsigned sum = 0;
  for (unsigned i = lane * 4u; i < LENB; i += 256u)
    sum += *(U32P3)(Tile + i);
  if (sum == 0xdeadbeefu)
    out[0] = 1u;
}

// ---- correctness -------------------------------------------------------------

// Does the hardware space the lanes by the access size? Fill one 4 KB LDS tile with a
// wave-uniform LDS target and a per-lane global address, then copy the tile out and
// let the host compare. Exact means the lane stride equals the access size.
#define VERIFY(NAME, SZ, LANE_STRIDE)                                          \
  KERNEL NAME(GLOBAL unsigned char *src, GLOBAL unsigned char *dst) {           \
    uint4v zero = {0u, 0u, 0u, 0u};                                        \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                            \
    src += 1ull * __builtin_amdgcn_workgroup_id_x() * LENB;                      \
    dst += 1ull * __builtin_amdgcn_workgroup_id_x() * LENB;                      \
    _Pragma("unroll")                                                            \
    for (unsigned k = 0; k < 4u; ++k)                                            \
      __builtin_amdgcn_global_load_lds(src + k * 1024u + lane * (LANE_STRIDE),   \
                                       (VOIDP3)(Tile + k * 1024u), (SZ), 0, 0);  \
    asm volatile("s_waitcnt vmcnt(0)" ::: "memory");                             \
    _Pragma("unroll")                                                            \
    for (unsigned k = 0; k < 4u; ++k) {                                          \
      unsigned off = (k * 64u + lane) * 16u;                                     \
      *(uint4v *)(dst + off) = *(U4P3)(Tile + off);                 \
    }                                                                           \
  }

VERIFY(verify_direct16, 16, 16)
VERIFY(verify_direct8, 8, 8)
VERIFY(verify_direct4, 4, 4)

KERNEL verify_reg(GLOBAL const unsigned char *src, GLOBAL unsigned char *dst) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  src += 1ull * __builtin_amdgcn_workgroup_id_x() * LENB;
  dst += 1ull * __builtin_amdgcn_workgroup_id_x() * LENB;
  _Pragma("unroll")
  for (unsigned k = 0; k < 4u; ++k) {
    unsigned off = (k * 64u + lane) * 16u;
    *(U4P3)(Tile + off) = *(GLOBAL const uint4v *)(src + off);
  }
  asm volatile("s_waitcnt lgkmcnt(0)" ::: "memory");
  _Pragma("unroll")
  for (unsigned k = 0; k < 4u; ++k) {
    unsigned off = (k * 64u + lane) * 16u;
    *(uint4v *)(dst + off) = *(U4P3)(Tile + off);
  }
}

// LDS copy: reads feed writes, so nothing can be hoisted out of the loop. Moves LENB
// bytes read plus LENB bytes written per pass per wavefront.
KERNEL bw_lds_copy(unsigned passes, GLOBAL unsigned long *out) {
  unsigned lane = __builtin_amdgcn_workitem_id_x();
  BARRIER;
  for (unsigned p = 0; p < passes; ++p) {
    _Pragma("unroll")
    for (unsigned k = 0; k < 4u; ++k) {
      unsigned src = (k * 64u + lane) * 16u;          // first half
      unsigned dst = ((k * 64u + lane) * 16u) ^ 2048u;  // second half
      *(U4P3)(Tile + dst) = *(U4P3)(Tile + src);
    }
    asm volatile("s_waitcnt lgkmcnt(0)" ::: "memory");
  }
  if (lane == 0xffffffffu)
    out[0] = 1u;
}

// Where does one global_load_*_lds per lane actually land in LDS? One instruction,
// wave-uniform LDS target, per-lane global address, then dump the whole tile.
// The host reads the layout out of the pattern.
#define LAYOUT(NAME, SZ, CHUNK)                                                 \
  KERNEL NAME(GLOBAL unsigned char *src, GLOBAL unsigned char *dst) {           \
    uint4v zero = {0u, 0u, 0u, 0u};                                        \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                           \
    src += 1ull * __builtin_amdgcn_workgroup_id_x() * LENB;                      \
    dst += 1ull * __builtin_amdgcn_workgroup_id_x() * LENB;                      \
    for (unsigned o = lane * 16u; o < LENB; o += 1024u)                          \
      *(U4P3)(Tile + o) = zero;                                                 \
    BARRIER;                                                                    \
    __builtin_amdgcn_global_load_lds(src + lane * (CHUNK), (VOIDP3)Tile, (SZ),   \
                                     0, 0);                                     \
    asm volatile("s_waitcnt vmcnt(0)" ::: "memory");                             \
    for (unsigned o = lane * 16u; o < LENB; o += 1024u)                          \
      *(uint4v *)(dst + o) = *(U4P3)(Tile + o);                                 \
  }
LAYOUT(layout16, 16, 16)
LAYOUT(layout8, 8, 8)
LAYOUT(layout4, 4, 4)
