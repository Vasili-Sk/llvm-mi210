// RUN: not llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a %s 2>&1 | FileCheck %s

// The marked scratch register must stay free for the re-read.

// CHECK: error: gfx90a direct-LDS hazard scratch VGPR must not overlap the marked read destination
// CHECK-NOT: Assertion
// CHECK-NOT: Stack dump
.amdgpu_gfx90a_direct_lds_hazard automatic
.amdgpu_gfx90a_direct_lds_read v1
ds_read_b32 v1, v2
