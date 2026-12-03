; RUN: opt -passes='default<O2>' -S %s | FileCheck %s

declare i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1), i32, i32 immarg)
; CHECK-LABEL: @dead(
; CHECK-NEXT: ret void
define void @dead(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 3)
  ret void
}
; CHECK-LABEL: @alias_and_policy(
; CHECK: store i32 42, ptr addrspace(1) %p
; CHECK-NEXT: %a = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %a, i32 1)
; CHECK-NEXT: %b = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %b, i32 3)
; CHECK-NEXT: %c = load i32, ptr addrspace(1) %p
define i32 @alias_and_policy(ptr addrspace(1) %p) {
  store i32 42, ptr addrspace(1) %p, align 4
  %a = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %a, i32 1)
  %b = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b32(ptr addrspace(1) %p, i32 %b, i32 3)
  %c = load i32, ptr addrspace(1) %p, align 4
  ret i32 %c
}

; CHECK-LABEL: @distinct_reads(
; CHECK: %a = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: %b = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: %r = xor i32 %{{[ab]}}, %{{[ab]}}
define i32 @distinct_reads(ptr addrspace(1) %p) {
  %a = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 0)
  %b = call i32 @llvm.amdgcn.global.load.cache.b32(ptr addrspace(1) %p, i32 2)
  %r = xor i32 %a, %b
  ret i32 %r
}
