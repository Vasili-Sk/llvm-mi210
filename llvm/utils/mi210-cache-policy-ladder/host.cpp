// MI210 cache-level read-bandwidth ladder, host driver.
// Built by build.sh. Run only under ~/mi210_lock.
//
// Prints one CSV line per (grid, block slice, policy) point:
//   grid,wf_per_cu,slice_bytes,per_cu_bytes,policy,iters,microseconds,GBps

#include <hip/hip_runtime_api.h>
#include <algorithm>
#include <cinttypes>
#include <cstdio>
#include <cstring>
#include <cstdlib>

static void check(hipError_t E, const char *What) {
  if (E != hipSuccess) {
    std::fprintf(stderr, "HIP error at %s: %d %s\n", What, int(E),
                 hipGetErrorString(E));
    std::exit(1);
  }
}

static const unsigned Grids[] = {416, 832, 1664};
static const unsigned Slices[] = {2048u, 4096u, 8192u, 16384u, 32768u, 65536u,
                                 262144u};
static const char *PolicyName[] = {"normal", "glc", "slc", "glc_slc"};
static const unsigned long long TargetTraffic = 2000000000ull;

int main(int Argc, char **Argv) {
  if (Argc != 2) {
    std::fprintf(stderr, "usage: %s kernels.hsaco\n", Argv[0]);
    return 2;
  }
  check(hipInit(0), "init");
  hipDeviceProp_t Prop;
  check(hipGetDeviceProperties(&Prop, 0), "props");
  std::fprintf(stderr, "GPU: %s (%s) CUs=%d clock=%d MHz mem=%d MHz\n",
               Prop.name, Prop.gcnArchName, Prop.multiProcessorCount,
               Prop.clockRate, Prop.memoryClockRate);
  if (std::strncmp(Prop.gcnArchName, "gfx90a", 6) != 0)
    return 2;

  hipModule_t Module;
  check(hipModuleLoad(&Module, Argv[1]), "load");
  hipFunction_t Fn[4];
  for (unsigned P = 0; P < 4; ++P) {
    char Name[32];
    std::snprintf(Name, sizeof(Name), "p%u", P);
    check(hipModuleGetFunction(&Fn[P], Module, Name), "getfunction");
  }

  unsigned long long MaxBytes = 0;
  for (unsigned G : Grids)
    for (unsigned S : Slices)
      MaxBytes = std::max(MaxBytes, (unsigned long long)G * S);
  unsigned *Buf, *Out;
  check(hipMalloc(&Buf, MaxBytes), "malloc");
  check(hipMalloc(&Out, 4), "malloc out");
  // Touch every page before timing, then leave the data in place.
  check(hipMemset(Buf, 0x5a, MaxBytes), "memset");
  check(hipDeviceSynchronize(), "sync");

  hipEvent_t T0, T1;
  check(hipEventCreate(&T0), "event0");
  check(hipEventCreate(&T1), "event1");

  std::printf("grid,wf_per_cu,slice_B,per_cu_B,policy,name,iters,us,GBps\n");
  std::fflush(stdout);

  for (unsigned G : Grids) {
    for (unsigned S : Slices) {
      unsigned Units = S / 16u;  // 16 byte units per lane pass
      if (Units % 128u != 0u)
        continue;
      unsigned long long PerLaunch = (unsigned long long)G * S;
      unsigned Iters = (unsigned)((TargetTraffic + PerLaunch - 1) / PerLaunch);
      if (Iters < 1u)
        Iters = 1u;
      if (Iters > 100000u)
        Iters = 100000u;
      for (unsigned P = 0; P < 4; ++P) {
        void *Args[] = {&Buf, &Units, &Iters, &Out};
        // Warmup: fills the level under test for this geometry.
        check(hipModuleLaunchKernel(Fn[P], G, 1, 1, 64, 1, 1, 0, nullptr, Args,
                                    nullptr),
              "warmup");
        check(hipDeviceSynchronize(), "warmsync");
        float BestMs = 1e30f;
        for (unsigned Rep = 0; Rep < 3; ++Rep) {
          check(hipEventRecord(T0), "rec0");
          check(hipModuleLaunchKernel(Fn[P], G, 1, 1, 64, 1, 1, 0, nullptr, Args,
                                      nullptr),
                "launch");
          check(hipEventRecord(T1), "rec1");
          check(hipEventSynchronize(T1), "sync");
          float Ms = 0.f;
          check(hipEventElapsedTime(&Ms, T0, T1), "elapsed");
          BestMs = std::min(BestMs, Ms);
        }
        double Bytes = (double)PerLaunch * Iters;
        double Gbps = Bytes / (BestMs * 1e6);
        std::printf("%u,%u,%u,%u,%u,%s,%u,%.1f,%.0f\n", G, G / 104u, S,
                    (unsigned)(S * G / 104u), P, PolicyName[P], Iters,
                    BestMs * 1000.0, Gbps);
        std::fflush(stdout);
      }
    }
  }

  std::fprintf(stderr, "GPU temp after run (milli-C): ");
  std::fflush(stderr);
  check(hipDeviceSynchronize(), "final sync");
  check(hipEventDestroy(T0), "destroy0");
  check(hipEventDestroy(T1), "destroy1");
  check(hipFree(Buf), "free");
  check(hipFree(Out), "free out");
  check(hipModuleUnload(Module), "unload");
  return 0;
}
