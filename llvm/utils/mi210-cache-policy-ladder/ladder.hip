// MI210 cache-level read-bandwidth ladder.
// Built by build.sh with the staged gfx90a toolchain. Run only under ~/mi210_lock.
//
// One block owns one private slice of the buffer and re-reads that slice
// `iters` times. The slice size sets which cache level serves the traffic:
// per-CU slice sum small -> L1, larger -> L2, far larger -> HBM.
// Policy is a compile-time constant, so each policy is its own kernel.
//
// The empty asm with a "memory" clobber stops LLVM from hoisting the loads out
// of the repeat loop. Without it the loop reads each line once.

#define KERNEL extern "C" __attribute__((global))
#define GLOBAL __attribute__((address_space(1)))

typedef unsigned uint4v __attribute__((ext_vector_type(4)));

#define LADDER(NAME, POL)                                                       \
  KERNEL __attribute__((reqntid(64))) void                                  \
  NAME(GLOBAL const unsigned *buf, unsigned units, unsigned iters,              \
       GLOBAL unsigned *out) {                                                  \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                           \
    unsigned base = __builtin_amdgcn_workgroup_id_x() * units;                  \
    unsigned long long acc = 0;                                                 \
    for (unsigned it = 0; it < iters; ++it) {                                   \
      for (unsigned i = lane; i < units; i += 128) {                            \
        uint4v a = __builtin_amdgcn_global_load_cache_b128(                      \
            buf + base + 4u * i, POL);                                          \
        uint4v b = __builtin_amdgcn_global_load_cache_b128(                      \
            buf + base + 4u * (i + 64u), POL);                                   \
        acc += a.x + a.y + a.z + a.w + b.x + b.y + b.z + b.w;                     \
      }                                                                        \
      asm volatile("" ::: "memory");                                            \
    }                                                                          \
    if (acc == 0xdeadbeefdeadbeefULL)                                           \
      out[0] = 1u;                                                              \
  }

LADDER(p0, 0)  /* L1_NORMAL L2_NORMAL */
LADDER(p1, 1)  /* L1_NO_REUSE L2_NORMAL : GLC */
LADDER(p2, 2)  /* L1_NORMAL L2_STREAM  : SLC */
LADDER(p3, 3)  /* L1_NO_REUSE L2_STREAM : GLC + SLC */
