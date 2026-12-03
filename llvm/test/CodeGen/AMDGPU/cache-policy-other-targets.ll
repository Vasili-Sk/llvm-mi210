; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx1030 %s -o - | FileCheck %s --check-prefix=DLC
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx1100 %s -o - | FileCheck %s --check-prefix=DLC
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 %s -o - | FileCheck %s --check-prefix=SC
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx1030 -global-isel -global-isel-abort=1 %s -o - | FileCheck %s --check-prefix=DLC
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx1100 -global-isel -global-isel-abort=1 %s -o - | FileCheck %s --check-prefix=DLC
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 -global-isel -global-isel-abort=1 %s -o - | FileCheck %s --check-prefix=SC
; DLC: buffer_load_{{(dword|b32)}} {{.*}}dlc
; SC: buffer_load_dword
; The target-aware validation must not reinterpret other targets' aux operands.
declare i32 @llvm.amdgcn.raw.ptr.buffer.load.i32(ptr addrspace(8), i32, i32, i32 immarg)
define i32 @other(ptr addrspace(8) inreg %r, i32 %offset) {
  %v = call i32 @llvm.amdgcn.raw.ptr.buffer.load.i32(ptr addrspace(8) %r, i32 %offset, i32 0, i32 4)
  ret i32 %v
}
