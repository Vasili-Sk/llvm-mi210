// Build with llvm/utils/amdgpu-cache-policy-runtime-test.py.
// Run only under ~/mi210_lock. No cache-effect or timing test.
#include <hip/hip_runtime_api.h>
#include <cstdio>
#include <cstdlib>
#include <cstring>

static void check(hipError_t E) {
  if (E != hipSuccess) {
    std::fprintf(stderr, "HIP error %d: %s\n", int(E), hipGetErrorString(E));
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
  if (std::strncmp(Prop.gcnArchName, "gfx90a", 6))
    return 2;
  int ImageSupport = 0;
  check(hipDeviceGetAttribute(&ImageSupport, hipDeviceAttributeImageSupport, 0));
  std::printf("hipDeviceAttributeImageSupport=%d\n", ImageSupport);
  std::fflush(stdout);
  hipModule_t Module;
  check(hipModuleLoad(&Module, Argv[1]));
  constexpr unsigned N = 64, Count = 132, Guard = 0x55555555u;
  unsigned Input[Count], Output[Count];
  for (unsigned I = 0; I < Count; ++I) {
    float V = float(I) + 0.25f;
    std::memcpy(Input + I, &V, 4);
  }
  unsigned *In, *Out;
  check(hipMalloc(&In, sizeof(Input)));
  check(hipMalloc(&Out, sizeof(Output)));
  check(hipMemcpy(In, Input, sizeof(Input), hipMemcpyHostToDevice));

  hipArray_t SrcArray = nullptr, DstArray = nullptr;
  hipTextureObject_t Texture = nullptr;
  hipSurfaceObject_t Surface = 0;
  constexpr unsigned Width = 66, Height = 3;
  float SrcPixels[Width * Height], DstPixels[Width * Height];
  if (ImageSupport) {
    hipChannelFormatDesc Channel = {32, 0, 0, 0, hipChannelFormatKindFloat};
    check(hipMallocArray(&SrcArray, &Channel, Width, Height));
    check(hipMallocArray(&DstArray, &Channel, Width, Height, hipArraySurfaceLoadStore));
    for (unsigned I = 0; I < Width * Height; ++I)
      SrcPixels[I] = float(I) + 0.25f;
    check(hipMemcpy2DToArray(SrcArray, 0, 0, SrcPixels, Width * 4, Width * 4,
                            Height, hipMemcpyHostToDevice));
    hipResourceDesc Resource = {};
    Resource.resType = hipResourceTypeArray;
    Resource.res.array.array = SrcArray;
    hipTextureDesc Desc = {};
    Desc.readMode = hipReadModeElementType;
    Desc.filterMode = hipFilterModePoint;
    check(hipCreateTextureObject(&Texture, &Resource, &Desc, nullptr));
    Resource.res.array.array = DstArray;
    check(hipCreateSurfaceObject(&Surface, &Resource));
  }
  unsigned Tests = 0;
  for (const char *Kind : {"raw", "typed", "scalar", "lds", "buffer_lds", "fat7_lds", "image",
                            "atomic_used", "atomic_unused"}) {
    bool IsImage = !std::strcmp(Kind, "image");
    bool IsScalar = !std::strcmp(Kind, "scalar");
    bool IsAtomic = !std::strncmp(Kind, "atomic_", 7);
    bool Used = !std::strcmp(Kind, "atomic_used");
    if (IsImage && !ImageSupport)
      continue;
    for (unsigned Policy = 0; Policy < 4; ++Policy) {
      if ((IsScalar && Policy > 1) || (IsAtomic && (Policy & 1)))
        continue;
      char Name[64];
      std::snprintf(Name, sizeof(Name), "%s_%u", Kind, Policy);
      hipFunction_t Kernel;
      check(hipModuleGetFunction(&Kernel, Module, Name));
      check(hipMemset(Out, 0x55, sizeof(Output)));
      if (Used)
        check(hipMemset(Out + 67, 0xaa, N * sizeof(unsigned)));
      if (IsImage) {
        for (float &P : DstPixels)
          P = -123.5f;
        check(hipMemcpy2DToArray(DstArray, 0, 0, DstPixels, Width * 4,
                                Width * 4, Height, hipMemcpyHostToDevice));
      }
      // Runtime object handles follow installed HIP descriptor conventions.
      // The image SRD starts at offset zero. No sampler layout is assumed.
      unsigned long SrcHandle = reinterpret_cast<unsigned long>(Texture);
      unsigned long DstHandle = (unsigned long)Surface;
      void *Args[] = {&Out, &In, &SrcHandle, &DstHandle};
      check(hipModuleLaunchKernel(Kernel, 1, 1, 1, N, 1, 1, 0, nullptr,
                                  Args, nullptr));
      check(hipDeviceSynchronize());
      check(hipMemcpy(Output, Out, sizeof(Output), hipMemcpyDeviceToHost));
      for (unsigned I = 0; I < Count; ++I) {
        unsigned Expected = Guard;
        if (I >= 1 && I <= N) {
          Expected = IsAtomic ? Guard + 1 : IsScalar ? Input[1] : Input[I];
          if (IsImage) {
            float V = SrcPixels[Width + I];
            std::memcpy(&Expected, &V, 4);
          }
        } else if (Used && I >= 67 && I < 131)
          Expected = Guard;
        if (Output[I] != Expected) {
          std::fprintf(stderr, "%s word %u: %08x != %08x\n", Name, I,
                       Output[I], Expected);
          return 1;
        }
      }
      if (IsImage) {
        check(hipMemcpy2DFromArray(DstPixels, Width * 4, DstArray, 0, 0,
                                  Width * 4, Height, hipMemcpyDeviceToHost));
        for (unsigned Y = 0; Y < Height; ++Y)
          for (unsigned X = 0; X < Width; ++X) {
            float Expected = Y == 1 && X >= 1 && X <= N ?
                                 SrcPixels[Y * Width + X] : -123.5f;
            if (DstPixels[Y * Width + X] != Expected) {
              std::fprintf(stderr, "%s pixel (%u,%u) mismatch\n", Name, X, Y);
              return 1;
            }
          }
      }
      std::printf("PASS %s: values and guards; no crash\n", Name);
      std::fflush(stdout);
      ++Tests;
    }
  }
  if (ImageSupport) {
    check(hipDestroySurfaceObject(Surface));
    check(hipDestroyTextureObject(Texture));
    check(hipFreeArray(SrcArray));
    check(hipFreeArray(DstArray));
  }
  check(hipFree(In));
  check(hipFree(Out));
  check(hipModuleUnload(Module));
  std::printf("PASS: %u kernels; immutable aligned scalar data; exact access range\n", Tests);
  return ImageSupport ? 0 : 77;
}
