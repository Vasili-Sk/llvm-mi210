; RUN: opt -S -passes=amdgpu-lower-buffer-fat-pointers %s | FileCheck %s --check-prefix=IR
; RUN: llc -mcpu=gfx90a %s -o - | FileCheck %s --check-prefix=ASM
; RUN: llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %s -o - | FileCheck %s --check-prefix=ASM
; RUN: llvm-as %s -o %t.bc
; RUN: llc -mcpu=gfx90a %t.bc -o - | FileCheck %s --check-prefix=ASM
; RUN: llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %t.bc -o - | FileCheck %s --check-prefix=ASM

target triple = "amdgcn-amd-amdhsa"
declare void @llvm.amdgcn.load.to.lds.p7(ptr addrspace(7), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)
; IR-LABEL: @fat7(
; IR: call void @llvm.amdgcn.raw.ptr.buffer.load.lds({{.*}}i32 8)
; ASM-LABEL: fat7:
; ASM: buffer_load_dword {{.*}}lds
define void @fat7(ptr addrspace(7) inreg %r, ptr addrspace(3) inreg %lds, i32 %offset) {
  %p = getelementptr i8, ptr addrspace(7) %r, i32 %offset
  call void @llvm.amdgcn.load.to.lds.p7(ptr addrspace(7) %p, ptr addrspace(3) %lds, i32 4, i32 0, i32 8)
  ret void
}
