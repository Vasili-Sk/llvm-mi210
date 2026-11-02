; RUN: split-file %s %t
; RUN: not llvm-as %t/controls.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=CONTROL
; RUN: not llvm-as %t/nonconstant.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=NONCONST
; RUN: not llvm-as %t/poison-undef.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=POISON-UNDEF
; RUN: llvm-as %t/raw-offset.ll -o /dev/null
; RUN: not llvm-as %t/source-as.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=SOURCE-AS
; RUN: not llvm-as %t/destination-as.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=DEST-AS
; RUN: not llvm-as %t/width-type.ll -o /dev/null 2>&1 | FileCheck %s --check-prefix=WIDTH-TYPE

; CONTROL: gfx90a AS8 global x4 load-to-LDS width must be 16
; CONTROL: gfx90a AS8 global x4 load-to-LDS scalar offset must be zero
; CONTROL: gfx90a AS8 global x4 load-to-LDS instruction offset must be zero
; CONTROL: gfx90a AS8 global x4 load-to-LDS auxiliary flags must be zero
; CONTROL: gfx90a AS8 global x4 load-to-LDS does not accept alias metadata
; NONCONST-COUNT-4: immarg operand has non-immediate parameter
; POISON-UNDEF-COUNT-8: immarg operand has non-immediate parameter
; SOURCE-AS: intrinsic argument 0 type expected ptr addrspace(8), but got ptr addrspace(1)
; DEST-AS: intrinsic argument 1 type expected ptr addrspace(3), but got ptr addrspace(1)
; WIDTH-TYPE: intrinsic argument 2 type expected i32, but got i64

;--- controls.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @bad_width(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds,
                       i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 4, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}

define void @bad_scalar_offset(ptr addrspace(8) %rsrc,
                               ptr addrspace(3) %lds, i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 1, i32 0, i32 0)
  ret void
}

define void @bad_instruction_offset(ptr addrspace(8) %rsrc,
                                    ptr addrspace(3) %lds, i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 4, i32 0)
  ret void
}

define void @bad_aux(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds,
                     i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 1)
  ret void
}

define void @bad_alias_metadata(ptr addrspace(8) %rsrc,
                                ptr addrspace(3) %lds, i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 0), !alias.scope !0
  ret void
}

!0 = !{!1}
!1 = distinct !{!1, !2, !"source-only scope"}
!2 = distinct !{!2, !"domain"}

;--- nonconstant.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @nonconstant_width(ptr addrspace(8) %rsrc,
                               ptr addrspace(3) %lds, i32 %width,
                               i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 %width, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}

define void @nonconstant_scalar(ptr addrspace(8) %rsrc,
                                ptr addrspace(3) %lds, i32 %offset,
                                i32 %scalar) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 %scalar, i32 0, i32 0)
  ret void
}

define void @nonconstant_instruction(ptr addrspace(8) %rsrc,
                                     ptr addrspace(3) %lds, i32 %offset,
                                     i32 %instruction) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 %instruction, i32 0)
  ret void
}

define void @nonconstant_aux(ptr addrspace(8) %rsrc,
                             ptr addrspace(3) %lds, i32 %offset, i32 %aux) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 %aux)
  ret void
}

;--- poison-undef.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @poison_undef_controls(ptr addrspace(8) %rsrc,
                                   ptr addrspace(3) %lds, i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 poison, i32 %offset, i32 0, i32 0, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 undef, i32 %offset, i32 0, i32 0, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 poison, i32 0, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 undef, i32 0, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 poison, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 undef, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 poison)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 undef)
  ret void
}

;--- raw-offset.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @raw_offset_forms(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds,
                              i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 poison, i32 0, i32 0, i32 0)
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i32 16, i32 undef, i32 0, i32 0, i32 0)
  ret void
}

;--- source-as.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(1), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @source_as(ptr addrspace(1) %rsrc, ptr addrspace(3) %lds,
                       i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(1) %rsrc, ptr addrspace(3) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}

;--- destination-as.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(1), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @destination_as(ptr addrspace(8) %rsrc,
                            ptr addrspace(1) %lds, i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(1) %lds, i32 16, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}

;--- width-type.ll
target triple = "amdgcn-amd-amdhsa"

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i64 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define void @width_type(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds,
                        i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) %lds, i64 16, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}
