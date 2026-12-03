; RUN: not llc -mcpu=gfx90a %s -o /dev/null 2>&1 | FileCheck %s
; RUN: not llc -mcpu=gfx90a -O0 %s -o /dev/null 2>&1 | FileCheck %s
; RUN: not llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %s -o /dev/null 2>&1 | FileCheck %s
; RUN: not llc -enable-new-pm -mcpu=gfx90a %s -o /dev/null 2>&1 | FileCheck %s
; RUN: llvm-as %s -o %t.bc
; RUN: not llc -mcpu=gfx90a %t.bc -o /dev/null 2>&1 | FileCheck %s
; RUN: not llc -mcpu=gfx90a -global-isel -global-isel-abort=1 %t.bc -o /dev/null 2>&1 | FileCheck %s
; CHECK: gfx90a load to LDS does not support address space 9
; Preserve the unsupported-route reproducer, including policy zero and AS9 GEP.
; The released backend asserts in DAG or fails to legalize the GEP in strict GI.
target triple = "amdgcn-amd-amdhsa"
@tile = internal addrspace(3) global [64 x i32] undef, align 4
declare ptr addrspace(9) @llvm.amdgcn.make.buffer.rsrc.p9.p1.i64(ptr addrspace(1), i16, i64, i32)
declare void @llvm.amdgcn.load.to.lds.p9(ptr addrspace(9), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)
declare i32 @llvm.amdgcn.workitem.id.x()
define amdgpu_kernel void @as9(ptr addrspace(1) %src) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %offset = shl i32 %i, 2
  %r = call ptr addrspace(9) @llvm.amdgcn.make.buffer.rsrc.p9.p1.i64(ptr addrspace(1) %src, i16 0, i64 256, i32 131072)
  %q = getelementptr i8, ptr addrspace(9) %r, i32 %offset
  call void @llvm.amdgcn.load.to.lds.p9(ptr addrspace(9) %q, ptr addrspace(3) @tile, i32 4, i32 0, i32 0)
  ret void
}
