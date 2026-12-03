// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -emit-llvm -o - %s | FileCheck %s
// CHECK-LABEL: @fat7(
// CHECK: call void @llvm.amdgcn.load.to.lds.p7({{.*}}i32 8)
void fat7(void __attribute__((address_space(7))) *p,
          void __attribute__((address_space(3))) *q) {
  __builtin_amdgcn_load_to_lds(p, q, 4, 0, 8);
}
