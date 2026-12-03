// Build with llvm/utils/amdgpu-global-cache-widths-test.py. Run under mi210_lock.
// Check exact data and access ranges, not cache effects.
#include <hip/hip_runtime_api.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <initializer_list>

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
  constexpr unsigned N = 64, Stride = 32, Bytes = N * Stride;
  unsigned char Input[Bytes], Output[Bytes], Expected[Bytes];
  // Each lane and component has a distinct integer pattern. Include raw NaNs,
  // zero, sign bits, and all ones. Do not repeat a four-word pattern per lane.
  for (unsigned I = 0; I < Bytes / 4; ++I) {
    unsigned Word = 0x9e3779b9u * (I + 1) ^ (I << 17);
    if (I == 1) Word = 0;
    if (I == 2) Word = 0x80000000u;
    if (I == 3) Word = 0x7fc00001u;
    if (I == 4) Word = 0xffffffffu;
    std::memcpy(Input + I * 4, &Word, 4);
  }
  // Use distinct subword lane values too. Include zero and the top bit.
  for (unsigned I = 0; I < N; ++I) {
    Input[I * Stride + 1] = I == 0 ? 0xff : I == 1 ? 0 : (I * 37 + 128) & 255;
    unsigned Short = I == 1 ? 0 : (I * 541 + 0x8081) & 65535;
    Input[I * Stride + 2] = Short & 255;
    Input[I * Stride + 3] = Short >> 8;
  }
  unsigned char *In, *Out;
  check(hipMalloc(&In, Bytes));
  check(hipMalloc(&Out, Bytes));
  check(hipMemcpy(In, Input, Bytes, hipMemcpyHostToDevice));
  unsigned Tests = 0;
  for (unsigned Width : {8, 16, 64, 96, 128})
    for (char Kind : {'d', 'u'})
      for (unsigned Space : {0, 1})
        for (unsigned Policy = 0; Policy != 4; ++Policy) {
          char Name[64];
          std::snprintf(Name, sizeof(Name), "width_%u_%c_%u_%u", Width, Kind,
                        Space, Policy);
          hipFunction_t Kernel;
          check(hipModuleGetFunction(&Kernel, Module, Name));
          check(hipMemset(Out, 0x55, Bytes));
          void *Args[] = {&Out, &In};
          check(hipModuleLaunchKernel(Kernel, 1, 1, 1, Kind == 'd' ? N : 1,
                                     1, 1, 0, nullptr, Args, nullptr));
          check(hipDeviceSynchronize());
          check(hipMemcpy(Output, Out, Bytes, hipMemcpyDeviceToHost));
          std::memset(Expected, 0x55, Bytes);
          unsigned Count = Kind == 'd' ? N : 1;
          for (unsigned I = 0; I < Count; ++I) {
            unsigned Offset = Width == 8 ? 1 : Width == 16 ? 2 : I & 1 ? 12 : 4;
            unsigned Pos = I * Stride + Offset;
            std::memcpy(Expected + Pos, Input + Pos, Width / 8);
            if (Width < 32) {
              unsigned Promoted = Input[Pos];
              if (Width == 16)
                Promoted |= unsigned(Input[Pos + 1]) << 8;
              std::memcpy(Expected + I * Stride + 28, &Promoted, 4);
            }
          }
          for (unsigned I = 0; I < Bytes; ++I)
            if (Output[I] != Expected[I]) {
              std::fprintf(stderr, "%s byte %u: %02x != %02x\n", Name, I,
                           Output[I], Expected[I]);
              return 1;
            }
          ++Tests;
        }
  check(hipFree(In));
  check(hipFree(Out));
  check(hipModuleUnload(Module));
  std::printf("PASS: %u kernels; exact data, promotion, guards, and native ranges\n", Tests);
}
