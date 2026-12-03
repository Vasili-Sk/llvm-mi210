// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -emit-llvm -O2 -o - %s | FileCheck %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -emit-llvm -O2 -o - %s | FileCheck %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x c++ -emit-llvm -O2 -o - %s | FileCheck %s
#ifdef __HIP__
#define DEVICE __attribute__((device))
#else
#define DEVICE
#endif
#define GLOBAL __attribute__((address_space(1)))
typedef unsigned u2 __attribute__((ext_vector_type(2)));
typedef unsigned u3 __attribute__((ext_vector_type(3)));
typedef unsigned u4 __attribute__((ext_vector_type(4)));
// CHECK-LABEL: @{{.*}}copy8_generic
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 0)
DEVICE void copy8_generic(const  void *p,  void *q) {
  unsigned char bits = __builtin_amdgcn_global_load_cache_b8(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b8(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy8_global
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 0)
DEVICE void copy8_global(const GLOBAL void *p, GLOBAL void *q) {
  unsigned char bits = __builtin_amdgcn_global_load_cache_b8(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b8(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy16_generic
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 0)
DEVICE void copy16_generic(const  void *p,  void *q) {
  unsigned short bits = __builtin_amdgcn_global_load_cache_b16(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b16(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy16_global
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) {{.*}}, i32 {{.*}}, i32 0)
DEVICE void copy16_global(const GLOBAL void *p, GLOBAL void *q) {
  unsigned short bits = __builtin_amdgcn_global_load_cache_b16(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b16(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy64_generic
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) {{.*}}, <2 x i32> {{.*}}, i32 0)
DEVICE void copy64_generic(const  void *p,  void *q) {
  u2 bits = __builtin_amdgcn_global_load_cache_b64(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b64(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy64_global
// CHECK: call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) {{.*}}, <2 x i32> {{.*}}, i32 0)
DEVICE void copy64_global(const GLOBAL void *p, GLOBAL void *q) {
  u2 bits = __builtin_amdgcn_global_load_cache_b64(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b64(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy96_generic
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) {{.*}}, <3 x i32> {{.*}}, i32 0)
DEVICE void copy96_generic(const  void *p,  void *q) {
  u3 bits = __builtin_amdgcn_global_load_cache_b96(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b96(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy96_global
// CHECK: call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) {{.*}}, <3 x i32> {{.*}}, i32 0)
DEVICE void copy96_global(const GLOBAL void *p, GLOBAL void *q) {
  u3 bits = __builtin_amdgcn_global_load_cache_b96(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b96(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy128_generic
// CHECK: addrspacecast ptr %{{.*}} to ptr addrspace(1)
// CHECK: call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) {{.*}}, <4 x i32> {{.*}}, i32 0)
DEVICE void copy128_generic(const  void *p,  void *q) {
  u4 bits = __builtin_amdgcn_global_load_cache_b128(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b128(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}copy128_global
// CHECK: call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) {{.*}}, i32 2)
// CHECK: call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) {{.*}}, <4 x i32> {{.*}}, i32 0)
DEVICE void copy128_global(const GLOBAL void *p, GLOBAL void *q) {
  u4 bits = __builtin_amdgcn_global_load_cache_b128(p, __AMDCACHE(L1_NORMAL, L2_STREAM));
  __builtin_amdgcn_global_store_cache_b128(q, bits, __AMDCACHE(L1_NORMAL, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}promote8
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b8
// CHECK: and i32 %{{.*}}, 255
DEVICE unsigned promote8(const void *p) {
  return __builtin_amdgcn_global_load_cache_b8(p, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
}
// CHECK-LABEL: @{{.*}}promote16
// CHECK: call i32 @llvm.amdgcn.global.load.cache.b16
// CHECK: and i32 %{{.*}}, 65535
DEVICE unsigned promote16(const void *p) {
  return __builtin_amdgcn_global_load_cache_b16(p, __AMDCACHE(L1_NO_REUSE, L2_NORMAL));
}
