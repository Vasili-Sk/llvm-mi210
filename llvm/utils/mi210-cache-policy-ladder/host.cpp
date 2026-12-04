// MI210 cache ladder v2 host driver.
// Geometry sweep: grid 416, 832, 1664 x slice 2048..262144 B x policy 0..3.
// Per point: one warmup launch, then one timed launch. The repeat loop is inside
// the kernel, so the timed launch window is kernel work only.
//
// This process prints the point manifest (event timing included for reference).
// The reported bandwidth comes from the rocprof kernel duration and the
// TCP_TOTAL_READ counter; parse_ladder2.py merges them.
//
// usage: ./ladder2 ladder2.hsaco > manifest.csv

#include <hip/hip_runtime_api.h>
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>

static void ck(hipError_t E, const char *W) {
  if (E != hipSuccess) {
    std::fprintf(stderr, "HIP error at %s: %d %s\n", W, int(E),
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
    std::fprintf(stderr, "usage: %s ladder2.hsaco\n", Argv[0]);
    return 2;
  }
  ck(hipInit(0), "init");
  hipDeviceProp_t Prop;
  ck(hipGetDeviceProperties(&Prop, 0), "props");
  if (std::strncmp(Prop.gcnArchName, "gfx90a", 6) != 0) return 2;

  hipModule_t Module;
  ck(hipModuleLoad(&Module, Argv[1]), "load");
  hipFunction_t Fn[4][3];  // [policy][ilp index: 0=2,1=4,2=8]
  for (unsigned P = 0; P < 4; ++P)
    for (unsigned I = 0; I < 3; ++I) {
      char Name[32];
      std::snprintf(Name, sizeof(Name), "p%ui%u", P, 2u << I);
      ck(hipModuleGetFunction(&Fn[P][I], Module, Name), "getfunction");
    }

  unsigned long long MaxBytes = 0;
  for (unsigned G : Grids)
    for (unsigned S : Slices)
      MaxBytes = std::max(MaxBytes, (unsigned long long)G * S);
  unsigned *Buf, *Out;
  ck(hipMalloc(&Buf, MaxBytes), "malloc");
  ck(hipMalloc(&Out, 4), "malloc out");
  ck(hipMemset(Buf, 0x5a, MaxBytes), "memset");
  ck(hipDeviceSynchronize(), "sync");

  hipEvent_t T0, T1;
  ck(hipEventCreate(&T0), "e0");
  ck(hipEventCreate(&T1), "e1");

  std::printf(
      "point,grid,wf_per_cu,slice_B,per_cu_B,policy,name,kernel,ilp,iters,"
      "event_us,event_GBps\n");
  std::fflush(stdout);

  unsigned Point = 0;
  for (unsigned G : Grids) {
    for (unsigned S : Slices) {
      unsigned Units = S / 16u;
      // Largest ILP whose per-pass span (64 lanes x ILP x 16 B) divides the slice.
      unsigned Ilp = 2u, Ii = 0u;
      for (int I = 2; I >= 0; --I) {  // 8, then 4, then 2
        unsigned C = 2u << I;
        if (Units % (64u * C) == 0u) {
          Ilp = C;
          Ii = (unsigned)I;
          break;
        }
      }
      unsigned long long PerLaunch = (unsigned long long)G * Units * 16ull;
      unsigned Iters =
          (unsigned)((TargetTraffic + PerLaunch - 1) / PerLaunch);
      if (Iters < 1u) Iters = 1u;
      for (unsigned P = 0; P < 4; ++P) {
        void *Args[] = {&Buf, &Units, &Iters, &Out};
        ck(hipModuleLaunchKernel(Fn[P][Ii], G, 1, 1, 64, 1, 1, 0, nullptr, Args,
                                 nullptr),
           "warmup");
        ck(hipDeviceSynchronize(), "warmsync");
        ck(hipEventRecord(T0), "r0");
        ck(hipModuleLaunchKernel(Fn[P][Ii], G, 1, 1, 64, 1, 1, 0, nullptr, Args,
                                 nullptr),
           "launch");
        ck(hipEventRecord(T1), "r1");
        ck(hipEventSynchronize(T1), "sync");
        float Ms = 0.f;
        ck(hipEventElapsedTime(&Ms, T0, T1), "elapsed");
        char Sym[32];
        std::snprintf(Sym, sizeof(Sym), "p%ui%u", P, Ilp);
        std::printf("%u,%u,%u,%u,%llu,%u,%s,%s,%u,%u,%.1f,%.0f\n", Point, G,
                    G / 104u, S, (unsigned long long)G * S / 104ull, P,
                    PolicyName[P], Sym, Ilp, Iters, Ms * 1000.0,
                    (double)PerLaunch * Iters / (Ms * 1e6));
        std::fflush(stdout);
        ++Point;
      }
    }
  }

  ck(hipEventDestroy(T0), "d0");
  ck(hipEventDestroy(T1), "d1");
  ck(hipFree(Buf), "free");
  ck(hipFree(Out), "free out");
  ck(hipModuleUnload(Module), "unload");
  return 0;
}
