// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -emit-llvm -O2 -o - %s | FileCheck %s

enum Policy { Streaming = 2 };
template <typename T, Policy P>
__attribute__((device)) unsigned load(const T *p) {
  return __builtin_amdgcn_global_load_cache_b32(p, P);
}
// CHECK-LABEL: @{{.*}}instantiate
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call{{.*}} i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 2)
__attribute__((device)) unsigned instantiate(const float *p) {
  return load<float, Streaming>(p);
}
