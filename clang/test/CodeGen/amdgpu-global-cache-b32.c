// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -emit-llvm -O2 -o - %s | FileCheck %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -emit-llvm -O2 -o - %s | FileCheck %s
#ifdef __HIP__
#define DEVICE __attribute__((device))
#else
#define DEVICE
#endif
#define GLOBAL __attribute__((address_space(1)))
// CHECK-LABEL: @{{.*}}generic
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 0)
DEVICE void generic(const float *p, float *q) {
  unsigned bits = __builtin_amdgcn_global_load_cache_b32(p, 2);
  __builtin_amdgcn_global_store_cache_b32(q, bits, 0);
}
// CHECK-LABEL: @{{.*}}explicit_global
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 1)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 3)
DEVICE void explicit_global(const GLOBAL int *p, GLOBAL int *q) {
  __builtin_amdgcn_global_store_cache_b32(q,
      __builtin_amdgcn_global_load_cache_b32(p, 1), 3);
}
// CHECK-LABEL: @{{.*}}dead
// CHECK-NOT: call
// CHECK: ret void
DEVICE void dead(const unsigned *p) {
  (void)__builtin_amdgcn_global_load_cache_b32(p, 3);
}
// CHECK-LABEL: @{{.*}}float_bits
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b32
// CHECK: bitcast i32 %{{.*}} to float
DEVICE float float_bits(const float *p) {
  unsigned u = __builtin_amdgcn_global_load_cache_b32(p, 0);
  float f;
  __builtin_memcpy(&f, &u, 4);
  return f;
}
// CHECK-LABEL: @{{.*}}signed_bits
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b32
// CHECK: ret i32
DEVICE int signed_bits(const int *p) {
  unsigned u = __builtin_amdgcn_global_load_cache_b32(p, 0);
  int s;
  __builtin_memcpy(&s, &u, 4);
  return s;
}

// CHECK-LABEL: @{{.*}}void_storage
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b32
// CHECK: call void @llvm.amdgcn.global.store.cache.b32
DEVICE void void_storage(const void *p, void *q) {
  __builtin_amdgcn_global_store_cache_b32(q,
      __builtin_amdgcn_global_load_cache_b32(p, 0), 2);
}
// CHECK-LABEL: @{{.*}}global_void_storage
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 3)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 1)
DEVICE void global_void_storage(const GLOBAL void *p, GLOBAL void *q) {
  __builtin_amdgcn_global_store_cache_b32(q,
      __builtin_amdgcn_global_load_cache_b32(p, 3), 1);
}
