; RUN: opt -passes='default<O2>' -S %s | FileCheck %s

declare i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1), i32, i32 immarg)
; CHECK-LABEL: @dead8(
; CHECK-NEXT: ret void
define void @dead8(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 3)
  ret void
}
; CHECK-LABEL: @alias_and_policy8(
; CHECK: store i32 42, ptr addrspace(1) %p
; CHECK-NEXT: %a = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %a, i32 1)
; CHECK-NEXT: %b = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %b, i32 3)
; CHECK-NEXT: %c = load i32, ptr addrspace(1) %p
define i32 @alias_and_policy8(ptr addrspace(1) %p) {
  store i32 42, ptr addrspace(1) %p, align 4
  %a = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %a, i32 1)
  %b = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b8(ptr addrspace(1) %p, i32 %b, i32 3)
  %c = load i32, ptr addrspace(1) %p, align 4
  ret i32 %c
}

; CHECK-LABEL: @distinct_reads8(
; CHECK: %a = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: %b = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: %r = xor i32 %{{[ab]}}, %{{[ab]}}
define i32 @distinct_reads8(ptr addrspace(1) %p) {
  %a = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 0)
  %b = call i32 @llvm.amdgcn.global.load.cache.b8(ptr addrspace(1) %p, i32 2)
  %r = xor i32 %a, %b
  ret i32 %r
}
declare i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1), i32, i32 immarg)
; CHECK-LABEL: @dead16(
; CHECK-NEXT: ret void
define void @dead16(ptr addrspace(1) %p) {
  %v = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 3)
  ret void
}
; CHECK-LABEL: @alias_and_policy16(
; CHECK: store i32 42, ptr addrspace(1) %p
; CHECK-NEXT: %a = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %a, i32 1)
; CHECK-NEXT: %b = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %b, i32 3)
; CHECK-NEXT: %c = load i32, ptr addrspace(1) %p
define i32 @alias_and_policy16(ptr addrspace(1) %p) {
  store i32 42, ptr addrspace(1) %p, align 4
  %a = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %a, i32 1)
  %b = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b16(ptr addrspace(1) %p, i32 %b, i32 3)
  %c = load i32, ptr addrspace(1) %p, align 4
  ret i32 %c
}

; CHECK-LABEL: @distinct_reads16(
; CHECK: %a = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: %b = {{.*}}call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: %r = xor i32 %{{[ab]}}, %{{[ab]}}
define i32 @distinct_reads16(ptr addrspace(1) %p) {
  %a = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 0)
  %b = call i32 @llvm.amdgcn.global.load.cache.b16(ptr addrspace(1) %p, i32 2)
  %r = xor i32 %a, %b
  ret i32 %r
}
declare <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1), <2 x i32>, i32 immarg)
; CHECK-LABEL: @dead64(
; CHECK-NEXT: ret void
define void @dead64(ptr addrspace(1) %p) {
  %v = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 3)
  ret void
}
; CHECK-LABEL: @alias_and_policy64(
; CHECK: store <2 x i32> zeroinitializer, ptr addrspace(1) %p
; CHECK-NEXT: %a = {{.*}}call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %a, i32 1)
; CHECK-NEXT: %b = {{.*}}call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %b, i32 3)
; CHECK-NEXT: %c = load <2 x i32>, ptr addrspace(1) %p
define <2 x i32> @alias_and_policy64(ptr addrspace(1) %p) {
  store <2 x i32> zeroinitializer, ptr addrspace(1) %p, align 4
  %a = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %a, i32 1)
  %b = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b64(ptr addrspace(1) %p, <2 x i32> %b, i32 3)
  %c = load <2 x i32>, ptr addrspace(1) %p, align 4
  ret <2 x i32> %c
}

; CHECK-LABEL: @distinct_reads64(
; CHECK: %a = {{.*}}call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: %b = {{.*}}call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: %r = xor <2 x i32> %{{[ab]}}, %{{[ab]}}
define <2 x i32> @distinct_reads64(ptr addrspace(1) %p) {
  %a = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 0)
  %b = call <2 x i32> @llvm.amdgcn.global.load.cache.b64(ptr addrspace(1) %p, i32 2)
  %r = xor <2 x i32> %a, %b
  ret <2 x i32> %r
}
declare <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1), <3 x i32>, i32 immarg)
; CHECK-LABEL: @dead96(
; CHECK-NEXT: ret void
define void @dead96(ptr addrspace(1) %p) {
  %v = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 3)
  ret void
}
; CHECK-LABEL: @alias_and_policy96(
; CHECK: store <3 x i32> zeroinitializer, ptr addrspace(1) %p
; CHECK-NEXT: %a = {{.*}}call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %a, i32 1)
; CHECK-NEXT: %b = {{.*}}call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %b, i32 3)
; CHECK-NEXT: %c = load <3 x i32>, ptr addrspace(1) %p
define <3 x i32> @alias_and_policy96(ptr addrspace(1) %p) {
  store <3 x i32> zeroinitializer, ptr addrspace(1) %p, align 4
  %a = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %a, i32 1)
  %b = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b96(ptr addrspace(1) %p, <3 x i32> %b, i32 3)
  %c = load <3 x i32>, ptr addrspace(1) %p, align 4
  ret <3 x i32> %c
}

; CHECK-LABEL: @distinct_reads96(
; CHECK: %a = {{.*}}call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: %b = {{.*}}call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: %r = xor <3 x i32> %{{[ab]}}, %{{[ab]}}
define <3 x i32> @distinct_reads96(ptr addrspace(1) %p) {
  %a = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 0)
  %b = call <3 x i32> @llvm.amdgcn.global.load.cache.b96(ptr addrspace(1) %p, i32 2)
  %r = xor <3 x i32> %a, %b
  ret <3 x i32> %r
}
declare <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1), i32 immarg)
declare void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1), <4 x i32>, i32 immarg)
; CHECK-LABEL: @dead128(
; CHECK-NEXT: ret void
define void @dead128(ptr addrspace(1) %p) {
  %v = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 3)
  ret void
}
; CHECK-LABEL: @alias_and_policy128(
; CHECK: store <4 x i32> zeroinitializer, ptr addrspace(1) %p
; CHECK-NEXT: %a = {{.*}}call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %a, i32 1)
; CHECK-NEXT: %b = {{.*}}call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %b, i32 3)
; CHECK-NEXT: %c = load <4 x i32>, ptr addrspace(1) %p
define <4 x i32> @alias_and_policy128(ptr addrspace(1) %p) {
  store <4 x i32> zeroinitializer, ptr addrspace(1) %p, align 4
  %a = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 0)
  call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %a, i32 1)
  %b = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 2)
  call void @llvm.amdgcn.global.store.cache.b128(ptr addrspace(1) %p, <4 x i32> %b, i32 3)
  %c = load <4 x i32>, ptr addrspace(1) %p, align 4
  ret <4 x i32> %c
}

; CHECK-LABEL: @distinct_reads128(
; CHECK: %a = {{.*}}call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 0)
; CHECK-NEXT: %b = {{.*}}call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 2)
; CHECK-NEXT: %r = xor <4 x i32> %{{[ab]}}, %{{[ab]}}
define <4 x i32> @distinct_reads128(ptr addrspace(1) %p) {
  %a = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 0)
  %b = call <4 x i32> @llvm.amdgcn.global.load.cache.b128(ptr addrspace(1) %p, i32 2)
  %r = xor <4 x i32> %a, %b
  ret <4 x i32> %r
}
