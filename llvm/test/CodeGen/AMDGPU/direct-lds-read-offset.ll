; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -O2 < %s | FileCheck %s
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -O2 -global-isel -global-isel-abort=1 < %s | FileCheck %s
; A C-level LDS read of the word after a direct-to-LDS store is repaired with a
; second read. Both reads must use the offset of the original read; a repaired
; read at offset 0 returns another LDS word.

@lds = internal addrspace(3) global [256 x i32] undef, align 4
declare void @llvm.amdgcn.global.load.lds(ptr addrspace(1), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)
declare i32 @llvm.amdgcn.workitem.id.x()

; CHECK-LABEL: read_offset4:
; CHECK: global_load_dword v[[ADDR:[0-9]+]], s[{{[0-9]+:[0-9]+}}] lds
; CHECK-NEXT: v_mov_b32_e32 v[[SCRATCH:[0-9]+]], v[[ADDR]]
; CHECK-NEXT: s_waitcnt vmcnt(0)
; CHECK-NEXT: ds_read_b32 v{{[0-9]+}}, v[[ADDR]] offset:4
; CHECK-NEXT: ds_read_b32 v[[SCRATCH]], v[[SCRATCH]] offset:4
; CHECK-NEXT: s_waitcnt lgkmcnt(0)
define amdgpu_kernel void @read_offset4(ptr addrspace(1) %src, ptr addrspace(1) %out) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %g = getelementptr i32, ptr addrspace(1) %src, i32 %i
  %l = getelementptr i32, ptr addrspace(3) @lds, i32 %i
  call void @llvm.amdgcn.global.load.lds(ptr addrspace(1) %g, ptr addrspace(3) %l, i32 4, i32 0, i32 0)
  %q = getelementptr i32, ptr addrspace(3) %l, i32 1
  %v = load i32, ptr addrspace(3) %q, align 4
  %o = getelementptr i32, ptr addrspace(1) %out, i32 %i
  store i32 %v, ptr addrspace(1) %o, align 4
  ret void
}
