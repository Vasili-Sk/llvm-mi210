; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs < %s | FileCheck %s
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 -verify-machineinstrs < %s | FileCheck %s
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 -stop-after=irtranslator < %s | FileCheck %s --check-prefix=MMO

; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -stop-after=si-memory-legalizer < %s | FileCheck %s --check-prefix=FINAL
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 -stop-after=si-memory-legalizer < %s | FileCheck %s --check-prefix=FINAL

declare i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32, i32 immarg)
declare i32 @llvm.amdgcn.workitem.id.x()

; CHECK-LABEL: uniform_0:
; CHECK: global_load_dword {{.*}}{{$}}
; CHECK: global_store_dword {{.*}}{{$}}
; FINAL-LABEL: name: uniform_0
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 0, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 0, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: uniform_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 0 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 0 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @uniform_0(ptr addrspace(1) %base) {
  %p = getelementptr i32, ptr addrspace(1) %base, i32 0
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 0)
  ret void
}

; CHECK-LABEL: uniform_1:
; CHECK: global_load_dword {{.*}} glc{{$}}
; CHECK: global_store_dword {{.*}} glc{{$}}
; FINAL-LABEL: name: uniform_1
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 1, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 1, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: uniform_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 1 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 1 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @uniform_1(ptr addrspace(1) %base) {
  %p = getelementptr i32, ptr addrspace(1) %base, i32 0
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 1)
  ret void
}

; CHECK-LABEL: uniform_2:
; CHECK: global_load_dword {{.*}} slc{{$}}
; CHECK: global_store_dword {{.*}} slc{{$}}
; FINAL-LABEL: name: uniform_2
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 2, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 2, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: uniform_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 2 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 2 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @uniform_2(ptr addrspace(1) %base) {
  %p = getelementptr i32, ptr addrspace(1) %base, i32 0
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 2)
  ret void
}

; CHECK-LABEL: uniform_3:
; CHECK: global_load_dword {{.*}} glc slc{{$}}
; CHECK: global_store_dword {{.*}} glc slc{{$}}
; FINAL-LABEL: name: uniform_3
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 3, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 3, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: uniform_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 3 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 3 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @uniform_3(ptr addrspace(1) %base) {
  %p = getelementptr i32, ptr addrspace(1) %base, i32 0
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 3)
  ret void
}

; CHECK-LABEL: divergent_0:
; CHECK: global_load_dword {{.*}}{{$}}
; CHECK: global_store_dword {{.*}}{{$}}
; FINAL-LABEL: name: divergent_0
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 0, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 0, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: divergent_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 0 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 0 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @divergent_0(ptr addrspace(1) %base) {
  %id = call i32 @llvm.amdgcn.workitem.id.x()
  %p = getelementptr i32, ptr addrspace(1) %base, i32 %id
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 0)
  ret void
}

; CHECK-LABEL: divergent_1:
; CHECK: global_load_dword {{.*}} glc{{$}}
; CHECK: global_store_dword {{.*}} glc{{$}}
; FINAL-LABEL: name: divergent_1
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 1, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 1, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: divergent_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 1 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 1 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @divergent_1(ptr addrspace(1) %base) {
  %id = call i32 @llvm.amdgcn.workitem.id.x()
  %p = getelementptr i32, ptr addrspace(1) %base, i32 %id
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 1)
  ret void
}

; CHECK-LABEL: divergent_2:
; CHECK: global_load_dword {{.*}} slc{{$}}
; CHECK: global_store_dword {{.*}} slc{{$}}
; FINAL-LABEL: name: divergent_2
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 2, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 2, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: divergent_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 2 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 2 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @divergent_2(ptr addrspace(1) %base) {
  %id = call i32 @llvm.amdgcn.workitem.id.x()
  %p = getelementptr i32, ptr addrspace(1) %base, i32 %id
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 2)
  ret void
}

; CHECK-LABEL: divergent_3:
; CHECK: global_load_dword {{.*}} glc slc{{$}}
; CHECK: global_store_dword {{.*}} glc slc{{$}}
; FINAL-LABEL: name: divergent_3
; FINAL: GLOBAL_LOAD_DWORD {{.*}}, 0, 3, implicit $exec :: (load ({{[si]32}}) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORD {{.*}}, 0, 3, implicit $exec :: (store ({{[si]32}}) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: divergent_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b32), %{{[0-9]+}}(p1), 3 :: (load (i32) from %ir.{{(p|base.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b32), %{{[0-9]+}}(p1), %{{[0-9]+}}(i32), 3 :: (store (i32) into %ir.{{(p|base.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @divergent_3(ptr addrspace(1) %base) {
  %id = call i32 @llvm.amdgcn.workitem.id.x()
  %p = getelementptr i32, ptr addrspace(1) %base, i32 %id
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %v, i32 3)
  ret void
}
