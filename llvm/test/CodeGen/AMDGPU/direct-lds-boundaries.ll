; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -O2 < %s | FileCheck %s
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -O2 -global-isel -global-isel-abort=1 < %s | FileCheck %s
; A repaired LDS read must run before any event that can move it away from the
; state of the original read: a generic store that can address LDS, a barrier,
; or an opaque inline assembly block.

declare void @llvm.amdgcn.global.load.lds(ptr addrspace(1), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)
declare i32 @llvm.amdgcn.workitem.id.x()
declare void @llvm.amdgcn.s.barrier()

@lds = internal addrspace(3) global [64 x i32] undef

; CHECK-LABEL: flat_store_after_read:
; CHECK: global_load_dword v[[ADDR:[0-9]+]], s[{{[0-9]+:[0-9]+}}] lds
; CHECK: v_mov_b32_e32 v[[SCRATCH:[0-9]+]], v[[ADDR]]
; CHECK: ds_read_b32 v{{[0-9]+}}, v[[ADDR]] offset:4
; CHECK: ds_read_b32 v[[SCRATCH]], v[[SCRATCH]] offset:4
; CHECK: v_mov_b32_e32 v{{[0-9]+}}, v[[SCRATCH]]
; CHECK: flat_store_dword
define amdgpu_kernel void @flat_store_after_read(ptr addrspace(1) %src, ptr addrspace(1) %out) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %g = getelementptr i32, ptr addrspace(1) %src, i32 %i
  %l = getelementptr i32, ptr addrspace(3) @lds, i32 %i
  call void @llvm.amdgcn.global.load.lds(ptr addrspace(1) %g, ptr addrspace(3) %l, i32 4, i32 0, i32 0)
  %q = getelementptr i32, ptr addrspace(3) %l, i32 1
  %v = load volatile i32, ptr addrspace(3) %q
  %generic = addrspacecast ptr addrspace(3) %q to ptr
  store volatile i32 7, ptr %generic
  %o = getelementptr i32, ptr addrspace(1) %out, i32 %i
  store i32 %v, ptr addrspace(1) %o
  ret void
}

; CHECK-LABEL: barrier_after_read:
; CHECK: global_load_dword v[[ADDR:[0-9]+]], s[{{[0-9]+:[0-9]+}}] lds
; CHECK: v_mov_b32_e32 v[[SCRATCH:[0-9]+]], v[[ADDR]]
; CHECK: ds_read_b32 v{{[0-9]+}}, v[[ADDR]] offset:4
; CHECK: ds_read_b32 v[[SCRATCH]], v[[SCRATCH]] offset:4
; CHECK: v_mov_b32_e32 v{{[0-9]+}}, v[[SCRATCH]]
; CHECK: s_barrier
define amdgpu_kernel void @barrier_after_read(ptr addrspace(1) %src, ptr addrspace(1) %out) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %g = getelementptr i32, ptr addrspace(1) %src, i32 %i
  %l = getelementptr i32, ptr addrspace(3) @lds, i32 %i
  call void @llvm.amdgcn.global.load.lds(ptr addrspace(1) %g, ptr addrspace(3) %l, i32 4, i32 0, i32 0)
  %q = getelementptr i32, ptr addrspace(3) %l, i32 1
  %v = load volatile i32, ptr addrspace(3) %q
  call void @llvm.amdgcn.s.barrier()
  %o = getelementptr i32, ptr addrspace(1) %out, i32 %i
  store i32 %v, ptr addrspace(1) %o
  ret void
}

; CHECK-LABEL: inline_asm_after_read:
; CHECK: global_load_dword v[[ADDR:[0-9]+]], s[{{[0-9]+:[0-9]+}}] lds
; CHECK: v_mov_b32_e32 v[[SCRATCH:[0-9]+]], v[[ADDR]]
; CHECK: ds_read_b32 v{{[0-9]+}}, v[[ADDR]] offset:4
; CHECK: ds_read_b32 v[[SCRATCH]], v[[SCRATCH]] offset:4
; CHECK: v_mov_b32_e32 v{{[0-9]+}}, v[[SCRATCH]]
; CHECK: s_barrier
define amdgpu_kernel void @inline_asm_after_read(ptr addrspace(1) %src, ptr addrspace(1) %out) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %g = getelementptr i32, ptr addrspace(1) %src, i32 %i
  %l = getelementptr i32, ptr addrspace(3) @lds, i32 %i
  call void @llvm.amdgcn.global.load.lds(ptr addrspace(1) %g, ptr addrspace(3) %l, i32 4, i32 0, i32 0)
  %q = getelementptr i32, ptr addrspace(3) %l, i32 1
  %v = load volatile i32, ptr addrspace(3) %q
  call void asm sideeffect "s_barrier", ""()
  %o = getelementptr i32, ptr addrspace(1) %out, i32 %i
  store i32 %v, ptr addrspace(1) %o
  ret void
}

; A 64-bit read of the written slot is re-issued as well.
; CHECK-LABEL: read_b64_after_load:
; CHECK: global_load_dwordx4 v[[ADDR:[0-9]+]], s[{{[0-9]+:[0-9]+}}] lds
; CHECK: v_mov_b32_e32 v[[ASCRATCH:[0-9]+]], v[[ADDR]]
; CHECK: ds_read_b64 {{v\[[0-9]+:[0-9]+\]}}, v[[ADDR]] offset:8
; CHECK: ds_read_b64 {{v\[[0-9]+:[0-9]+\]}}, v[[ASCRATCH]] offset:8
define amdgpu_kernel void @read_b64_after_load(ptr addrspace(1) %src, ptr addrspace(1) %out) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %g = getelementptr i32, ptr addrspace(1) %src, i32 %i
  %l = getelementptr i32, ptr addrspace(3) @lds, i32 %i
  call void @llvm.amdgcn.global.load.lds(ptr addrspace(1) %g, ptr addrspace(3) %l, i32 16, i32 0, i32 0)
  %q = getelementptr i64, ptr addrspace(3) %l, i32 1
  %v = load volatile i64, ptr addrspace(3) %q, align 8
  %o = getelementptr i64, ptr addrspace(1) %out, i32 %i
  store i64 %v, ptr addrspace(1) %o
  ret void
}

; A wide direct load also starts the hazard.
; CHECK-LABEL: wide_load_after_load:
; CHECK: global_load_dwordx4 v[[ADDR2:[0-9]+]], s[{{[0-9]+:[0-9]+}}] lds
; CHECK: v_mov_b32_e32 v[[ASCRATCH2:[0-9]+]], v[[ADDR2]]
; CHECK: ds_read_b32 v{{[0-9]+}}, v[[ADDR2]] offset:4
; CHECK: ds_read_b32 v{{[0-9]+}}, v[[ASCRATCH2]] offset:4
define amdgpu_kernel void @wide_load_after_load(ptr addrspace(1) %src, ptr addrspace(1) %out) {
  %i = call i32 @llvm.amdgcn.workitem.id.x()
  %g = getelementptr i32, ptr addrspace(1) %src, i32 %i
  %l = getelementptr i32, ptr addrspace(3) @lds, i32 %i
  call void @llvm.amdgcn.global.load.lds(ptr addrspace(1) %g, ptr addrspace(3) %l, i32 16, i32 0, i32 0)
  %q = getelementptr i32, ptr addrspace(3) %l, i32 1
  %v = load volatile i32, ptr addrspace(3) %q
  %o = getelementptr i32, ptr addrspace(1) %out, i32 %i
  store i32 %v, ptr addrspace(1) %o
  ret void
}
