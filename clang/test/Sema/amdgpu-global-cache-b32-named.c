// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -fsyntax-only -verify -verify-ignore-unexpected=note %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x c++ -fsyntax-only -verify -verify-ignore-unexpected=note %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -fsyntax-only -verify -verify-ignore-unexpected=note %s
#ifdef __HIP__
__attribute__((device))
#endif
void bad_tokens(const void *src, void *dst) {
  // Unknown and swapped selectors must not become valid policies.
  (void)__builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L1_STREAM, L2_NORMAL)); // expected-error {{undeclared identifier '__AMDCACHE_L1_L1_STREAM__'}}
  __builtin_amdgcn_global_store_cache_b32(dst, 0u, __AMDCACHE(L1_NORMAL, L2_NO_REUSE)); // expected-error {{undeclared identifier '__AMDCACHE_L2_L2_NO_REUSE__'}}
  (void)__builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L2_NORMAL, L2_NORMAL)); // expected-error {{undeclared identifier '__AMDCACHE_L1_L2_NORMAL__'}}
  __builtin_amdgcn_global_store_cache_b32(dst, 0u, __AMDCACHE(L1_NORMAL, L1_NORMAL)); // expected-error {{undeclared identifier '__AMDCACHE_L2_L1_NORMAL__'}}
  (void)__builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(0, L2_NORMAL)); // expected-error {{undeclared identifier '__AMDCACHE_L1_0__'}}
  (void)__builtin_amdgcn_global_load_cache_b32(src, __AMDCACHE(L1_NORMAL, L2_NORMAL + L2_STREAM)); // expected-error {{undeclared identifier '__AMDCACHE_L2_L2_NORMAL'}} expected-error {{undeclared identifier 'L2_STREAM__'}}
}
