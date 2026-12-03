// RUN: llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a -filetype=obj %s -o %t.o
// RUN: llvm-readelf -s %t.o | FileCheck --check-prefix=SYM %s
// RUN: llvm-objdump -s -j .rodata %t.o | FileCheck --check-prefix=RODATA %s
// RUN: llvm-objdump -s -j .text.obs %t.o | FileCheck --check-prefix=OBS %s

// A repair that is pending when a location directive runs must be emitted
// before the directive. Otherwise the repair moves the label the directive
// aligned, or lands in a section that the directive switched to.

// An alignment directive keeps its padding.
// SYM: 0000000000000100 {{.*}} k_aligned
.section .text.align,"ax",@progbits
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v32, v33
.p2align 8
k_aligned:
s_endpgm

// A section switch receives no instructions, and the data symbol keeps offset
// zero.
// RODATA: Contents of section .rodata:
// RODATA-NEXT: 0000 44332211
// RODATA-NOT: 00006cd8
// SYM: 0000000000000000 {{.*}} data0
.section .text.sect,"ax",@progbits
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v32, v33
.section .rodata,"a",@progbits
data0:
.long 0x11223344

// A push and a pop keep the repair in the section that holds the read.
// SYM: 0000000000000004 {{.*}} pushed0
// RODATA-NOT: 00006cd8
.section .text.push,"ax",@progbits
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v32, v33
.pushsection .rodata,"a",@progbits
pushed0:
.long 0x55667788
.popsection
s_endpgm

// A fill directive cannot observe the location before the repair.
// SYM: 0000000000000016 {{.*}} filled_after
.section .text.fill,"ax",@progbits
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v32, v33
.fill 2, 1, 0
filled_after:
s_endpgm

// A conditional expression and an assignment see the location after the
// repair, so neither reports a stale value.
// OBS: 0000 00006cd8 17000016 00006cd8 17000018
// OBS-NEXT: 0010 18032c7e 01
// SYM: 0000000000000014 {{.*}} assigned
.section .text.obs,"ax",@progbits
obs_start:
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
assigned = . - obs_start
.if (. - obs_start) == 20
.byte 1
.else
.byte 2
.endif

// An independent conditional expression sees the location after the repair.
// The .elseif arm is not taken, and the .endif leaves no pending state.
// SYM: 0000000000000015 {{.*}} if_after
.section .text.if,"ax",@progbits
if_start:
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
.if (. - if_start) == 20
.byte 1
.elseif (. - if_start) == 0
.byte 2
.else
.byte 3
.endif
if_after:
.byte 4

// A pending read is resolved before a conditional arm change as well.
// SYM: 0000000000000014 {{.*}} arm_after
.section .text.arms,"ax",@progbits
arm_start:
.if 1
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
.elseif 1
.byte 9
.else
.byte 8
.endif
arm_after:
.byte 4
