// MI210 latency probe host driver. Built by build.sh. Run only under ~/mi210_lock.
//
// One launch runs `hops` dependent rounds, so dispatch cost is under 0.1 % of the
// window without a profiler. CSV:
//   KB_per_wf,wf_per_cu,KB_per_cu,total_MB,kernel,ilp,hops,us,ns_per_round,ns_per_load
// ns_per_round = window / hops (time of one dependent round)
// ns_per_load  = ns_per_round / ILP (effective cost per issued load)

#include <hip/hip_runtime_api.h>
#include <algorithm>
#include <cinttypes>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <vector>

static void ck(hipError_t E, const char *W) {
  if (E != hipSuccess) {
    std::fprintf(stderr, "HIP error %s: %d %s\n", W, int(E), hipGetErrorString(E));
    std::exit(1);
  }
}

struct Shape {
  const char *Kernel;
  unsigned ILP;
};
static const Shape Shapes[] = {{"p0i1", 1}, {"p0i2", 2}, {"p0i4", 4},
                               {"p0i8", 8}, {"p1i1", 1}, {"p1i4", 4},
                               {"p2i1", 1}, {"p3i1", 1}};

// KBPerWF is the chain footprint per wavefront. Per CU = KBPerWF x WFPerCU.
// L1 is 16 KB per CU, L2 is 8 MB chip-wide, so 8 wavefronts per CU need
// KBPerWF 2 for L1 and about 8 to stay inside L2.
struct Geo {
  unsigned KBPerWF, WFPerCU;
};
static const Geo Geos[] = {
    {2, 1}, {4, 1}, {8, 1}, {16, 1}, {64, 1}, {256, 1}, {1024, 1},
    {2, 8}, {8, 8}, {32, 8}, {128, 8},
};

int main(int Argc, char **Argv) {
  if (Argc != 2)
    return 2;
  ck(hipInit(0), "init");
  hipModule_t M;
  ck(hipModuleLoad(&M, Argv[1]), "load");

  unsigned long long MaxBytes = 0;
  for (const Geo &G : Geos)
    MaxBytes = std::max(MaxBytes,
                        1ull * 104 * G.WFPerCU * G.KBPerWF * 1024ull);
  unsigned long *T, *Out;
  ck(hipMalloc(&T, MaxBytes), "malloc");
  ck(hipMalloc(&Out, 8), "malloc out");
  std::fprintf(stderr, "table bytes=%llu\n", MaxBytes);

  hipEvent_t T0, T1;
  ck(hipEventCreate(&T0), "e0");
  ck(hipEventCreate(&T1), "e1");

  std::printf("KB_per_wf,wf_per_cu,KB_per_cu,total_MB,kernel,ilp,hops,us,"
              "ns_per_round,ns_per_load\n");
  std::fflush(stdout);

  for (const Geo &G : Geos) {
    unsigned Lines = G.KBPerWF * 1024u / 64u;
    unsigned Grid = 104u * G.WFPerCU;
    unsigned long long Bytes = 1ull * Grid * Lines * 64ull;
    for (const Shape &S : Shapes) {
      unsigned Sub = Lines / S.ILP;
      if (Sub < 2u || (Sub & (Sub - 1u)))
        continue;  // needs a cycle of at least 2 lines, power of two
      std::vector<unsigned long> Host(1ull * Grid * Lines * 8u);
      unsigned Stride = (Sub / 2u) | 1u;  // odd, so the cycle covers the sub-region
      for (unsigned wg = 0; wg < Grid; ++wg) {
        unsigned long base = 1ull * wg * Lines * 8u;
        unsigned long blk = 1ull * wg * Lines;
        for (unsigned k = 0; k < S.ILP; ++k) {
          unsigned Sub0 = k * Sub;  // all 64 lanes of the wavefront follow this chain
          for (unsigned i = 0; i < Sub; ++i)
            Host[base + (Sub0 + i) * 8u] = blk + Sub0 + ((i + Stride) & (Sub - 1u));
        }
      }
      ck(hipMemcpy(T, Host.data(), Bytes, hipMemcpyHostToDevice), "copy");
      hipFunction_t F;
      if (hipModuleGetFunction(&F, M, S.Kernel) != hipSuccess) {
        std::fprintf(stderr, "no kernel %s\n", S.Kernel);
        continue;
      }
      unsigned Hops = 40000u;
      void *Args[] = {&T, &Lines, &Hops, &Out};
      ck(hipModuleLaunchKernel(F, Grid, 1, 1, 64, 1, 1, 0, nullptr, Args, nullptr),
         "warm");
      ck(hipDeviceSynchronize(), "wsync");
      float Best = 1e30f;
      for (int R = 0; R < 3; ++R) {
        ck(hipEventRecord(T0), "r0");
        ck(hipModuleLaunchKernel(F, Grid, 1, 1, 64, 1, 1, 0, nullptr, Args, nullptr),
           "launch");
        ck(hipEventRecord(T1), "r1");
        ck(hipEventSynchronize(T1), "sync");
        float Ms = 0.f;
        ck(hipEventElapsedTime(&Ms, T0, T1), "elapsed");
        if (Ms < Best)
          Best = Ms;
      }
      double NsRound = Best * 1.0e6 / Hops;
      std::printf("%u,%u,%u,%.0f,%s,%u,%u,%.1f,%.1f,%.1f\n", G.KBPerWF,
                  G.WFPerCU, G.KBPerWF * G.WFPerCU, Bytes / 1048576.0, S.Kernel,
                  S.ILP, Hops, Best * 1000.0, NsRound, NsRound / S.ILP);
      std::fflush(stdout);
    }
  }
  ck(hipFree(T), "free");
  ck(hipFree(Out), "free out");
  return 0;
}
