// RUN: llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a -show-encoding %s | FileCheck --check-prefix=ASM %s
// RUN: llvm-mc -triple=amdgcn-amd-amdhsa -mcpu=gfx90a -filetype=obj %s -o - | llvm-objdump -d --mcpu=gfx90a - | FileCheck --check-prefix=DIS %s

// An isolated marked read is reissued into the allocated, dead scratch VGPR
// named by the marker. The repaired code uses the reissued result. This is the
// executed-confirmed gfx90a workaround.

// ASM: global_load_dwordx4 v2, s[4:5] lds
// ASM: ds_read_b32 v3, v4
// ASM-NEXT: ds_read_b32 v24, v4
// ASM-NEXT: v_mov_b32_e32 v3, v24
// ASM-NEXT: v_add_u32_e32 v5, v3, v6
// DIS: global_load_dwordx4 v2, s[4:5] lds
// DIS: ds_read_b32 v3, v4
// DIS-NEXT: ds_read_b32 v24, v4
// DIS-NEXT: v_mov_b32_e32 v3, v24
// DIS-NEXT: v_add_u32_e32 v5, v3, v6
global_load_dwordx4 v2, s[4:5] lds
s_waitcnt vmcnt(0)
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v3, v4
v_add_u32_e32 v5, v3, v6

// Automatic mode always repairs the marked read, even when a later DS read is
// present. Only the manual modes can keep the later DS pipeline.

// ASM: global_load_dwordx3 v2, s[4:5] lds
// ASM: ds_read_b32 v7, v8
// ASM-NEXT: ds_read_b32 v24, v8
// ASM-NEXT: v_mov_b32_e32 v7, v24
// ASM-NEXT: ds_read_b32 v9, v10
// ASM: v_add_u32_e32 v11, v7, v9
// DIS: global_load_dwordx3 v2, s[4:5] lds
// DIS: ds_read_b32 v7, v8
// DIS-NEXT: ds_read_b32 v24, v8
// DIS-NEXT: v_mov_b32_e32 v7, v24
// DIS-NEXT: ds_read_b32 v9, v10
// DIS: v_add_u32_e32 v11, v7, v9
global_load_dwordx3 v2, s[4:5] lds
s_waitcnt vmcnt(0)
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v7, v8
ds_read_b32 v9, v10
v_add_u32_e32 v11, v7, v9

// An unrelated read before the marked target read does not satisfy it.

// ASM: global_load_dwordx2 v2, s[4:5] lds
// ASM: ds_read_b32 v12, v14
// ASM-NEXT: ds_read_b32 v13, v15
// ASM-NEXT: ds_read_b32 v24, v15
// ASM-NEXT: v_mov_b32_e32 v13, v24
// ASM-NEXT: v_add_u32_e32 v16, v13, v17
// DIS: global_load_dwordx2 v2, s[4:5] lds
// DIS: ds_read_b32 v12, v14
// DIS-NEXT: ds_read_b32 v13, v15
// DIS-NEXT: ds_read_b32 v24, v15
// DIS-NEXT: v_mov_b32_e32 v13, v24
// DIS-NEXT: v_add_u32_e32 v16, v13, v17
global_load_dwordx2 v2, s[4:5] lds
ds_read_b32 v12, v14
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v13, v15
v_add_u32_e32 v16, v13, v17

// A branch closes a pending marked read before control flow changes.

// ASM: ds_read_b32 v18, v19
// ASM-NEXT: ds_read_b32 v24, v19
// ASM-NEXT: v_mov_b32_e32 v18, v24
// ASM-NEXT: s_branch
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v18, v19
s_branch .Lafter_branch
.Lafter_branch:

// An exec-mask change closes a pending marked read first.

// ASM: ds_read_b32 v20, v21
// ASM-NEXT: ds_read_b32 v24, v21
// ASM-NEXT: v_mov_b32_e32 v20, v24
// ASM-NEXT: s_mov_b64 exec, -1
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v20, v21
s_mov_b64 exec, -1

// A DS operation that consumes the marked result cannot protect that result.
// ASM: ds_read_b32 v25, v26
// ASM-NEXT: ds_read_b32 v24, v26
// ASM-NEXT: v_mov_b32_e32 v25, v24
// ASM-NEXT: ds_write_b32 v25, v27
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v25, v26
ds_write_b32 v25, v27

// A write to the pending destination repairs first. An MC instruction carries
// no tied destination use, so the assembler cannot prove that the overwrite is
// dead.

// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: v_mov_b32_e32 v22, 0
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
v_mov_b32_e32 v22, 0

// Overwriting the saved LDS address closes the read first.
// ASM: ds_read_b32 v28, v29
// ASM-NEXT: ds_read_b32 v24, v29
// ASM-NEXT: v_mov_b32_e32 v28, v24
// ASM-NEXT: v_mov_b32_e32 v29, 0
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v28, v29
v_mov_b32_e32 v29, 0

// A label closes a pending read before it creates a control-flow boundary.
// ASM: ds_read_b32 v30, v31
// ASM-NEXT: ds_read_b32 v24, v31
// ASM-NEXT: v_mov_b32_e32 v30, v24
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v30, v31
.Lafter_pending_read:

// The repaired read keeps the marked read's offset. A nonzero offset must
// appear on both reads, or the moved value comes from another LDS word.
// ASM: ds_read_b32 v34, v35 offset:4
// ASM-NEXT: ds_read_b32 v24, v35 offset:4
// ASM-NEXT: v_mov_b32_e32 v34, v24
// ASM-NEXT: v_add_u32_e32 v36, v34, v34
// DIS: ds_read_b32 v34, v35 offset:4
// DIS-NEXT: ds_read_b32 v24, v35 offset:4
// DIS-NEXT: v_mov_b32_e32 v34, v24
// DIS-NEXT: v_add_u32_e32 v36, v34, v34
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v34, v35 offset:4
v_add_u32_e32 v36, v34, v34


// A destination-preserve move reads the old destination. The repair runs
// before it.
// ASM: ds_read_b32 v22, v23 offset:4
// ASM-NEXT: ds_read_b32 v24, v23 offset:4
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: v_mov_b32_sdwa v22, v1 dst_sel:WORD_0 dst_unused:UNUSED_PRESERVE src0_sel:WORD_0
// ASM-NEXT: v_add_u32_e32 v25, v22, v26
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23 offset:4
v_mov_b32_sdwa v22, v1 dst_sel:WORD_0 dst_unused:UNUSED_PRESERVE src0_sel:WORD_0
v_add_u32_e32 v25, v22, v26

// A terminator closes a pending read before it.
// ASM: ds_read_b32 v32, v33
// ASM-NEXT: ds_read_b32 v24, v33
// ASM-NEXT: v_mov_b32_e32 v32, v24
// ASM-NEXT: s_endpgm
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v32, v33
s_endpgm


// A call closes a pending read first: the callee can consume the result and
// rewrite the address.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_swappc_b64 s[0:1], s[2:3]
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_swappc_b64 s[0:1], s[2:3]

// An exception return leaves the instruction stream. s_rfe_b64 carries no
// control-flow flag, so the repair does not rely on one.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_rfe_b64 s[0:1]
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_rfe_b64 s[0:1]

// A trap closes a pending read first.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_trap 2
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_trap 2

// A flat store can change the LDS word before the repaired read runs.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: flat_store_dword v[0:1], v2
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
flat_store_dword v[0:1], v2

// A flat atomic reads and writes LDS.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: flat_atomic_add v5, v[0:1], v2 glc
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
flat_atomic_add v5, v[0:1], v2 glc

// A barrier releases the lanes to other waves.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_barrier
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_barrier

// A legacy join, a fork and an indirect fork change the program counter.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_cbranch_join s0
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_cbranch_join s0

// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_cbranch_g_fork s[0:1], s[2:3]
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_cbranch_g_fork s[0:1], s[2:3]

// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_cbranch_i_fork s[0:1], 4660
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_cbranch_i_fork s[0:1], 0x1234

// An exception return with restore leaves the instruction stream.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_rfe_restore_b64 s[0:1], s2
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_rfe_restore_b64 s[0:1], s2

// A message that halts the wave lets another observer see the state.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_sendmsghalt
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_sendmsghalt sendmsg(0)

// S_SETHALT with the halt bit set stops the wave.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_sethalt 1
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_sethalt 1

// S_SETHALT with the halt bit clear does not stop the wave. Automatic mode has
// already repaired the read, so the move precedes the instruction.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_sethalt 0
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_sethalt 0
v_add_u32_e32 v30, v22, v31

// MODE.VSKIP can skip the repaired instructions.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_setvskip s0, s1
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_setvskip s0, s1

// A mode-register write can change MODE.VSKIP.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_setreg_b32
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_setreg_b32 0x1234, s2

// A message can stop or save the wave.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: s_sendmsg sendmsg(0, 0, 0)
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
s_sendmsg 0x0

// A MUBUF load-to-LDS writes the LDS word as well.
// ASM: ds_read_b32 v22, v23
// ASM-NEXT: ds_read_b32 v24, v23
// ASM-NEXT: v_mov_b32_e32 v22, v24
// ASM-NEXT: buffer_load_dword v18, s[8:11], 0 offen lds
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v22, v23
buffer_load_dword v18, s[8:11], 0 offen lds

// End of input also closes a pending read.
// ASM: ds_read_b32 v38, v39
// ASM-NEXT: ds_read_b32 v24, v39
// ASM-NEXT: v_mov_b32_e32 v38, v24
.amdgpu_gfx90a_direct_lds_read v24
ds_read_b32 v38, v39
