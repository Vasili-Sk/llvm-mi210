// RUN: llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a -filetype=obj %s -o %t.o
// RUN: llvm-readelf -s %t.o | FileCheck --check-prefix=SYM %s
// RUN: llvm-objdump -d --mcpu=gfx90a %t.o | FileCheck --check-prefix=DIS %s

// Automatic mode emits the repair together with the marked read, so a repeat
// block and a macro expansion each carry one complete sequence, and an inactive
// conditional block emits nothing.

.section .text.rept,"ax",@progbits
.macro marked_read
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v7, v8
.endm
.rept 2
marked_read
.endr
rept_after:
s_endpgm

// SYM: 0000000000000028 {{.*}} rept_after
// DIS: ds_read_b32 v7, v8
// DIS-NEXT: ds_read_b32 v24, v8
// DIS-NEXT: v_mov_b32_e32 v7, v24
// DIS-NEXT: ds_read_b32 v7, v8
// DIS-NEXT: ds_read_b32 v24, v8
// DIS-NEXT: v_mov_b32_e32 v7, v24

.section .text.if0,"ax",@progbits
.if 0
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v7, v8
.endif
if0_after:
s_endpgm

// SYM: 0000000000000000 {{.*}} if0_after

// A manual read is satisfied by a later DS operation, and no state leaks into
// the next automatic read.
.section .text.modes,"ax",@progbits
.amdgpu_gfx90a_direct_lds_hazard manual
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v7, v8
ds_read_b32 v9, v10
.amdgpu_gfx90a_direct_lds_hazard automatic
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v11, v12
modes_after:
s_endpgm

// SYM: 0000000000000024 {{.*}} modes_after
// DIS: ds_read_b32 v11, v12
// DIS-NEXT: ds_read_b32 v24, v12
// DIS-NEXT: v_mov_b32_e32 v11, v24
