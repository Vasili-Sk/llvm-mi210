// MI210 cache-level read-bandwidth ladder, v2 loop shape.
// Built by build_ladder2.sh with the staged gfx90a toolchain. Run only under ~/mi210_lock.
//
// Same instrument as cache-ladder/ladder.hip: one block owns one private slice of
// the buffer and re-reads that slice `iters` times, so the repeat loop lives inside
// one launch and the kernel window carries no dispatch cost. Policy stays a
// compile-time constant, one kernel per policy.
//
// v2 change: 8 / 4 / 2 independent loads in flight per lane per pass (p{i}i8,
// p{i}i4, p{i}i2), 32-bit split accumulators, and one pointer induction variable
// that the ILP loads share through immediate offsets. The old shape kept only 2
// loads in flight and rebuilt a 64-bit address per load.
// The host picks the largest ILP whose span (64 lanes x ILP x 16 B) divides the slice.
//
// The empty asm with a "memory" clobber stops LLVM from hoisting the loads out of
// the repeat loop.

#define KERNEL extern "C" __attribute__((global))
#define GLOBAL __attribute__((address_space(1)))

typedef unsigned uint4v __attribute__((ext_vector_type(4)));

#define LADDER(NAME, ILP, POL)                                                   \
  KERNEL __attribute__((reqntid(64))) void NAME(                                 \
      GLOBAL const unsigned *buf, unsigned units, unsigned iters,                 \
      GLOBAL unsigned *out) {                                                     \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                             \
    unsigned base = __builtin_amdgcn_workgroup_id_x() * units;                    \
    GLOBAL const unsigned *p0 = buf + base + 4u * lane;                           \
    GLOBAL const unsigned *end = buf + base + 4u * units;                         \
    unsigned acc[ILP];                                                            \
    _Pragma("unroll")                                                             \
    for (unsigned k = 0; k < (ILP); ++k) acc[k] = 0u;                             \
    for (unsigned it = 0; it < iters; ++it) {                                     \
      for (GLOBAL const unsigned *q = p0; q < end; q += 64u * (ILP) * 4u) {       \
        uint4v v[ILP];                                                            \
        _Pragma("unroll")                                                         \
        for (unsigned k = 0; k < (ILP); ++k)                                      \
          v[k] = __builtin_amdgcn_global_load_cache_b128(q + 4u * 64u * k, POL);  \
        _Pragma("unroll")                                                         \
        for (unsigned k = 0; k < (ILP); ++k)                                      \
          acc[k] += v[k].x + v[k].y + v[k].z + v[k].w;                             \
      }                                                                           \
      asm volatile("" ::: "memory");                                              \
    }                                                                             \
    unsigned t = 0;                                                               \
    _Pragma("unroll")                                                             \
    for (unsigned k = 0; k < (ILP); ++k) t += acc[k];                             \
    if (t == 0xdeadbeefu) out[0] = 1u;                                            \
  }

LADDER(p0i2, 2, 0) /* L1_NORMAL L2_NORMAL */
LADDER(p1i2, 2, 1) /* L1_NO_REUSE L2_NORMAL : GLC */
LADDER(p2i2, 2, 2) /* L1_NORMAL L2_STREAM  : SLC */
LADDER(p3i2, 2, 3) /* L1_NO_REUSE L2_STREAM : GLC + SLC */
LADDER(p0i4, 4, 0)
LADDER(p1i4, 4, 1)
LADDER(p2i4, 4, 2)
LADDER(p3i4, 4, 3)
LADDER(p0i8, 8, 0)
LADDER(p1i8, 8, 1)
LADDER(p2i8, 8, 2)
LADDER(p3i8, 8, 3)
