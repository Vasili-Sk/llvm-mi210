; RUN: split-file %s %t
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx900 -filetype=null %t/new.ll 2>&1 | FileCheck %s --check-prefix=TARGET
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx942 -filetype=null %t/new.ll 2>&1 | FileCheck %s --check-prefix=TARGET
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx1100 -mattr=+wavefrontsize32,-wavefrontsize64 -filetype=null %t/new.ll 2>&1 | FileCheck %s --check-prefix=WAVE32
; RUN: not llc -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -global-isel=1 -global-isel-abort=1 -filetype=null %t/new.ll 2>&1 | FileCheck %s --check-prefix=GISEL
; RUN: not --crash llc -global-isel=0 -mtriple=amdgcn-amd-amdhsa -mcpu=gfx90a -filetype=null %t/generic.ll 2>&1 | FileCheck %s --check-prefix=GENERIC-GFX90A
; RUN: llc -global-isel=0 -mtriple=amdgpu9.50-amd-amdhsa -filetype=null %t/generic.ll

; TARGET: gfx90a AS8 global x4 load-to-LDS requires gfx90a
; WAVE32: gfx90a AS8 global x4 load-to-LDS requires wave64
; GISEL: LLVM ERROR: No AMDGPU RegBankLegalize rules defined for opcode: G_INTRINSIC_W_SIDE_EFFECTS intrinsic(@llvm.amdgcn.gfx90a.as8.global.load.lds.x4)
; GENERIC-GFX90A: LLVM ERROR: Do not know how to expand this operator's operand!

;--- new.ll
@tile = external addrspace(3) global [256 x i32], align 1024

declare void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32 immarg, i32 immarg, i32 immarg)

define amdgpu_kernel void @new_transport(ptr addrspace(8) inreg %rsrc,
                                         i32 %offset) {
  call void @llvm.amdgcn.gfx90a.as8.global.load.lds.x4(ptr addrspace(8) %rsrc, ptr addrspace(3) @tile, i32 16, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}

;--- generic.ll
@tile = external addrspace(3) global [256 x i32], align 1024

declare void @llvm.amdgcn.raw.ptr.buffer.load.lds(ptr addrspace(8), ptr addrspace(3), i32 immarg, i32, i32, i32 immarg, i32 immarg)

define amdgpu_kernel void @generic_as8_x4(ptr addrspace(8) inreg %rsrc,
                                          i32 %offset) {
  call void @llvm.amdgcn.raw.ptr.buffer.load.lds(ptr addrspace(8) %rsrc, ptr addrspace(3) @tile, i32 16, i32 %offset, i32 0, i32 0, i32 0)
  ret void
}
