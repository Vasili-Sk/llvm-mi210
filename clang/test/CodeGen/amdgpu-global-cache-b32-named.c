// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -emit-llvm -O2 -o - %s | FileCheck %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x c++ -emit-llvm -O2 -o - %s | FileCheck %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -emit-llvm -O2 -o - %s | FileCheck %s
#ifdef __HIP__
#define DEVICE __attribute__((device))
#else
#define DEVICE
#endif

// Bare selector names remain free for ordinary source declarations.
enum { L1_NORMAL = 100, L1_NO_REUSE = 101, L2_NORMAL = 102, L2_STREAM = 103 };

// This array bound requires an integer constant expression.
typedef char policy_0[__AMDCACHE(L1_NORMAL, L2_NORMAL) == 0 ? 1 : -1];
// CHECK-LABEL: @{{.*}}named_0
// CHECK: call{{.*}} i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 0)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 0)
DEVICE void named_0(const void *src, void *dst) {
  unsigned bits = __builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L1_NORMAL, L2_NORMAL));
  __builtin_amdgcn_global_store_cache_b32(dst, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}

// This array bound requires an integer constant expression.
typedef char policy_1[__AMDCACHE(L1_NO_REUSE, L2_NORMAL) == 1 ? 1 : -1];
// CHECK-LABEL: @{{.*}}named_1
// CHECK: call{{.*}} i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 1)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 1)
DEVICE void named_1(const void *src, void *dst) {
  unsigned bits = __builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
  __builtin_amdgcn_global_store_cache_b32(dst, bits, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
}

// This array bound requires an integer constant expression.
typedef char policy_2[__AMDCACHE(L1_NORMAL, L2_STREAM) == 2 ? 1 : -1];
// CHECK-LABEL: @{{.*}}named_2
// CHECK: call{{.*}} i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 2)
DEVICE void named_2(const void *src, void *dst) {
  unsigned bits = __builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b32(dst, bits, __AMDCACHE(L1_NORMAL, L2_STREAM));
}

// This array bound requires an integer constant expression.
typedef char policy_3[__AMDCACHE(L1_NO_REUSE, L2_STREAM) == 3 ? 1 : -1];
// CHECK-LABEL: @{{.*}}named_3
// CHECK: call{{.*}} i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) {{.*}}, i32 3)
// CHECK: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 3)
DEVICE void named_3(const void *src, void *dst) {
  unsigned bits = __builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b32(dst, bits, __AMDCACHE(L1_NO_REUSE, L2_STREAM));
}
