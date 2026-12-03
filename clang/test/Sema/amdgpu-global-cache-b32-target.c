// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx900 -fsyntax-only -verify %s
void test(unsigned *p) {
  __builtin_amdgcn_global_load_cache_b32(p, 0); // expected-error {{requires gfx90a}}
  __builtin_amdgcn_global_store_cache_b32(p, 0, 0); // expected-error {{requires gfx90a}}
}
