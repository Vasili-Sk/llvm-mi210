// RUN: %clang_cc1 -triple amdgpu9.0a-amd-amdhsa -Wno-unused-value -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -Wno-unused-value -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x c++ -Wno-unused-value -fsyntax-only -verify=expected,cxx %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -Wno-unused-value -fsyntax-only -verify=expected,cxx %s
#ifdef __HIP__
#define DEVICE __attribute__((device))
#else
#define DEVICE
#endif
DEVICE void test(__amdgpu_buffer_rsrc_t r, __amdgpu_texture_t image,
                 void __attribute__((address_space(1))) *g,
                 void __attribute__((address_space(3))) *l, int p) { // cxx-note {{declared here}}
  __builtin_amdgcn_raw_buffer_load_b32(r, 0, 0, 4); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_raw_buffer_store_b32(1, r, 0, 0, 32); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_s_buffer_load_i32(r, 0, 2); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_s_buffer_load_i32(r, 0, 16); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_s_buffer_load_i32(r, 0, 8); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_s_buffer_load_i32(r, 0, 0x80000000); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_raw_ptr_buffer_atomic_add_i32(1, r, 0, 0, 1); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_image_load_2d_f32_i32(1, 0, 0, image, 0, 4); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_image_load_2d_f32_i32(1, 0, 0, image, 0, p); // expected-error {{constant expression}} cxx-note {{function parameter}}
  __builtin_amdgcn_struct_buffer_load_format_v4f32(r, 0, 0, 0, 4); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_load_to_lds(g, l, 4, 0, 8); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_load_to_lds((void *)g, l, 4, 0, 8); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_global_load_lds(g, l, 4, 0, 4); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_global_load_lds_base(g, 0, l, 4, 8); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_raw_ptr_buffer_load_lds(r, l, 4, 0, 0, 0, 4); // expected-error {{gfx90a cache policy has unsupported bits}}
  __builtin_amdgcn_raw_buffer_load_b32(r, 0, 0, 0x8000001b);
  __builtin_amdgcn_raw_ptr_buffer_atomic_add_i32(1, r, 0, 0, 0x8000001a);
  __builtin_amdgcn_s_buffer_load_i32(r, 0, 1);
  __builtin_amdgcn_image_load_2d_f32_i32(1, 0, 0, image, 0, 19);
}

DEVICE void as9(void __attribute__((address_space(9))) *p,
                void __attribute__((address_space(3))) *q) {
  __builtin_amdgcn_load_to_lds(p, q, 4, 0, 0); // expected-error {{gfx90a load to LDS does not support address space 9}}
  __builtin_amdgcn_load_to_lds(p, q, 4, 0, 8); // expected-error {{gfx90a load to LDS does not support address space 9}}
}

DEVICE void as7(void __attribute__((address_space(7))) *p,
                void __attribute__((address_space(3))) *q) {
  __builtin_amdgcn_load_to_lds(p, q, 4, 0, 8);
}
