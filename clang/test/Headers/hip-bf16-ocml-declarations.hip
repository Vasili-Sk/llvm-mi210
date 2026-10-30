// REQUIRES: amdgpu-registered-target
// RUN: %clang_cc1 -x hip -triple amdgpu9.0a-amd-amdhsa -aux-triple x86_64-unknown-linux-gnu -fcuda-is-device -internal-isystem %S/../../lib/Headers -emit-llvm -o - %s | FileCheck %s
// RUN: %clang_cc1 -x hip -triple x86_64-unknown-linux-gnu -aux-triple amdgpu9.0a-amd-amdhsa -internal-isystem %S/../../lib/Headers -fsyntax-only -verify %s
// expected-no-diagnostics

// ROCm 7.2.1 HIP BF16 helpers use these OCML entry points directly.
// Keep the authentic device declarations, C linkage, and pure attributes.
#define __device__ __attribute__((device))
#include <__clang_hip_libdevice_declares.h>

__device__ float bf16_ocml_math(float x) {
  return __ocml_exp10_f32(x) + __ocml_log_f32(x) +
         __ocml_log10_f32(x) + __ocml_log2_f32(x);
}

// CHECK: declare{{.*}} float @__ocml_exp10_f32(float{{.*}}) #[[PURE:[0-9]+]]
// CHECK: declare{{.*}} float @__ocml_log_f32(float{{.*}}) #[[PURE]]
// CHECK: declare{{.*}} float @__ocml_log10_f32(float{{.*}}) #[[PURE]]
// CHECK: declare{{.*}} float @__ocml_log2_f32(float{{.*}}) #[[PURE]]
// CHECK: attributes #[[PURE]] = {{.*}}memory(read)
