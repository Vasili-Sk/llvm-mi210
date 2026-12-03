// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -fsyntax-only -verify=expected,hip %s
#ifdef __HIP__
__attribute__((device))
#endif
void test(int *p, const int *c, volatile int *v, _Atomic(int) *a,
          int __attribute__((address_space(3))) *lds,
          int __attribute__((address_space(5))) *priv,
          const int __attribute__((address_space(4))) *constant,
          void (*fn)(void), int policy, // hip-note {{declared here}}
          int __attribute__((address_space(8))) *resource) {
  __builtin_amdgcn_global_store_cache_b32(c, 0, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b32(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b32(v, 0, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b32(a, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b32(a, 0, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b32(lds, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b32(priv, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b32(constant, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b32(resource, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b32(fn, 0); // expected-error {{requires an object pointer}}
  __builtin_amdgcn_global_load_cache_b32(42, 0); // expected-error {{requires an object pointer}}
  __builtin_amdgcn_global_load_cache_b32(p, policy); // expected-error {{constant expression}} hip-note {{function parameter}}
  __builtin_amdgcn_global_load_cache_b32(p, -1); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b32(p, 4); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b32(p, 16); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b32(p, 0, 0x80000000u); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b32(p, 2.0); // expected-error {{requires an integer constant policy}}
  __builtin_amdgcn_global_load_cache_b32(p); // expected-error {{too few arguments}}
}

#ifdef __HIP__
__attribute__((device))
#endif
void void_storage(const void *c, volatile void *v,
                  volatile void __attribute__((address_space(1))) *gv,
                  void __attribute__((address_space(3))) *lds) {
  __builtin_amdgcn_global_store_cache_b32(c, 0, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b32(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b32(v, 0, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b32(gv, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b32(lds, 0); // expected-error {{requires address space 0 or 1}}
}
