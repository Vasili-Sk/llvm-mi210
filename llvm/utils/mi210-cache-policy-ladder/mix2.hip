// MI210 reused vs streamed eviction test.
// One phase = read the reused set R `rrep` times, then read the streamed set S
// exactly once. S is many times larger than L2 and is re-fetched from HBM in
// every phase in all policies, so the only question is whether S displaces R.
// R is always read with the default policy. S carries the compiled policy.
//
// Built by build_mix.sh. Run only under ~/mi210_lock.

#define KERNEL extern "C" __attribute__((global))
#define GLOBAL __attribute__((address_space(1)))

typedef unsigned uint4v __attribute__((ext_vector_type(4)));

#define MIX(NAME, POLS)                                                          \
  KERNEL __attribute__((reqntid(64))) void NAME(                                 \
      GLOBAL const unsigned *rbuf, unsigned runits,                               \
      GLOBAL const unsigned *sbuf, unsigned sunits, unsigned rrep,                \
      unsigned phases, GLOBAL unsigned *out) {                                    \
    unsigned lane = __builtin_amdgcn_workitem_id_x();                             \
    unsigned rbase = __builtin_amdgcn_workgroup_id_x() * runits;                  \
    unsigned sbase = __builtin_amdgcn_workgroup_id_x() * sunits;                  \
    unsigned long long acc = 0;                                                   \
    for (unsigned p = 0; p < phases; ++p) {                                       \
      for (unsigned r = 0; r < rrep; ++r) {                                       \
        for (unsigned i = lane; i < runits; i += 128) {                           \
          uint4v a = __builtin_amdgcn_global_load_cache_b128(                      \
              rbuf + rbase + 4u * i, 0);                                          \
          uint4v b = __builtin_amdgcn_global_load_cache_b128(                      \
              rbuf + rbase + 4u * (i + 64u), 0);                                  \
          acc += a.x + a.y + a.z + a.w + b.x + b.y + b.z + b.w;                     \
        }                                                                        \
      }                                                                          \
      for (unsigned i = lane; i < sunits; i += 128) {                             \
        uint4v c = __builtin_amdgcn_global_load_cache_b128(                        \
            sbuf + sbase + 4u * i, POLS);                                          \
        uint4v d = __builtin_amdgcn_global_load_cache_b128(                        \
            sbuf + sbase + 4u * (i + 64u), POLS);                                  \
        acc += c.x + c.y + c.z + c.w + d.x + d.y + d.z + d.w;                       \
      }                                                                          \
      asm volatile("" ::: "memory");                                              \
    }                                                                            \
    if (acc == 0xdeadbeefdeadbeefULL)                                             \
      out[0] = 1u;                                                                \
  }

MIX(m0, 0)  /* streamed set uses the default policy */
MIX(m1, 1)  /* streamed set GLC: no L1 persistence */
MIX(m2, 2)  /* streamed set SLC: L2 streaming mode */
MIX(m3, 3)  /* streamed set GLC + SLC */
