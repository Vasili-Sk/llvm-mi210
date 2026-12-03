// RUN: not llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a %s 2>&1 | FileCheck %s

// Automatic mode repairs only the dword form. A wider read must be rejected
// with a diagnostic, not with an assertion.

// CHECK: error: automatic gfx90a direct-LDS hazard repair is currently supported only for ds_read_b32
// CHECK-NOT: Assertion
// CHECK-NOT: Stack dump
.amdgpu_gfx90a_direct_lds_hazard automatic
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b64 v[2:3], v1
