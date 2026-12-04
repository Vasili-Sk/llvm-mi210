// MI210 reused vs streamed eviction test, host driver. Built by build_mix.sh.
// Run only under ~/mi210_lock.
//
// Per-CU working set = (blocks per CU) x (block slice). L1 is 16 KB per CU, so
// an R slice that fits plus an S slice that does not is the shape where the
// policy of S can protect R.
// CSV: grid,r_B,s_B,rrep,phases,policy,name,us,GBps_total,GBps_reuse_set

#include <algorithm>
#include <cinttypes>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <hip/hip_runtime_api.h>

static void check(hipError_t E, const char *What) {
  if (E != hipSuccess) {
    std::fprintf(stderr, "HIP error at %s: %d %s\n", What, int(E),
                 hipGetErrorString(E));
    std::exit(1);
  }
}

static const char *Name[] = {"cached", "glc", "slc", "glc_slc"};

struct Cfg {
  unsigned Grid, RBytes, SBytes, RRep, Phases;
};
// rB = 2048 B -> 4 blocks/CU -> 8 KB of reused data per CU, inside L1.
// sB = 8192 B -> 32 KB of streamed data per CU, four times L1.
static const Cfg Cfgs[] = {
    {416, 2048, 0, 40, 8},     {416, 2048, 8192, 40, 8},
    {416, 2048, 16384, 40, 8}, {416, 4096, 16384, 40, 8},
    {1664, 2048, 8192, 40, 8}, {1664, 2048, 32768, 20, 8},
};

int main(int Argc, char **Argv) {
  if (Argc < 2)
    return 2;
  const char *Prefix = Argc > 2 ? Argv[2] : "m";
  check(hipInit(0), "init");
  hipDeviceProp_t Prop;
  check(hipGetDeviceProperties(&Prop, 0), "props");
  std::fprintf(stderr, "GPU: %s (%s) CUs=%d\n", Prop.name, Prop.gcnArchName,
               Prop.multiProcessorCount);
  if (std::strncmp(Prop.gcnArchName, "gfx90a", 6) != 0)
    return 2;
  hipModule_t Module;
  check(hipModuleLoad(&Module, Argv[1]), "load");
  hipFunction_t Fn[4];
  for (unsigned P = 0; P < 4; ++P) {
    char N[32];
    std::snprintf(N, sizeof(N), "%s%u", Prefix, P);
    check(hipModuleGetFunction(&Fn[P], Module, N), "getfunction");
  }
  unsigned long long MaxR = 0, MaxS = 0;
  for (const Cfg &C : Cfgs) {
    MaxR = std::max(MaxR, (unsigned long long)C.Grid * C.RBytes);
    MaxS = std::max(MaxS, (unsigned long long)C.Grid * C.SBytes);
  }
  unsigned *R, *S, *Out;
  check(hipMalloc(&R, MaxR ? MaxR : 16), "malloc r");
  check(hipMalloc(&S, MaxS ? MaxS : 16), "malloc s");
  if (MaxR)
    check(hipMemset(R, 0x5a, MaxR), "memset r");
  if (MaxS)
    check(hipMemset(S, 0xa5, MaxS), "memset s");
  check(hipMalloc(&Out, 4), "malloc out");
  check(hipDeviceSynchronize(), "sync");

  hipEvent_t T0, T1;
  check(hipEventCreate(&T0), "e0");
  check(hipEventCreate(&T1), "e1");
  std::printf("grid,r_B,s_B,rrep,phases,policy,name,us,GBps_total,GBps_reuse_set\n");
  std::fflush(stdout);

  for (const Cfg &C : Cfgs) {
    unsigned RUnits = C.RBytes / 16, SUnits = C.SBytes / 16;
    if (RUnits % 128u || SUnits % 128u) {
      std::fprintf(stderr, "skip r=%u s=%u\n", C.RBytes, C.SBytes);
      continue;
    }
    double RB = (double)RUnits * 16 * C.Grid * C.RRep * C.Phases;
    double SB = (double)SUnits * 16 * C.Grid * C.Phases;
    unsigned RRep = C.RRep, Phases = C.Phases;
    for (unsigned P = 0; P < 4; ++P) {
      if (C.SBytes == 0 && P > 0)
        break;
      void *Args[] = {&R, &RUnits, &S, &SUnits, &RRep, &Phases, &Out};
      check(hipModuleLaunchKernel(Fn[P], C.Grid, 1, 1, 64, 1, 1, 0, nullptr, Args,
                                  nullptr),
              "warm");
      check(hipDeviceSynchronize(), "wsync");
      float Best = 1e30f;
      for (unsigned Rep = 0; Rep < 3; ++Rep) {
        check(hipEventRecord(T0), "r0");
        check(hipModuleLaunchKernel(Fn[P], C.Grid, 1, 1, 64, 1, 1, 0, nullptr,
                                    Args, nullptr),
              "launch");
        check(hipEventRecord(T1), "r1");
        check(hipEventSynchronize(T1), "sync");
        float Ms = 0.f;
        check(hipEventElapsedTime(&Ms, T0, T1), "elapsed");
        Best = std::min(Best, Ms);
      }
      std::printf("%u,%u,%u,%u,%u,%u,%s,%.1f,%.0f,%.0f\n", C.Grid, C.RBytes,
                  C.SBytes, C.RRep, C.Phases, P, Name[P], Best * 1000.0,
                  (RB + SB) / (Best * 1e6), RB / (Best * 1e6));
      std::fflush(stdout);
    }
  }
  check(hipFree(R), "free r");
  check(hipFree(S), "free s");
  check(hipFree(Out), "free out");
  check(hipModuleUnload(Module), "unload");
  return 0;
}
