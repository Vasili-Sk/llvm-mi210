// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -E %s -o /dev/null
// RUN: %clang_cc1 -triple amdgpu9.0a-amd-amdhsa -x c++ -E %s -o /dev/null
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -fcuda-is-device -E %s -o /dev/null
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx900 -DTEST_UNAVAILABLE -E %s -o /dev/null
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx942 -DTEST_UNAVAILABLE -E %s -o /dev/null
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx1100 -DTEST_UNAVAILABLE -E %s -o /dev/null
// RUN: %clang_cc1 -triple amdgcn-amd-amdhsa -target-cpu gfx90a -x hip -DTEST_UNAVAILABLE -E %s -o /dev/null
// RUN: %clang_cc1 -triple x86_64-unknown-linux-gnu -x hip -aux-triple amdgpu9.0a-amd-amdhsa -DTEST_UNAVAILABLE -E %s -o /dev/null

#if defined(L1_NORMAL) || defined(L1_NO_REUSE) || defined(L2_NORMAL) || defined(L2_STREAM)
#error cache selectors must not be predefined as bare macros
#endif

#ifdef TEST_UNAVAILABLE
#ifdef __AMDCACHE
#error __AMDCACHE must be absent for other architectures and HIP host code
#endif
#else
#ifndef __AMDCACHE
#error __AMDCACHE must be predefined for gfx90a device code
#endif
#if __AMDCACHE(L1_NORMAL, L2_NORMAL) != 0
#error wrong normal policy
#endif
#if __AMDCACHE(L1_NO_REUSE, L2_NORMAL) != 1
#error wrong L1 no-reuse policy
#endif
#if __AMDCACHE(L1_NORMAL, L2_STREAM) != 2
#error wrong L2 streaming policy
#endif
#if __AMDCACHE(L1_NO_REUSE, L2_STREAM) != 3
#error wrong combined policy
#endif
#endif
