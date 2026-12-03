; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -verify-machineinstrs %s -o - | FileCheck %s
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 -verify-machineinstrs %s -o - | FileCheck %s
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -stop-after=si-memory-legalizer %s -o - | FileCheck %s --check-prefix=FINAL
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 -stop-after=si-memory-legalizer %s -o - | FileCheck %s --check-prefix=FINAL
; RUN: llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel -global-isel-abort=1 -stop-after=irtranslator %s -o - | FileCheck %s --check-prefix=MMO

; CHECK-LABEL: width8_0:
; CHECK: global_load_ubyte {{.*}}{{$}}
; CHECK: global_store_byte {{.*}}{{$}}
; FINAL-LABEL: name: width8_0
; FINAL: GLOBAL_LOAD_UBYTE {{.*}}, 0, 0, implicit $exec :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_BYTE {{.*}}, 0, 0, implicit $exec :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width8_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b8), {{.*}}, 0 :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b8), {{.*}}, 0 :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width8_0(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %v, i32 0)
  ret void
}

; CHECK-LABEL: width8_1:
; CHECK: global_load_ubyte {{.*}} glc{{$}}
; CHECK: global_store_byte {{.*}} glc{{$}}
; FINAL-LABEL: name: width8_1
; FINAL: GLOBAL_LOAD_UBYTE {{.*}}, 0, 1, implicit $exec :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_BYTE {{.*}}, 0, 1, implicit $exec :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width8_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b8), {{.*}}, 1 :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b8), {{.*}}, 1 :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width8_1(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %v, i32 1)
  ret void
}

; CHECK-LABEL: width8_2:
; CHECK: global_load_ubyte {{.*}} slc{{$}}
; CHECK: global_store_byte {{.*}} slc{{$}}
; FINAL-LABEL: name: width8_2
; FINAL: GLOBAL_LOAD_UBYTE {{.*}}, 0, 2, implicit $exec :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_BYTE {{.*}}, 0, 2, implicit $exec :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width8_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b8), {{.*}}, 2 :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b8), {{.*}}, 2 :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width8_2(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %v, i32 2)
  ret void
}

; CHECK-LABEL: width8_3:
; CHECK: global_load_ubyte {{.*}} glc slc{{$}}
; CHECK: global_store_byte {{.*}} glc slc{{$}}
; FINAL-LABEL: name: width8_3
; FINAL: GLOBAL_LOAD_UBYTE {{.*}}, 0, 3, implicit $exec :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_BYTE {{.*}}, 0, 3, implicit $exec :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width8_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b8), {{.*}}, 3 :: (load ({{[si]}}8) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b8), {{.*}}, 3 :: (store ({{[si]}}8) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width8_3(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %v, i32 3)
  ret void
}
declare i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1), i32, i32 immarg)

; CHECK-LABEL: width16_0:
; CHECK: global_load_ushort {{.*}}{{$}}
; CHECK: global_store_short {{.*}}{{$}}
; FINAL-LABEL: name: width16_0
; FINAL: GLOBAL_LOAD_USHORT {{.*}}, 0, 0, implicit $exec :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_SHORT {{.*}}, 0, 0, implicit $exec :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width16_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b16), {{.*}}, 0 :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b16), {{.*}}, 0 :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width16_0(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %v, i32 0)
  ret void
}

; CHECK-LABEL: width16_1:
; CHECK: global_load_ushort {{.*}} glc{{$}}
; CHECK: global_store_short {{.*}} glc{{$}}
; FINAL-LABEL: name: width16_1
; FINAL: GLOBAL_LOAD_USHORT {{.*}}, 0, 1, implicit $exec :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_SHORT {{.*}}, 0, 1, implicit $exec :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width16_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b16), {{.*}}, 1 :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b16), {{.*}}, 1 :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width16_1(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %v, i32 1)
  ret void
}

; CHECK-LABEL: width16_2:
; CHECK: global_load_ushort {{.*}} slc{{$}}
; CHECK: global_store_short {{.*}} slc{{$}}
; FINAL-LABEL: name: width16_2
; FINAL: GLOBAL_LOAD_USHORT {{.*}}, 0, 2, implicit $exec :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_SHORT {{.*}}, 0, 2, implicit $exec :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width16_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b16), {{.*}}, 2 :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b16), {{.*}}, 2 :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width16_2(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %v, i32 2)
  ret void
}

; CHECK-LABEL: width16_3:
; CHECK: global_load_ushort {{.*}} glc slc{{$}}
; CHECK: global_store_short {{.*}} glc slc{{$}}
; FINAL-LABEL: name: width16_3
; FINAL: GLOBAL_LOAD_USHORT {{.*}}, 0, 3, implicit $exec :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_SHORT {{.*}}, 0, 3, implicit $exec :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO-LABEL: name: width16_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b16), {{.*}}, 3 :: (load ({{[si]}}16) from %ir.{{(p|p.load)}}, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b16), {{.*}}, 3 :: (store ({{[si]}}16) into %ir.{{(p|p.load)}}, addrspace 1){{$}}
define amdgpu_kernel void @width16_3(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %v, i32 3)
  ret void
}
declare i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1), i32, i32 immarg)

; CHECK-LABEL: width64_0:
; CHECK: global_load_dwordx2 {{.*}}{{$}}
; CHECK: global_store_dwordx2 {{.*}}{{$}}
; FINAL-LABEL: name: width64_0
; FINAL: GLOBAL_LOAD_DWORDX2 {{.*}}, 0, 0, implicit $exec :: (load ({{(s64|<2 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX2 {{.*}}, 0, 0, implicit $exec :: (store ({{(s64|<2 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width64_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b64), {{.*}}, 0 :: (load (<2 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b64), {{.*}}, 0 :: (store (<2 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width64_0(ptr addrspace(1) %p) {
  %v = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %v, i32 0)
  ret void
}

; CHECK-LABEL: width64_1:
; CHECK: global_load_dwordx2 {{.*}} glc{{$}}
; CHECK: global_store_dwordx2 {{.*}} glc{{$}}
; FINAL-LABEL: name: width64_1
; FINAL: GLOBAL_LOAD_DWORDX2 {{.*}}, 0, 1, implicit $exec :: (load ({{(s64|<2 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX2 {{.*}}, 0, 1, implicit $exec :: (store ({{(s64|<2 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width64_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b64), {{.*}}, 1 :: (load (<2 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b64), {{.*}}, 1 :: (store (<2 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width64_1(ptr addrspace(1) %p) {
  %v = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %v, i32 1)
  ret void
}

; CHECK-LABEL: width64_2:
; CHECK: global_load_dwordx2 {{.*}} slc{{$}}
; CHECK: global_store_dwordx2 {{.*}} slc{{$}}
; FINAL-LABEL: name: width64_2
; FINAL: GLOBAL_LOAD_DWORDX2 {{.*}}, 0, 2, implicit $exec :: (load ({{(s64|<2 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX2 {{.*}}, 0, 2, implicit $exec :: (store ({{(s64|<2 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width64_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b64), {{.*}}, 2 :: (load (<2 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b64), {{.*}}, 2 :: (store (<2 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width64_2(ptr addrspace(1) %p) {
  %v = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %v, i32 2)
  ret void
}

; CHECK-LABEL: width64_3:
; CHECK: global_load_dwordx2 {{.*}} glc slc{{$}}
; CHECK: global_store_dwordx2 {{.*}} glc slc{{$}}
; FINAL-LABEL: name: width64_3
; FINAL: GLOBAL_LOAD_DWORDX2 {{.*}}, 0, 3, implicit $exec :: (load ({{(s64|<2 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX2 {{.*}}, 0, 3, implicit $exec :: (store ({{(s64|<2 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width64_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b64), {{.*}}, 3 :: (load (<2 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b64), {{.*}}, 3 :: (store (<2 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width64_3(ptr addrspace(1) %p) {
  %v = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %v, i32 3)
  ret void
}
declare <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1), <2 x i32>, i32 immarg)

; CHECK-LABEL: width96_0:
; CHECK: global_load_dwordx3 {{.*}}{{$}}
; CHECK: global_store_dwordx3 {{.*}}{{$}}
; FINAL-LABEL: name: width96_0
; FINAL: GLOBAL_LOAD_DWORDX3 {{.*}}, 0, 0, implicit $exec :: (load ({{(s96|<3 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX3 {{.*}}, 0, 0, implicit $exec :: (store ({{(s96|<3 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width96_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b96), {{.*}}, 0 :: (load (<3 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b96), {{.*}}, 0 :: (store (<3 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width96_0(ptr addrspace(1) %p) {
  %v = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %v, i32 0)
  ret void
}

; CHECK-LABEL: width96_1:
; CHECK: global_load_dwordx3 {{.*}} glc{{$}}
; CHECK: global_store_dwordx3 {{.*}} glc{{$}}
; FINAL-LABEL: name: width96_1
; FINAL: GLOBAL_LOAD_DWORDX3 {{.*}}, 0, 1, implicit $exec :: (load ({{(s96|<3 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX3 {{.*}}, 0, 1, implicit $exec :: (store ({{(s96|<3 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width96_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b96), {{.*}}, 1 :: (load (<3 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b96), {{.*}}, 1 :: (store (<3 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width96_1(ptr addrspace(1) %p) {
  %v = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %v, i32 1)
  ret void
}

; CHECK-LABEL: width96_2:
; CHECK: global_load_dwordx3 {{.*}} slc{{$}}
; CHECK: global_store_dwordx3 {{.*}} slc{{$}}
; FINAL-LABEL: name: width96_2
; FINAL: GLOBAL_LOAD_DWORDX3 {{.*}}, 0, 2, implicit $exec :: (load ({{(s96|<3 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX3 {{.*}}, 0, 2, implicit $exec :: (store ({{(s96|<3 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width96_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b96), {{.*}}, 2 :: (load (<3 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b96), {{.*}}, 2 :: (store (<3 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width96_2(ptr addrspace(1) %p) {
  %v = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %v, i32 2)
  ret void
}

; CHECK-LABEL: width96_3:
; CHECK: global_load_dwordx3 {{.*}} glc slc{{$}}
; CHECK: global_store_dwordx3 {{.*}} glc slc{{$}}
; FINAL-LABEL: name: width96_3
; FINAL: GLOBAL_LOAD_DWORDX3 {{.*}}, 0, 3, implicit $exec :: (load ({{(s96|<3 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX3 {{.*}}, 0, 3, implicit $exec :: (store ({{(s96|<3 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width96_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b96), {{.*}}, 3 :: (load (<3 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b96), {{.*}}, 3 :: (store (<3 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width96_3(ptr addrspace(1) %p) {
  %v = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %v, i32 3)
  ret void
}
declare <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1), <3 x i32>, i32 immarg)

; CHECK-LABEL: width128_0:
; CHECK: global_load_dwordx4 {{.*}}{{$}}
; CHECK: global_store_dwordx4 {{.*}}{{$}}
; FINAL-LABEL: name: width128_0
; FINAL: GLOBAL_LOAD_DWORDX4 {{.*}}, 0, 0, implicit $exec :: (load ({{(s128|<4 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX4 {{.*}}, 0, 0, implicit $exec :: (store ({{(s128|<4 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width128_0
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b128), {{.*}}, 0 :: (load (<4 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b128), {{.*}}, 0 :: (store (<4 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width128_0(ptr addrspace(1) %p) {
  %v = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %v, i32 0)
  ret void
}

; CHECK-LABEL: width128_1:
; CHECK: global_load_dwordx4 {{.*}} glc{{$}}
; CHECK: global_store_dwordx4 {{.*}} glc{{$}}
; FINAL-LABEL: name: width128_1
; FINAL: GLOBAL_LOAD_DWORDX4 {{.*}}, 0, 1, implicit $exec :: (load ({{(s128|<4 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX4 {{.*}}, 0, 1, implicit $exec :: (store ({{(s128|<4 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width128_1
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b128), {{.*}}, 1 :: (load (<4 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b128), {{.*}}, 1 :: (store (<4 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width128_1(ptr addrspace(1) %p) {
  %v = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 1)
  call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %v, i32 1)
  ret void
}

; CHECK-LABEL: width128_2:
; CHECK: global_load_dwordx4 {{.*}} slc{{$}}
; CHECK: global_store_dwordx4 {{.*}} slc{{$}}
; FINAL-LABEL: name: width128_2
; FINAL: GLOBAL_LOAD_DWORDX4 {{.*}}, 0, 2, implicit $exec :: (load ({{(s128|<4 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX4 {{.*}}, 0, 2, implicit $exec :: (store ({{(s128|<4 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width128_2
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b128), {{.*}}, 2 :: (load (<4 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b128), {{.*}}, 2 :: (store (<4 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width128_2(ptr addrspace(1) %p) {
  %v = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %v, i32 2)
  ret void
}

; CHECK-LABEL: width128_3:
; CHECK: global_load_dwordx4 {{.*}} glc slc{{$}}
; CHECK: global_store_dwordx4 {{.*}} glc slc{{$}}
; FINAL-LABEL: name: width128_3
; FINAL: GLOBAL_LOAD_DWORDX4 {{.*}}, 0, 3, implicit $exec :: (load ({{(s128|<4 x [si]32>)}}) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; FINAL: GLOBAL_STORE_DWORDX4 {{.*}}, 0, 3, implicit $exec :: (store ({{(s128|<4 x [si]32>)}}) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO-LABEL: name: width128_3
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.load.cache.b128), {{.*}}, 3 :: (load (<4 x {{[si]32}}>) from %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
; MMO: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.global.store.cache.b128), {{.*}}, 3 :: (store (<4 x {{[si]32}}>) into %ir.{{(p|p.load)}}, align 4, addrspace 1){{$}}
define amdgpu_kernel void @width128_3(ptr addrspace(1) %p) {
  %v = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 3)
  call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %v, i32 3)
  ret void
}
declare <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1), <4 x i32>, i32 immarg)
