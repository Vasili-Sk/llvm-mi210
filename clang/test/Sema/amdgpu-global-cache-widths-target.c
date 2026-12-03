// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx942 -fsyntax-only -verify %s
void bad(void *p) {
  __builtin_amdgcn_global_load_cache_b8(p, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_store_cache_b8(p, 0, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_load_cache_b16(p, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_store_cache_b16(p, 0, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_load_cache_b64(p, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_store_cache_b64(p, 0, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_load_cache_b96(p, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_store_cache_b96(p, 0, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_load_cache_b128(p, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_store_cache_b128(p, 0, 0); // expected-error {{requires gfx90a}}
}
