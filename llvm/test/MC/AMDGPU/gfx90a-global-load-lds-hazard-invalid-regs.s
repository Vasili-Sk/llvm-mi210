// RUN: not llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a %s 2>&1 | FileCheck %s

// The repair needs a destination that differs from the address register.

// CHECK: error: automatic gfx90a direct-LDS hazard repair requires distinct DS-read destination and address registers
// CHECK-NOT: Assertion
// CHECK-NOT: Stack dump
.amdgpu_gfx90a_direct_lds_hazard automatic
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v1, v1
