// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx1030 -Wno-unused-value -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx1100 -Wno-unused-value -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx942 -Wno-unused-value -fsyntax-only -verify %s
// expected-no-diagnostics
void test(__amdgpu_buffer_rsrc_t r) {
  __builtin_amdgcn_raw_buffer_load_b32(r, 0, 0, 4);
  __builtin_amdgcn_s_buffer_load_i32(r, 0, 2);
}
