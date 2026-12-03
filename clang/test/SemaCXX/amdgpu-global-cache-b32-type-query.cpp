// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -fsyntax-only -verify %s
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -fsyntax-only -verify %s
// expected-no-diagnostics

using result_type =
    decltype(__builtin_amdgcn_global_load_cache_b32((const void *)0, 2));
using store_type =
    decltype(__builtin_amdgcn_global_store_cache_b32((void *)0, 42u, 0));
static_assert(__is_same(result_type, unsigned));
static_assert(__is_same(store_type, void));

// Nondependent calls must also work outside a function in a template.
template <class T> struct Nondependent {
  using Load = decltype(__builtin_amdgcn_global_load_cache_b32(
      (const void *)0, 0));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b32(
      (void *)0, 0u, 3));
};
static_assert(__is_same(Nondependent<int>::Load, unsigned));
static_assert(__is_same(Nondependent<int>::Store, void));

// Check dependent pointer and policy arguments at instantiation.
template <class T, unsigned Policy> struct Dependent {
  using Load = decltype(__builtin_amdgcn_global_load_cache_b32(
      (const T *)0, Policy));
  using Store = decltype(__builtin_amdgcn_global_store_cache_b32(
      (T *)0, 0u, Policy));
};
static_assert(__is_same(Dependent<float, 1>::Load, unsigned));
static_assert(__is_same(Dependent<float, 1>::Store, void));
static_assert(__is_same(Dependent<void, 2>::Load, unsigned));
static_assert(__is_same(Dependent<void, 2>::Store, void));
