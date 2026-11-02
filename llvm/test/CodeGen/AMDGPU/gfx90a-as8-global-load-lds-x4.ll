; RUN: llc -O2 -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs < %s | FileCheck %s --check-prefix=ASM
; RUN: llc -O3 -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs < %s | FileCheck %s --check-prefix=ASM
; RUN: llc -O2 -enable-new-pm -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs < %s | FileCheck %s --check-prefix=ASM
; RUN: llc -O3 -enable-new-pm -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs < %s | FileCheck %s --check-prefix=ASM
; RUN: llc -O2 -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -stop-after=finalize-isel < %s | FileCheck %s --check-prefix=MIR
; RUN: llc -O2 -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -filetype=obj < %s | llvm-objdump -d --mcpu=gfx90a - | FileCheck %s --check-prefix=ENC

; Both kernels use the same allocated AS1 source, raw lane offset, LDS object,
; native x4 layout, and observable sink. The AS8 resource has stride zero, a
; 1024-byte range, and the admitted 0x20000 configuration.
;
; Four lanes form one 16-dword destination group. The payload placement is
; {0, 2, 1, 3}. The four logical words are therefore at byte offsets
; {0, 32, 16, 48} from each lane's position in that group.

; ASM-LABEL: as1_transport:
; ASM-NOT: s_and_b32
; ASM: s_mov_b32 m0,
; ASM-NEXT: s_nop 0
; ASM-NOT: buffer_load_dword
; ASM-NOT: global_load_dword v
; ASM: global_load_dwordx4 v{{[0-9]+}}, s[{{[0-9]+}}:{{[0-9]+}}] lds
; ASM-NOT: global_load_dwordx4
; ASM-NOT: buffer_load_dword
; ASM-NOT: global_load_dword v
; ASM: s_waitcnt vmcnt(0)
; ASM: ds_read2_b32 {{.*}} offset1:4
; ASM: ds_read2_b32 {{.*}} offset0:8 offset1:12
; ASM: s_waitcnt lgkmcnt(0)
; ASM: s_endpgm

; Extracting the admitted 48-bit resource base leaves one scalar high-word
; mask in the AS8 whole kernel. The direct instruction and its LDS use are the
; same as the AS1 route.
; ASM-LABEL: as8_transport:
; ASM: s_and_b32 s{{[0-9]+}}, s{{[0-9]+}}, 0xffff
; ASM: s_mov_b32 m0,
; ASM-NEXT: s_nop 0
; ASM-NOT: buffer_load_dword
; ASM-NOT: global_load_dword v
; ASM: global_load_dwordx4 v{{[0-9]+}}, s[{{[0-9]+}}:{{[0-9]+}}] lds
; ASM-NOT: global_load_dwordx4
; ASM-NOT: buffer_load_dword
; ASM-NOT: global_load_dword v
; ASM: s_waitcnt vmcnt(0)
; ASM: ds_read2_b32 {{.*}} offset1:4
; ASM: ds_read2_b32 {{.*}} offset0:8 offset1:12
; ASM: s_waitcnt lgkmcnt(0)
; ASM: s_endpgm

; MIR-LABEL: name: as1_transport
; MIR: GLOBAL_LOAD_LDS_DWORDX4_SADDR_BASE {{.*}} :: (load (s128), align 1, addrspace 1), (store (s8192) into @llvm.amdgcn.kernel.as1_transport.lds, align 1, addrspace 3)
; MIR-LABEL: name: as8_transport
; MIR: GLOBAL_LOAD_LDS_DWORDX4_SADDR_BASE {{.*}} :: (load (s128) from %ir.rsrc, addrspace 8), (store (s8192) into @llvm.amdgcn.kernel.as8_transport.lds, align 4, addrspace 3)

; ENC-LABEL: <as8_transport>:
; ENC: DC5CA000 {{[0-9A-F]+}}{{[[:space:]]*$}}

@source = internal addrspace(1) externally_initialized global [256 x i32] zeroinitializer, align 16
@sink = internal addrspace(1) global [64 x i32] zeroinitializer, align 16
@tile = external addrspace(3) global [256 x i32], align 1024

declare i32 @llvm.amdgcn.workitem.id.x()
declare ptr addrspace(8) @llvm.amdgcn.make.buffer.rsrc.p8.p1.i64(ptr addrspace(1), i16, i64, i32)
declare void @llvm.amdgcn.global.load.lds.base(ptr addrspace(1), i32, ptr addrspace(3), i32 immarg, i32 immarg)
declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define amdgpu_kernel void @as1_transport() #0 !reqd_work_group_size !0 {
entry:
  %lane = call i32 @llvm.amdgcn.workitem.id.x()
  %raw.offset = shl i32 %lane, 4
  call void @llvm.amdgcn.global.load.lds.base(ptr addrspace(1) @source, i32 %raw.offset, ptr addrspace(3) @tile, i32 16, i32 0)
  %lane.in.group = and i32 %lane, 3
  %group.lane = and i32 %lane, 60
  %group.bytes = shl i32 %group.lane, 4
  %lane.bytes = shl i32 %lane.in.group, 2
  %native.base = add i32 %group.bytes, %lane.bytes
  %p0 = getelementptr i8, ptr addrspace(3) @tile, i32 %native.base
  %p1 = getelementptr i8, ptr addrspace(3) %p0, i32 32
  %p2 = getelementptr i8, ptr addrspace(3) %p0, i32 16
  %p3 = getelementptr i8, ptr addrspace(3) %p0, i32 48
  %w0 = load i32, ptr addrspace(3) %p0, align 4
  %w1 = load i32, ptr addrspace(3) %p1, align 4
  %w2 = load i32, ptr addrspace(3) %p2, align 4
  %w3 = load i32, ptr addrspace(3) %p3, align 4
  %x01 = xor i32 %w0, %w1
  %x23 = xor i32 %w2, %w3
  %value = xor i32 %x01, %x23
  %out = getelementptr [64 x i32], ptr addrspace(1) @sink, i32 0, i32 %lane
  store volatile i32 %value, ptr addrspace(1) %out, align 4
  ret void
}

define amdgpu_kernel void @as8_transport() #0 !reqd_work_group_size !0 {
entry:
  %lane = call i32 @llvm.amdgcn.workitem.id.x()
  %raw.offset = shl i32 %lane, 4
  %rsrc = call ptr addrspace(8) @llvm.amdgcn.make.buffer.rsrc.p8.p1.i64(ptr addrspace(1) @source, i16 0, i64 1024, i32 131072)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) @tile, i32 16, i32 %raw.offset, i32 0, i32 0, i32 0)
  %lane.in.group = and i32 %lane, 3
  %group.lane = and i32 %lane, 60
  %group.bytes = shl i32 %group.lane, 4
  %lane.bytes = shl i32 %lane.in.group, 2
  %native.base = add i32 %group.bytes, %lane.bytes
  %p0 = getelementptr i8, ptr addrspace(3) @tile, i32 %native.base
  %p1 = getelementptr i8, ptr addrspace(3) %p0, i32 32
  %p2 = getelementptr i8, ptr addrspace(3) %p0, i32 16
  %p3 = getelementptr i8, ptr addrspace(3) %p0, i32 48
  %w0 = load i32, ptr addrspace(3) %p0, align 4
  %w1 = load i32, ptr addrspace(3) %p1, align 4
  %w2 = load i32, ptr addrspace(3) %p2, align 4
  %w3 = load i32, ptr addrspace(3) %p3, align 4
  %x01 = xor i32 %w0, %w1
  %x23 = xor i32 %w2, %w3
  %value = xor i32 %x01, %x23
  %out = getelementptr [64 x i32], ptr addrspace(1) @sink, i32 0, i32 %lane
  store volatile i32 %value, ptr addrspace(1) %out, align 4
  ret void
}

attributes #0 = { nounwind "amdgpu-flat-work-group-size"="64,64" "amdgpu-lds-size"="1024" "target-cpu"="gfx90a" "target-features"="+wavefrontsize64,-wavefrontsize32" }

!0 = !{i32 64, i32 1, i32 1}
