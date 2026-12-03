// RUN: %clang_cc1 -triple amdgpu9.0a-amd-amdhsa -fsyntax-only -verify -verify-ignore-unexpected=note %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -fsyntax-only -verify -verify-ignore-unexpected=note %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -fsyntax-only -verify -verify-ignore-unexpected=note %s
#ifdef __HIP__
#define DEVICE __attribute__((device))
#else
#define DEVICE
#endif
typedef unsigned u2 __attribute__((ext_vector_type(2)));
typedef unsigned u3 __attribute__((ext_vector_type(3)));
typedef unsigned u4 __attribute__((ext_vector_type(4)));
DEVICE void bad(void *p, const void *c, volatile int *v, _Atomic(int) *a, int policy, int __attribute__((address_space(3))) *lds) {
  __builtin_amdgcn_global_load_cache_b8(c, 0);
  __builtin_amdgcn_global_store_cache_b8(c, (unsigned char){0}, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b8(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b8(v, (unsigned char){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b8(a, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b8(a, (unsigned char){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b8(lds, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b8(p, policy); // expected-error {{constant expression}}
  __builtin_amdgcn_global_load_cache_b8(p, 4); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b8(p, (unsigned char){0}, 16); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b8(p, 0x100000000ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b8(p, (unsigned char){0}, 0x100000003ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b8(p, -1); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b8(p, 0.0); // expected-error {{requires an integer constant policy}}
  __builtin_amdgcn_global_load_cache_b16(c, 0);
  __builtin_amdgcn_global_store_cache_b16(c, (unsigned short){0}, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b16(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b16(v, (unsigned short){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b16(a, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b16(a, (unsigned short){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b16(lds, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b16(p, policy); // expected-error {{constant expression}}
  __builtin_amdgcn_global_load_cache_b16(p, 4); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b16(p, (unsigned short){0}, 16); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b16(p, 0x100000000ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b16(p, (unsigned short){0}, 0x100000003ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b16(p, -1); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b16(p, 0.0); // expected-error {{requires an integer constant policy}}
  __builtin_amdgcn_global_load_cache_b64(c, 0);
  __builtin_amdgcn_global_store_cache_b64(c, (u2){0}, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b64(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b64(v, (u2){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b64(a, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b64(a, (u2){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b64(lds, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b64(p, policy); // expected-error {{constant expression}}
  __builtin_amdgcn_global_load_cache_b64(p, 4); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b64(p, (u2){0}, 16); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b64(p, 0x100000000ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b64(p, (u2){0}, 0x100000003ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b64(p, -1); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b64(p, 0.0); // expected-error {{requires an integer constant policy}}
  __builtin_amdgcn_global_load_cache_b96(c, 0);
  __builtin_amdgcn_global_store_cache_b96(c, (u3){0}, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b96(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b96(v, (u3){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b96(a, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b96(a, (u3){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b96(lds, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b96(p, policy); // expected-error {{constant expression}}
  __builtin_amdgcn_global_load_cache_b96(p, 4); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b96(p, (u3){0}, 16); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b96(p, 0x100000000ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b96(p, (u3){0}, 0x100000003ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b96(p, -1); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b96(p, 0.0); // expected-error {{requires an integer constant policy}}
  __builtin_amdgcn_global_load_cache_b128(c, 0);
  __builtin_amdgcn_global_store_cache_b128(c, (u4){0}, 0); // expected-error {{rejects const store pointees}}
  __builtin_amdgcn_global_load_cache_b128(v, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b128(v, (u4){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b128(a, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b128(a, (u4){0}, 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_load_cache_b128(lds, 0); // expected-error {{requires address space 0 or 1}}
  __builtin_amdgcn_global_load_cache_b128(p, policy); // expected-error {{constant expression}}
  __builtin_amdgcn_global_load_cache_b128(p, 4); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b128(p, (u4){0}, 16); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b128(p, 0x100000000ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_store_cache_b128(p, (u4){0}, 0x100000003ULL); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b128(p, -1); // expected-error {{requires policy from 0 to 3}}
  __builtin_amdgcn_global_load_cache_b128(p, 0.0); // expected-error {{requires an integer constant policy}}
}
#ifdef __HIP__
DEVICE char data[64] __attribute__((aligned(16)));
#else
char __attribute__((address_space(1))) data[64] __attribute__((aligned(16)));
#endif
DEVICE void offsets(unsigned i, void *unknown) {
  __builtin_amdgcn_global_load_cache_b8((const void *)(data + 0), 0);
  __builtin_amdgcn_global_load_cache_b8((const void *)(data + 1), 0);
  __builtin_amdgcn_global_load_cache_b8((const void *)(data + 2), 0);
  __builtin_amdgcn_global_load_cache_b8((const void *)(data + 3), 0);
  __builtin_amdgcn_global_load_cache_b8((const void *)(data + 4), 0);
  __builtin_amdgcn_global_load_cache_b8((const void *)(data + 12), 0);
  __builtin_amdgcn_global_load_cache_b8(unknown, 0);
  __builtin_amdgcn_global_load_cache_b8(data + i++, 0);
  __builtin_amdgcn_global_load_cache_b16((const void *)(data + 0), 0);
  __builtin_amdgcn_global_load_cache_b16((const void *)(data + 1), 0); // expected-error {{requires two-byte alignment}}
  __builtin_amdgcn_global_load_cache_b16((const void *)(data + 2), 0);
  __builtin_amdgcn_global_load_cache_b16((const void *)(data + 3), 0); // expected-error {{requires two-byte alignment}}
  __builtin_amdgcn_global_load_cache_b16((const void *)(data + 4), 0);
  __builtin_amdgcn_global_load_cache_b16((const void *)(data + 12), 0);
  __builtin_amdgcn_global_load_cache_b16(unknown, 0);
  __builtin_amdgcn_global_load_cache_b16(data + i++, 0);
  __builtin_amdgcn_global_load_cache_b64((const void *)(data + 0), 0);
  __builtin_amdgcn_global_load_cache_b64((const void *)(data + 1), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b64((const void *)(data + 2), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b64((const void *)(data + 3), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b64((const void *)(data + 4), 0);
  __builtin_amdgcn_global_load_cache_b64((const void *)(data + 12), 0);
  __builtin_amdgcn_global_load_cache_b64(unknown, 0);
  __builtin_amdgcn_global_load_cache_b64(data + i++, 0);
  __builtin_amdgcn_global_load_cache_b96((const void *)(data + 0), 0);
  __builtin_amdgcn_global_load_cache_b96((const void *)(data + 1), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b96((const void *)(data + 2), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b96((const void *)(data + 3), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b96((const void *)(data + 4), 0);
  __builtin_amdgcn_global_load_cache_b96((const void *)(data + 12), 0);
  __builtin_amdgcn_global_load_cache_b96(unknown, 0);
  __builtin_amdgcn_global_load_cache_b96(data + i++, 0);
  __builtin_amdgcn_global_load_cache_b128((const void *)(data + 0), 0);
  __builtin_amdgcn_global_load_cache_b128((const void *)(data + 1), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b128((const void *)(data + 2), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b128((const void *)(data + 3), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_load_cache_b128((const void *)(data + 4), 0);
  __builtin_amdgcn_global_load_cache_b128((const void *)(data + 12), 0);
  __builtin_amdgcn_global_load_cache_b128(unknown, 0);
  __builtin_amdgcn_global_load_cache_b128(data + i++, 0);
}
