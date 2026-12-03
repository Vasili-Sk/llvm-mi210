// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -Wall -Wextra -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -Wall -Wextra -fsyntax-only -verify %s
#ifdef __HIP__
#define DEVICE __attribute__((device))
#define STORAGE
#else
#define DEVICE
#define STORAGE __attribute__((address_space(1)))
#endif
#define GLOBAL __attribute__((address_space(1)))

DEVICE STORAGE unsigned char data[16] __attribute__((aligned(4)));
DEVICE STORAGE unsigned char weak_alignment[8] __attribute__((aligned(1)));

DEVICE void known_offsets(void) {
  (void)__builtin_amdgcn_global_load_cache_b32(data + 1, 2); // expected-error {{requires four-byte alignment}}
  (void)__builtin_amdgcn_global_load_cache_b32(data + 2, 2); // expected-error {{requires four-byte alignment}}
  (void)__builtin_amdgcn_global_load_cache_b32(data + 3, 2); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_store_cache_b32(data + 1, 42u, 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_store_cache_b32(data + 2, 42u, 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_store_cache_b32(data + 3, 42u, 0); // expected-error {{requires four-byte alignment}}
  (void)__builtin_amdgcn_global_load_cache_b32((const GLOBAL void *)(data + 1), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_store_cache_b32((GLOBAL void *)(data + 3), 0u, 3); // expected-error {{requires four-byte alignment}}
  (void)__builtin_amdgcn_global_load_cache_b32((const void *)(data + 2), 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_store_cache_b32((void *)(data + 1), 0u, 3); // expected-error {{requires four-byte alignment}}
  // Keep qualifier diagnostics before the alignment check.
  (void)__builtin_amdgcn_global_load_cache_b32((volatile void *)(data + 1), 0); // expected-error {{rejects volatile and atomic pointees}}
  __builtin_amdgcn_global_store_cache_b32((const void *)(data + 1), 0u, 0); // expected-error {{rejects const store pointees}}
  // Byte offsets must include the pointee-size scale and array subscript.
  (void)__builtin_amdgcn_global_load_cache_b32((GLOBAL unsigned short *)data + 1, 0); // expected-error {{requires four-byte alignment}}
  __builtin_amdgcn_global_store_cache_b32(&data[2], 0u, 0); // expected-error {{requires four-byte alignment}}

  (void)__builtin_amdgcn_global_load_cache_b32(data, 0);
  (void)__builtin_amdgcn_global_load_cache_b32(data + 4, 2);
  __builtin_amdgcn_global_store_cache_b32(data, 42u, 0);
  __builtin_amdgcn_global_store_cache_b32((void *)(data + 4), 42u, 0);
  // Alignment 1 does not prove the address is misaligned to 4.
  (void)__builtin_amdgcn_global_load_cache_b32(weak_alignment + 1, 0);
  __builtin_amdgcn_global_store_cache_b32(weak_alignment + 2, 0u, 0);
}

DEVICE void unknown_addresses(unsigned char *p, unsigned offset) {
  (void)__builtin_amdgcn_global_load_cache_b32(p, 0);
  __builtin_amdgcn_global_store_cache_b32(p + 1, 0u, 0);
  (void)__builtin_amdgcn_global_load_cache_b32(data + offset, 2);
  // Integer pointer values do not supply a declared object alignment.
  (void)__builtin_amdgcn_global_load_cache_b32((const void *)5, 0);
  // Do not fold away side effects to diagnose an otherwise known address.
  (void)__builtin_amdgcn_global_load_cache_b32((++offset, data + 1), 2);
  __builtin_amdgcn_global_store_cache_b32((++offset, data + 3), 0u, 2);
}
