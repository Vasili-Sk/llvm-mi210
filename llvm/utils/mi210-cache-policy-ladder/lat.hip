// MI210 dependent-load latency probe: L1, L2 and HBM latency in nanoseconds.
// Build with the staged gfx90a toolchain. Run only under ~/mi210_lock.
//
// Method: pointer chase. Each lane walks its own circular chain of 64-byte lines,
// and every hop depends on the previous one, so no prefetch and no coalescing can
// hide the time. Time per round is the latency of the level that serves the chain.
// The chain size selects the level: a footprint inside 16 KB per CU is L1-resident,
// a footprint under 8 MB chip-wide is L2-resident, a footprint of hundreds of MB is
// memory.
//
// ILP is the number of independent chains per lane. ILP 1 measures latency. Larger
// ILP shows how much of that latency a kernel can overlap, which is the other half
// of the bytes-in-flight story.
//
// Policy is a compile-time constant per kernel, same convention as the ladder:
// p0 none, p1 glc (L1_NO_REUSE), p2 slc (L2_STREAM), p3 both.

#define KERNEL extern "C" __attribute__((reqntid(64))) __attribute__((global))
#define GLOBAL __attribute__((address_space(1)))

typedef unsigned uint2v __attribute__((ext_vector_type(2)));

#define CHASE(NAME, ILP, POL)                                                    \
  KERNEL void NAME(GLOBAL const unsigned long *table, unsigned lines,            \
                   unsigned hops, GLOBAL unsigned long *out) {                   \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                            \
    unsigned wg = __builtin_amdgcn_workgroup_id_x();                             \
    unsigned sub = lines / (ILP);                                              \
    unsigned long idx[ILP];                                                      \
    _Pragma("unroll")                                                            \
    for (unsigned k = 0; k < ILP; ++k)                                           \
      idx[k] = 1ull * wg * lines + (unsigned long)k * sub;                       \
    for (unsigned h = 0; h < hops; ++h) {                                        \
      _Pragma("unroll")                                                          \
      for (unsigned k = 0; k < ILP; ++k) {                                       \
        uint2v v = __builtin_amdgcn_global_load_cache_b64(                        \
            (const uint2v *)(table + idx[k] * 8u), POL);                          \
        idx[k] = ((unsigned long)v.y << 32) | v.x;                                \
      }                                                                          \
      asm volatile("" ::: "memory");                                             \
    }                                                                           \
    unsigned long sum = 0;                                                       \
    _Pragma("unroll")                                                            \
    for (unsigned k = 0; k < ILP; ++k)                                           \
      sum += idx[k];                                                             \
    if (sum == 0xdeadbeefdeadbeefUL)                                             \
      out[0] = 1u;                                                               \
  }

CHASE(p0i1, 1, 0)
CHASE(p0i2, 2, 0)
CHASE(p0i4, 4, 0)
CHASE(p0i8, 8, 0)
CHASE(p1i1, 1, 1)
CHASE(p1i4, 4, 1)
CHASE(p2i1, 1, 2)
CHASE(p3i1, 1, 3)
