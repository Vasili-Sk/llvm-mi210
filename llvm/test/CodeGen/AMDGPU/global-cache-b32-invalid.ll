; RUN: split-file %s %t
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/policy.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=POLICY
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/policy.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=POLICY
; RUN: llvm-as %t/policy.ll -o %t/policy.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/policy.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=POLICY
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 %t/target.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=TARGET
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 -global-isel -global-isel-abort=1 %t/target.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=TARGET
; RUN: not llvm-as %t/nonconstant.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=IMM
; RUN: not llvm-as %t/type.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=TYPE
; RUN: not llvm-as %t/space.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=TYPE
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/metadata.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=METADATA
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/metadata.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=METADATA
; RUN: llvm-as %t/target.ll -o %t/target.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 %t/target.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=TARGET
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 -global-isel -global-isel-abort=1 %t/target.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=TARGET
; RUN: llvm-as -disable-verify %t/nonconstant.ll -o %t/nonconstant.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/nonconstant.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=IMM
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/nonconstant.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=IMM
; RUN: llvm-as -disable-verify %t/type.ll -o %t/type.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/type.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=TYPE
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/type.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=TYPE
; RUN: llvm-as -disable-verify %t/space.ll -o %t/space.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/space.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=TYPE
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/space.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=TYPE
; POLICY: global cache b32 intrinsic requires policy from 0 to 3
; TARGET: global cache b32 intrinsic requires gfx90a
; IMM: immarg operand has non-immediate parameter
; TYPE: intrinsic {{(return|argument 0)}} type expected
; METADATA: global cache b32 intrinsic rejects nontemporal metadata

;--- policy.ll
declare void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32, i32 immarg)
define amdgpu_kernel void @bad(ptr addrspace(1) %p) {
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 42, i32 4)
  ret void
}
;--- target.ll
declare void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32, i32 immarg)
define amdgpu_kernel void @bad(ptr addrspace(1) %p) {
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 42, i32 0)
  ret void
}
;--- nonconstant.ll
declare i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1), i32 immarg)
define i32 @bad(ptr addrspace(1) %p, i32 %policy) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 %policy)
  ret i32 %v
}
;--- type.ll
declare i64 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1), i32 immarg)
define i64 @bad(ptr addrspace(1) %p) {
  %v = call i64 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
  ret i64 %v
}
;--- space.ll
declare i32 @llvm.amdgcn.global.load.cache.b32(ptr, i32 immarg)
define i32 @bad(ptr %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr %p, i32 0)
  ret i32 %v
}
;--- metadata.ll
declare void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32, i32 immarg)
define amdgpu_kernel void @bad(ptr addrspace(1) %p) {
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 42, i32 2), !nontemporal !0
  ret void
}
!0 = !{i32 1}
