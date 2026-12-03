// RUN: %clang_cc1 -triple amdgpu9.0a-amd-amdhsa -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -fsyntax-only -verify %s
// expected-no-diagnostics
typedef unsigned u2 __attribute__((ext_vector_type(2)));
typedef unsigned u3 __attribute__((ext_vector_type(3)));
typedef unsigned u4 __attribute__((ext_vector_type(4)));
using result8 = decltype(__builtin_amdgcn_global_load_cache_b8((const void *)0, __AMDCACHE(L1_NORMAL, L2_STREAM)));
static_assert(__is_same(result8, unsigned char));
using store8 = decltype(__builtin_amdgcn_global_store_cache_b8((void *)0, (unsigned char)0, 0));
static_assert(__is_same(store8, void));
template <class T, unsigned P> struct Query8 {
  using Nondependent = decltype(__builtin_amdgcn_global_load_cache_b8((const void *)0, 0));
  using Load = decltype(__builtin_amdgcn_global_load_cache_b8((const T *)0, P));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b8((T *)0, (unsigned char)0, P));
};
static_assert(__is_same(Query8<float, 1>::Nondependent, unsigned char));
static_assert(__is_same(Query8<float, 1>::Load, unsigned char));
static_assert(__is_same(Query8<void, 2>::Load, unsigned char));
static_assert(__is_same(Query8<void, 3>::Store, void));
using result16 = decltype(__builtin_amdgcn_global_load_cache_b16((const void *)0, __AMDCACHE(L1_NORMAL, L2_STREAM)));
static_assert(__is_same(result16, unsigned short));
using store16 = decltype(__builtin_amdgcn_global_store_cache_b16((void *)0, (unsigned short)0, 0));
static_assert(__is_same(store16, void));
template <class T, unsigned P> struct Query16 {
  using Nondependent = decltype(__builtin_amdgcn_global_load_cache_b16((const void *)0, 0));
  using Load = decltype(__builtin_amdgcn_global_load_cache_b16((const T *)0, P));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b16((T *)0, (unsigned short)0, P));
};
static_assert(__is_same(Query16<float, 1>::Nondependent, unsigned short));
static_assert(__is_same(Query16<float, 1>::Load, unsigned short));
static_assert(__is_same(Query16<void, 2>::Load, unsigned short));
static_assert(__is_same(Query16<void, 3>::Store, void));
using result64 = decltype(__builtin_amdgcn_global_load_cache_b64((const void *)0, __AMDCACHE(L1_NORMAL, L2_STREAM)));
static_assert(__is_same(result64, u2));
using store64 = decltype(__builtin_amdgcn_global_store_cache_b64((void *)0, u2{}, 0));
static_assert(__is_same(store64, void));
template <class T, unsigned P> struct Query64 {
  using Nondependent = decltype(__builtin_amdgcn_global_load_cache_b64((const void *)0, 0));
  using Load = decltype(__builtin_amdgcn_global_load_cache_b64((const T *)0, P));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b64((T *)0, u2{}, P));
};
static_assert(__is_same(Query64<float, 1>::Nondependent, u2));
static_assert(__is_same(Query64<float, 1>::Load, u2));
static_assert(__is_same(Query64<void, 2>::Load, u2));
static_assert(__is_same(Query64<void, 3>::Store, void));
using result96 = decltype(__builtin_amdgcn_global_load_cache_b96((const void *)0, __AMDCACHE(L1_NORMAL, L2_STREAM)));
static_assert(__is_same(result96, u3));
using store96 = decltype(__builtin_amdgcn_global_store_cache_b96((void *)0, u3{}, 0));
static_assert(__is_same(store96, void));
template <class T, unsigned P> struct Query96 {
  using Nondependent = decltype(__builtin_amdgcn_global_load_cache_b96((const void *)0, 0));
  using Load = decltype(__builtin_amdgcn_global_load_cache_b96((const T *)0, P));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b96((T *)0, u3{}, P));
};
static_assert(__is_same(Query96<float, 1>::Nondependent, u3));
static_assert(__is_same(Query96<float, 1>::Load, u3));
static_assert(__is_same(Query96<void, 2>::Load, u3));
static_assert(__is_same(Query96<void, 3>::Store, void));
using result128 = decltype(__builtin_amdgcn_global_load_cache_b128((const void *)0, __AMDCACHE(L1_NORMAL, L2_STREAM)));
static_assert(__is_same(result128, u4));
using store128 = decltype(__builtin_amdgcn_global_store_cache_b128((void *)0, u4{}, 0));
static_assert(__is_same(store128, void));
template <class T, unsigned P> struct Query128 {
  using Nondependent = decltype(__builtin_amdgcn_global_load_cache_b128((const void *)0, 0));
  using Load = decltype(__builtin_amdgcn_global_load_cache_b128((const T *)0, P));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b128((T *)0, u4{}, P));
};
static_assert(__is_same(Query128<float, 1>::Nondependent, u4));
static_assert(__is_same(Query128<float, 1>::Load, u4));
static_assert(__is_same(Query128<void, 2>::Load, u4));
static_assert(__is_same(Query128<void, 3>::Store, void));
