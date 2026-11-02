# AMDGPU gfx90a AS8 x4 direct-LDS prototype

## Scope

This prototype adds one target-only LLVM intrinsic:

```llvm
llvm.amdgcn.gfx90a.as8.global.load.lds.x4(
    ptr addrspace(8) resource,
    ptr addrspace(3) lds_base,
    i32 width,
    i32 raw_byte_offset,
    i32 scalar_offset,
    i32 instruction_offset,
    i32 auxiliary_flags)
```

The intrinsic has no result. It reads 16 bytes through the AS8 resource. It
writes four dwords to the native gfx90a LDS layout. It is not speculatable.
It has an AS8 read effect and an AS3 write effect. It has no Clang builtin.

The intrinsic does not enable a gfx90a MUBUF x4 operation. It selects the
existing `GLOBAL_LOAD_LDS_DWORDX4_SADDR_BASE` pseudo. The existing late
`SILowerDirectLDS` pass lowers this pseudo.

This prototype does not add a caller in `AMDGPUAutoDirectLDS`. It does not
change profitability, scheduling, register allocation, or the generic
buffer-to-LDS path.

## Valid operation domain

A caller must prove all conditions in this section before it creates the
intrinsic.

- The target is gfx90a.
- The wave size is 64.
- SelectionDAG selects the operation.
- The resource is a linear raw descriptor.
- The descriptor stride is zero.
- AddTID and swizzle are disabled.
- The descriptor configuration is `0x20000`.
- The scalar offset is zero.
- The instruction offset is zero.
- The auxiliary and cache fields are zero.
- The width is 16 bytes.
- The admitted source address is aligned to 16 bytes.
- Every active lane makes a normal, bound, fully in-range 16-byte source
  access.
- All 16 bytes at every resulting global source address have mapped and
  readable backing.
- No source access depends on OOB, unbound, fault-suppression, or special
  mapping behavior.
- The address calculation does not wrap.
- The resource has an admitted 48-bit base.
- The resource and LDS base are wave-uniform.
- The AS3 base names a valid 1024-byte wave footprint.
- Every active lane uses the required raw offset and native layout.
- The caller preserves the required execution, ordering, and synchronization
  conditions.

Descriptor syntax, a numeric range, and numeric address equality do not prove
that an address has mapped and readable backing.

A future caller must retain the exact original resource and raw-offset choices
as proof identities. It can use a separately proved equivalent offset
rematerialization. It must obtain the backing and mapping proof from existing
program facts before it creates the intrinsic.

The IR verifier checks types and constant controls. The raw byte offset is
intentionally not an immediate argument. Structural acceptance of a dynamic,
poison, or `undef` raw offset does not prove valid-domain eligibility. The IR
verifier cannot prove dynamic resource fields, range, backing, mapping, base
alignment, no-wrap facts, active-lane facts, or caller choice facts.
Unsupported source executions must keep their original classic path. This
intrinsic does not add assumptions, a new source-input ABI, `dereferenceable`
or `noundef` claims, or a source undefined behavior shortcut to make an
execution eligible.

## Lowering and memory model

SelectionDAG extracts descriptor dwords 0 and 1. It bitcasts this pair to the
64-bit scalar address operand. Descriptor extent and configuration dwords do
not reach the direct-load pseudo.

The selected node has two machine memory operands.

- The source MMO is an AS8 128-bit load from the resource. Its alignment is 16
  bytes. MIR omits the alignment text when alignment equals the 16-byte access
  size.
- The destination MMO is an AS3 8192-bit store. This is the complete 1024-byte
  wave64 native-layout footprint. Its alignment is 4 bytes.

The mixed operation rejects alias metadata. This prevents a source-only alias
claim from being copied to the LDS write.

The verifier requires width 16. It also requires zero scalar offset, zero
instruction offset, and zero auxiliary flags. All four controls are immediate
arguments. Lowering repeats these checks and diagnoses invalid values.
Unsupported targets and wave32 fail before instruction emission. GlobalISel
has no selector and fails closed. The normal generic AS8 x4 path stays gated
to gfx950.

## Paired fixture

`llvm/test/CodeGen/AMDGPU/gfx90a-as8-global-load-lds-x4.ll` contains paired
AS1 and AS8 kernels. Both kernels use the same allocated AS1 source object.
They use the same raw lane offset, sized external AS3 object, native layout,
width, zero cache fields, target, and observable sink. Each kernel has an
explicit `amdgpu-lds-size` value of 1024 bytes. This reserves the complete
fixture footprint without an undefined or poison initializer.

Four lanes form one 16-dword destination group. The payload word order is
`{0, 2, 1, 3}`. One lane reads its four logical words at byte offsets
`{0, 32, 16, 48}` from its position in the group. The complete wave footprint
is 1024 bytes.

The XOR sink keeps all four reads live. XOR is permutation-insensitive. The
static opcode and LDS-offset checks support the native-layout model. The sink
is not a numerical GPU word-order proof. This evidence limit does not block
the CPU-only mechanism. No GPU execution is part of this prototype.

The comparison uses `-verify-machineinstrs`. It covers O2 and O3. It covers
the legacy and new LLVM pass-manager modes.

## Static comparison result

All four tested configurations produced the same assembly file. The assembly
SHA-256 was
`8c4a9de5c4022addb741221876c6a0df95fa2b36a5e80f55bc020f260fee1483`.

The whole-kernel count starts at the function label. It ends at `s_endpgm`.
It excludes alignment padding. The direct region starts at the `m0` write. It
ends after the second native-layout `ds_read2_b32`.

| Static item | AS1 route | AS8 route |
|---|---:|---:|
| Whole-kernel instructions | 26 | 27 |
| Whole-kernel encoded dwords | 35 | 37 |
| Direct-region instructions | 10 | 10 |
| Direct-region encoded dwords | 14 | 14 |
| `global_load_dwordx4 ... lds` | 1 | 1 |
| `buffer_load_dwordx4 ... lds` | 0 | 0 |
| Four-dword global substitutes | 0 | 0 |
| Wait instructions | 3 | 3 |
| `m0` writes | 1 | 1 |
| `m0` hazard `s_nop 0` | 1 | 1 |
| Total SGPRs | 7 | 7 |
| VGPRs | 6 | 6 |
| AGPRs | 0 | 0 |
| Scratch bytes | 0 | 0 |
| Private bytes | 0 | 0 |
| SGPR spills | 0 | 0 |
| VGPR spills | 0 | 0 |
| LDS bytes | 1024 | 1024 |

The direct regions are byte-identical. Their raw dwords are:

```text
BEFC0002 BF800000 DC5CA000 00000001 26020083 260400BC 24020282
D2000001 04050902 BF8C0F70 D86E0400 02000001 D86E0C08 04000001
```

The direct instruction uses the scalar-address form and VGPR byte offset. Its
first encoding word is `0xDC5CA000`. Its second word is `0x00000001` in this
fixture.

The AS8 whole kernel has one extra `s_and_b32` instruction. This instruction
masks the descriptor base to the admitted 48-bit address. Its literal makes
the instruction two dwords long. The AS1 path has no corresponding mask.
This result explains the one-instruction and two-dword whole-kernel mismatch.

At finalize-isel, both kernels have one common live-in `COPY`. The AS8 kernel
has two additional low-pair `COPY` operations, one `S_AND_B32`, and one
`REG_SEQUENCE`. Register allocation removes the extra copies and sequence.
No `sreg_128` value appears at finalize-isel. The descriptor extent and
configuration fields are not live at the direct pseudo. Before
`si-lower-direct-lds`, both pseudos use only `s[0:1]` for the source address.

Both kernels write `m0` once. Both place `s_nop 0` before the direct load.
Both wait for `vmcnt(0)` before the LDS reads. Both wait for `lgkmcnt(0)`
before they use the LDS read values. Both wait for the final global sink store.
The fixture has one direct operation, so it does not measure multi-use `m0`
hoisting.

The AS1 source and destination MMOs keep the existing conservative alignments.
They print as AS1 128-bit alignment 1 and AS3 1024-byte alignment 1. The new
AS8 route prints an AS8 128-bit source from `%ir.rsrc` and an AS3 1024-byte
alignment-4 destination.

## Tests

The focused tests are:

- `llvm/test/Verifier/AMDGPU/intrinsic-gfx90a-as8-global-load-lds-x4.ll`
- `llvm/test/CodeGen/AMDGPU/gfx90a-as8-global-load-lds-x4.ll`
- `llvm/test/CodeGen/AMDGPU/gfx90a-as8-global-load-lds-x4-invalid.ll`

The verifier test rejects wrong pointer address spaces, a wrong width type, a
wrong width value, nonzero controls, nonconstant immediate controls, poison
and `undef` immediate controls, and alias metadata. It also locks the raw
offset as a non-immediate structural operand. The code-generation tests check
the target and selector gates, native layout, dual MMOs, waits, hazard
handling, final opcode, and encoding.
They also check that the generic path still fails on gfx90a and compiles on
gfx950.

A focused run also covers the existing base verifier, explicit-base lowering,
late `m0`, wait, post-RA schedule, gfx950 gate, and MC encoding tests.

## Limits

This result is CPU-only code generation. It is not GPU execution. It does not
prove dynamic descriptor validity. It does not prove universal source
refinement. It does not prove GEMM speed, occupancy policy, publication-point
prefetch quality, or application correctness. A future caller needs a separate
proof and separate acceptance.
