// Build and run with llvm/utils/amdgpu-global-cache-b32-test.py.
// This checks data, not cache effects. Run under ~/mi210_lock.
#include <hip/hip_runtime_api.h>
#include <cstdio>
#include <cstdlib>

static void check(hipError_t Error) {
  if (Error != hipSuccess) {
    std::fprintf(stderr, "HIP error: %s\n", hipGetErrorString(Error));
    std::exit(1);
  }
}

int main(int Argc, char **Argv) {
  if (Argc != 2)
    return 2;
  check(hipInit(0));
  hipDeviceProp_t Prop;
  check(hipGetDeviceProperties(&Prop, 0));
  std::printf("GPU: %s (%s)\n", Prop.name, Prop.gcnArchName);
  hipModule_t Module;
  check(hipModuleLoad(&Module, Argv[1]));
  constexpr unsigned N = 64;
  unsigned Input[N], Output[N];
  // Include float NaN, signed, zero, and all-one bit representations.
  for (unsigned I = 0; I < N; ++I)
    Input[I] = I % 4 == 0 ? 0x7fc00001u :
               I % 4 == 1 ? 0x80000000u :
               I % 4 == 2 ? 0xffffffffu : 0;
  unsigned *In, *Out;
  check(hipMalloc(&In, sizeof(Input)));
  check(hipMalloc(&Out, sizeof(Output)));
  check(hipMemcpy(In, Input, sizeof(Input), hipMemcpyHostToDevice));
  unsigned Tests = 0;
  for (char Kind : {'d', 'u'}) {
    for (unsigned Policy = 0; Policy != 4; ++Policy) {
      char Name[32];
      std::snprintf(Name, sizeof(Name), "cache_%c_%u", Kind, Policy);
      hipFunction_t Kernel;
      check(hipModuleGetFunction(&Kernel, Module, Name));
      check(hipMemset(Out, 0x55, sizeof(Output)));
      void *Args[] = {&Out, &In};
      check(hipModuleLaunchKernel(Kernel, 1, 1, 1, Kind == 'd' ? N : 1,
                                 1, 1, 0, nullptr, Args, nullptr));
      check(hipDeviceSynchronize());
      check(hipMemcpy(Output, Out, sizeof(Output), hipMemcpyDeviceToHost));
      unsigned Count = Kind == 'd' ? N : 1;
      for (unsigned I = 0; I < N; ++I) {
        unsigned Expected = I < Count ? Input[I] : 0x55555555u;
        if (Output[I] != Expected) {
          std::fprintf(stderr, "%s lane %u: %08x != %08x\n", Name, I,
                       Output[I], Expected);
          return 1;
        }
      }
      ++Tests;
    }
  }
  check(hipFree(In));
  check(hipFree(Out));
  check(hipModuleUnload(Module));
  std::printf("PASS: %u GPU kernels; four policies; exact data and access range\n", Tests);
}
