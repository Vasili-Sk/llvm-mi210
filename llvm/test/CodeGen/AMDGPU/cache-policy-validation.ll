; RUN: split-file %s %t
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/raw.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=RAW
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/raw.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=RAW
; RUN: llvm-as %t/scalar.ll -o %t/scalar.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/scalar.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=SCALAR
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/scalar.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=SCALAR
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/legacy.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=LEGACY
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/legacy.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=LEGACY
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/atomic.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=ATOMIC
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/atomic.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=ATOMIC
; RUN: llvm-as %t/query.ll -o %t/query.bc
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/query.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=QUERY
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/query.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=QUERY
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/getlod.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=GETLOD
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/getlod.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=GETLOD
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a %t/base.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=BASE
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/base.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=BASE
; RUN: llvm-as %t/wrap-global.ll -o %t/wrap-global.bc
; RUN: llvm-as %t/wrap-flat.ll -o %t/wrap-flat.bc
; RUN: not llc -mcpu=gfx90a %t/wrap-global.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/wrap-global.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a %t/wrap-global.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/wrap-global.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a %t/wrap-flat.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/wrap-flat.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a %t/wrap-flat.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; RUN: not llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %t/wrap-flat.bc -o /dev/null 2>&1 | FileCheck %s --check-prefix=WRAP
; WRAP: gfx90a cache policy has unsupported bits for llvm.amdgcn.load.to.lds
; QUERY: gfx90a cache policy has unsupported bits for llvm.amdgcn.image.getresinfo
; GETLOD: gfx90a cache policy has unsupported bits for llvm.amdgcn.image.getlod
; BASE: gfx90a cache policy has unsupported bits for llvm.amdgcn.global.load.lds.base
; RAW: gfx90a cache policy has unsupported bits for llvm.amdgcn.raw.ptr.buffer.load.i32
; SCALAR: gfx90a cache policy has unsupported bits for llvm.amdgcn.ptr.s.buffer.load.i32
; LEGACY: gfx90a cache policy has unsupported bits for llvm.amdgcn.s.buffer.load.i32
; ATOMIC: gfx90a cache policy has unsupported bits for llvm.amdgcn.raw.ptr.buffer.atomic.add.i32

;--- raw.ll
declare i32 @llvm.amdgcn.raw.ptr.buffer.load.i32(ptr addrspace(8), i32, i32, i32 immarg)
define i32 @raw(ptr addrspace(8) inreg %r, i32 %offset) {
  %v = call i32 @llvm.amdgcn.raw.ptr.buffer.load.i32(ptr addrspace(8) %r, i32 %offset, i32 0, i32 4)
  ret i32 %v
}
;--- scalar.ll
declare i32 @llvm.amdgcn.ptr.s.buffer.load.i32(ptr addrspace(8), i32, i32 immarg)
define i32 @scalar(ptr addrspace(8) inreg %r, i32 %offset) {
  %v = call i32 @llvm.amdgcn.ptr.s.buffer.load.i32(ptr addrspace(8) %r, i32 %offset, i32 2)
  ret i32 %v
}
;--- legacy.ll
declare i32 @llvm.amdgcn.s.buffer.load.i32(<4 x i32>, i32, i32 immarg)
define i32 @legacy(<4 x i32> inreg %r) {
  %v = call i32 @llvm.amdgcn.s.buffer.load.i32(<4 x i32> %r, i32 0, i32 16)
  ret i32 %v
}
;--- atomic.ll
declare i32 @llvm.amdgcn.raw.ptr.buffer.atomic.add.i32(i32, ptr addrspace(8), i32, i32, i32 immarg)
define i32 @atomic(ptr addrspace(8) inreg %r, i32 %offset) {
  %v = call i32 @llvm.amdgcn.raw.ptr.buffer.atomic.add.i32(i32 1, ptr addrspace(8) %r, i32 %offset, i32 0, i32 1)
  ret i32 %v
}

;--- query.ll
declare <4 x float> @llvm.amdgcn.image.getresinfo.2d.v4f32.i32(i32 immarg, i32, <8 x i32>, i32 immarg, i32 immarg)
define <4 x float> @query(<8 x i32> inreg %r, i32 %mip) {
  %v = call <4 x float> @llvm.amdgcn.image.getresinfo.2d.v4f32.i32(i32 15, i32 %mip, <8 x i32> %r, i32 0, i32 -2147483648)
  ret <4 x float> %v
}
;--- getlod.ll
declare <4 x float> @llvm.amdgcn.image.getlod.2d.v4f32.f32(i32 immarg, float, float, <8 x i32>, <4 x i32>, i1 immarg, i32 immarg, i32 immarg)
define <4 x float> @getlod(<8 x i32> inreg %r, <4 x i32> inreg %s, float %x) {
  %v = call <4 x float> @llvm.amdgcn.image.getlod.2d.v4f32.f32(i32 15, float %x, float 0.0, <8 x i32> %r, <4 x i32> %s, i1 true, i32 0, i32 -2147483648)
  ret <4 x float> %v
}
;--- base.ll
declare void @llvm.amdgcn.global.load.lds.base(ptr addrspace(1), i32, ptr addrspace(3), i32 immarg, i32 immarg)
define void @base(ptr addrspace(1) inreg %r, i32 %offset, ptr addrspace(3) inreg %lds) {
  call void @llvm.amdgcn.global.load.lds.base(ptr addrspace(1) %r, i32 %offset, ptr addrspace(3) %lds, i32 4, i32 4)
  ret void
}

;--- wrap-global.ll
target triple = "amdgcn-amd-amdhsa"
declare void @llvm.amdgcn.load.to.lds.p1(ptr addrspace(1), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)
define void @wrapper(ptr addrspace(1) %r, ptr addrspace(3) inreg %lds) {
  call void @llvm.amdgcn.load.to.lds.p1(ptr addrspace(1) %r, ptr addrspace(3) %lds, i32 4, i32 0, i32 8)
  ret void
}

;--- wrap-flat.ll
target triple = "amdgcn-amd-amdhsa"
declare void @llvm.amdgcn.load.to.lds.p0(ptr, ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)
define void @wrapper(ptr %r, ptr addrspace(3) inreg %lds) {
  call void @llvm.amdgcn.load.to.lds.p0(ptr %r, ptr addrspace(3) %lds, i32 4, i32 0, i32 8)
  ret void
}
