#!/usr/bin/env python3
"""Check existing gfx90a cache-policy interfaces and fixed invalid requests. Do not run GPU code."""
import argparse
from pathlib import Path
import re
import subprocess

SOURCE = r"""
typedef unsigned int u32;
typedef u32 __attribute__((address_space(1))) *global_u32;
typedef u32 __attribute__((address_space(3))) *local_u32;
#define TEST(P) \
u32 raw_load_##P(__amdgpu_buffer_rsrc_t r) { return __builtin_amdgcn_raw_buffer_load_b32(r, 4*__builtin_amdgcn_workitem_id_x(), 0, P); } \
void raw_store_##P(__amdgpu_buffer_rsrc_t r, u32 v) { __builtin_amdgcn_raw_buffer_store_b32(v, r, 4*__builtin_amdgcn_workitem_id_x(), 0, P); } \
void lds_load_##P(global_u32 p, local_u32 q) { __builtin_amdgcn_global_load_lds(p + __builtin_amdgcn_workitem_id_x(), q, 4, 0, P); } \
void lds_base_##P(global_u32 p, local_u32 q) { __builtin_amdgcn_global_load_lds_base(p, 4*__builtin_amdgcn_workitem_id_x(), q, 4, P); }
TEST(0)
TEST(1)
TEST(2)
TEST(3)
TEST(16)
TEST(17)
TEST(18)
TEST(19)
u32 plain_load(global_u32 p) { return p[__builtin_amdgcn_workitem_id_x()]; }
u32 nt_load(global_u32 p) { return __builtin_nontemporal_load(p + __builtin_amdgcn_workitem_id_x()); }
void plain_store(global_u32 p, u32 v) { p[__builtin_amdgcn_workitem_id_x()] = v; }
void nt_store(global_u32 p, u32 v) { __builtin_nontemporal_store(v, p + __builtin_amdgcn_workitem_id_x()); }
u32 volatile_load(global_u32 p) { return ((volatile u32 __attribute__((address_space(1))) *)p)[__builtin_amdgcn_workitem_id_x()]; }
u32 flat_nt(u32 *p) { return __builtin_nontemporal_load(p + __builtin_amdgcn_workitem_id_x()); }
u32 atomic_used(__amdgpu_buffer_rsrc_t r, int v) { return __builtin_amdgcn_raw_ptr_buffer_atomic_add_i32(v, r, 0, 0, 2); }
void atomic_unused(__amdgpu_buffer_rsrc_t r, int v) { __builtin_amdgcn_raw_ptr_buffer_atomic_add_i32(v, r, 0, 0, 2); }
#define IMAGE(P) \
float image_load_##P(__amdgpu_texture_t r, int x, int y) { return __builtin_amdgcn_image_load_2d_f32_i32(1, x, y, r, 0, P); } \
void image_store_##P(__amdgpu_texture_t r, int x, int y, float v) { __builtin_amdgcn_image_store_2d_f32_i32(v, 1, x, y, r, 0, P); }
IMAGE(0)
IMAGE(1)
IMAGE(2)
IMAGE(3)
IMAGE(16)
u32 scalar_load_0(__amdgpu_buffer_rsrc_t r) { return __builtin_amdgcn_s_buffer_load_i32(r, 0, 0); }
u32 scalar_load_1(__amdgpu_buffer_rsrc_t r) { return __builtin_amdgcn_s_buffer_load_i32(r, 0, 1); }
typedef const u32 __attribute__((address_space(1))) *const_global_u32;
__attribute__((amdgpu_kernel)) void nt_uniform(const_global_u32 p, global_u32 q) {
  q[__builtin_amdgcn_workitem_id_x()] = __builtin_nontemporal_load(p);
}
"""


def run(args):
    return subprocess.run(args, check=True, text=True, capture_output=True,
                          timeout=120).stdout


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bin", type=Path, required=True)
    parser.add_argument("--scratch", type=Path, required=True)
    args = parser.parse_args()
    scratch = args.scratch.expanduser().resolve()
    # Keep generated files outside every Git repository.
    for parent in (scratch, *scratch.parents):
        if (parent / ".git").exists():
            parser.error("--scratch must be outside every Git repository")
    scratch.mkdir(parents=True, exist_ok=True)
    source = scratch / "cache-policy-probe.c"
    obj = scratch / "cache-policy-probe.o"
    source.write_text(SOURCE)
    clang = str(args.bin.resolve() / "clang")
    objdump = str(args.bin.resolve() / "llvm-objdump")
    base = [clang, "--target=amdgcn-amd-amdhsa", "-mcpu=gfx90a",
            "-nogpulib", "-O2"]
    run([*base, "-S", str(source), "-o", str(scratch / "cache-policy-probe.s")])
    run([*base, "-c", str(source), "-o", str(obj)])
    dis = run([objdump, "-d", "--mcpu=gfx90a", str(obj)])
    (scratch / "cache-policy-probe.dis").write_text(dis)

    functions = {}
    name = None
    for line in dis.splitlines():
        match = re.match(r"^[0-9a-fA-F]+ <([^>]+)>:", line)
        if match:
            name = match[1]
            functions[name] = []
        elif name:
            functions[name].append(line)

    checks = 0

    def check(name, opcode, expected, positions):
        nonlocal checks
        lines = [line for line in functions[name]
                 if re.match(r"\s*" + re.escape(opcode) + r"\s", line)]
        if len(lines) != 1:
            raise AssertionError((name, "expected one memory instruction", lines))
        line = lines[0]
        match = re.search(r"//\s*[0-9a-fA-F]+:\s*([0-9a-fA-F]{8})", line)
        if not match:
            raise AssertionError((name, "missing encoded word", line))
        word = int(match[1], 16)
        actual = sum(mask for mask, bit in positions if word & (1 << bit))
        if actual != expected:
            raise AssertionError((name, hex(word), actual, expected))
        checks += 1
        print(f"{name}: policy={actual} word0=0x{word:08x}")

    buffer_bits = [(1, 14), (2, 17), (16, 15)]
    global_bits = [(1, 16), (2, 17), (16, 25)]
    for policy in (0, 1, 2, 3, 16, 17, 18, 19):
        check(f"raw_load_{policy}", "buffer_load_dword", policy, buffer_bits)
        check(f"raw_store_{policy}", "buffer_store_dword", policy, buffer_bits)
        check(f"lds_load_{policy}", "global_load_dword", policy, global_bits)
        check(f"lds_base_{policy}", "global_load_dword", policy, global_bits)
    for policy in (0, 1):
        check(f"scalar_load_{policy}", "s_buffer_load_dword", policy, [(1, 16)])
    for name, opcode, policy in (
        ("plain_load", "global_load_dword", 0),
        ("plain_store", "global_store_dword", 0),
        ("nt_load", "global_load_dword", 3),
        ("nt_store", "global_store_dword", 3),
        ("volatile_load", "global_load_dword", 1),
        ("flat_nt", "flat_load_dword", 3),
    ):
        check(name, opcode, policy, global_bits)
    check("atomic_used", "buffer_atomic_add", 3, buffer_bits)
    check("atomic_unused", "buffer_atomic_add", 2, buffer_bits)
    for policy in (0, 1, 2, 3, 16):
        image_bits = [(1, 13), (2, 25), (16, 7)]
        check(f"image_load_{policy}", "image_load", policy, image_bits)
        check(f"image_store_{policy}", "image_store", policy, image_bits)
    check("nt_uniform", "s_load_dword", 0, [(1, 16)])
    print(f"PASS: {checks} encoded-instruction checks. No GPU execution.")
    rejects = 0
    for builtin, policies in (("raw_buffer_load_b32", (4,)),
                              ("s_buffer_load_i32", (2, 16))):
        for policy in policies:
            bad = scratch / "invalid.c"
            callargs = f"r, 0, {policy}" if builtin.startswith("s_") else f"r, 0, 0, {policy}"
            bad.write_text(f"int bad(__amdgpu_buffer_rsrc_t r) {{ return __builtin_amdgcn_{builtin}({callargs}); }}")
            result = subprocess.run([*base, "-fsyntax-only", str(bad)],
                                    text=True, capture_output=True, timeout=120)
            assert result.returncode and "gfx90a cache policy has unsupported bits" in result.stderr, result.stderr
            rejects += 1
    print(f"PASS: {rejects} negative source checks replace the old silent-drop defects.")
    print("BASELINE LIMIT: Uniform non-temporal loads can select SMEM without GLC/SLC.")
    print("EXPERIMENTAL: SCC checks establish encoding, not hardware cache behavior.")


if __name__ == "__main__":
    main()
