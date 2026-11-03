# Guarded AS8 B1 CPU integration

## Accepted scope

The manager accepts the bounded C3 CPU gate at implementation commit
`1aadc87ffa1f82b75f296c5e173160503b64c915`.
Fresh GPT Sol verification found no source or CPU-image blocker.
The manager checked the corrected report against the raw evidence.
The manager also replayed the complete-symbol image audit.
All four replay results match the archived facts.

This gate does not approve GPU execution or deployment.
It does not prove numerical correctness, actual residency or speed.
The feature stays off by default.
The existing explicit unknown-cost flag remains required.

The implementation uses the mechanism in
[AMDGPUAS8DirectLDSPrototype.md](AMDGPUAS8DirectLDSPrototype.md).
The accepted C2 proof lane is `spec-test-as8-caller-proof` at
`7d1b5fa07de82580d76ac0f892193ccfa8bbd6b4`.

## Exact input and contract

Input: `llvm/test/CodeGen/AMDGPU/Inputs/direct-lds-cfg-v2-actual-b1.ll`.

Input SHA-256:
`3fe02e4df4d50a2472fb5f76090744fbcd7e3ea6c7d30c494bd703f172b9d6e7`.

The pass binds seven integer roots to seven shared freezes.
It preserves the existing N freeze.
It checks the original group IDs and exact dispatch geometry.
It checks the same AS8 snapshots that feed all 24 fast producers.
The complete integer and resource predicate feeds workgroup agreement.
Only the agreed result selects the fast path.
The classic path keeps its original resource uses.
A geometry failure bypasses the collective.
The defined byte-68 value `20` selects classic.

The payload occupies LDS bytes 0 through 24575.
Four vote words occupy bytes 24576 through 24591.
The total LDS reservation is 24592 bytes.
The two regions do not overlap.
The pass does not relax resource, spill or occupancy gates.

## Reproduced CPU checks

- All 27 focused LLVM tests passed.
- All 462 driver subprocesses returned zero.
- All seven valid-IR structural mutations failed their intended audit checks.
- All 98 rejected policy inputs kept identical output in all four flag modes.
- Fresh source-prefix, machine-prefix, uniformity and agreement checks passed.
- The manager verified all 76 listed independent archive payload hashes.

The four images combine `-O2` or `-O3` with `-enable-new-pm=0` or `1`.
The PM switch selects the LLVM IR pass manager inside `llc`.
It does not select a different AMDGPU backend code generator.
All four objects are byte-identical.
Each object has 88248 bytes.
Each selected ELF symbol has 29200 bytes.
The audit binds every decoded instruction word to the complete symbol extent.

Object SHA-256:
`1ed871d9ac719872c979cfe4721abde63e2caeacd41fba76c9830c1e971d2916`.

| Static image fact | Value |
|---|---:|
| Fast `global_load_dwordx4` operations with `lds` | 24 |
| Fast publication groups | 4 groups of 6 |
| Classic `buffer_load_dwordx4` operations | 24 |
| Classic / fast `ds_write_b128` operations | 24 / 0 |
| Classic / fast `ds_read_b128` operations | 48 / 96 |
| MFMA operations per branch | 256 |
| Stage barriers per branch | 12 |
| SGPR / VGPR / AGPR counts | 100 / 252 / 0 |
| SGPR / VGPR spill counts | 0 / 0 |
| LDS / private segment bytes | 24592 / 0 |
| Kernarg bytes / alignment | 136 / 8 |

The final ABI enables the dispatch pointer.
It adds no kernel argument.
These static facts do not prove runtime performance.
The fast branch has more LDS reads than the classic branch.
Do not infer a speed gain from the removed DS writes.

## Durable evidence

Evidence directory: `/home/vasilisk/evidence/compiler/`.

- Worker report: `as8-b1-c3-cpu-integration-worker.md`.
- Corrected verifier report: `as8-b1-c3-cpu-integration-independent-verification.md`.
- Worker archive: `as8-b1-c3-cpu-integration-1aadc87ff-evidence.tar.gz`.
- Independent archive: `as8-b1-c3-cpu-integration-independent-1aadc87ff-evidence.tar.gz`.

The corrected verifier report has SHA-256
`71538161cd4bfd6c9092ae4b9a060fbe4f82d76e7e8270ca21e86fff81e6e9a0`.
It fixes stale prose paths, opcodes, register pairs and instruction addresses.
The raw CPU audit results did not change.

The worker archive has 881976 bytes and SHA-256
`b1b9abe05698e06e1407fdf6b44d17edff6d0243caab696649ae8b464ae7e7ad`.
Its image checksum list covers 12 files only.
Its outer archive hash covers the remaining payloads.

The independent archive has 2515560 bytes and SHA-256
`8a018d407617f90d655fea037002139ddf309d54a1c325c665d60c73dead32ab`.
It has 77 regular files.
Its manifest covers all other 76 regular files.
The outer archive hash covers the manifest.

## Remaining gates

No GPU query, GPU execution, numerical test or benchmark ran in C3.
The full LLVM test suite did not run.
The proof does not cover a general kernel family.
GPU word order and runtime admission remain open.
A bounded GPU correctness plan needs separate approval before execution.
Performance work follows correctness and runtime admission.
