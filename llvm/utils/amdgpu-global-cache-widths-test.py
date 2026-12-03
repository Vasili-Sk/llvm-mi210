#!/usr/bin/env python3
"""Check native gfx90a cache widths. Run printed GPU commands separately.

All generated files stay in --scratch. This checks data and encodings, not
cache effects or performance. Every subprocess has a finite timeout.
"""
import argparse
import pathlib
import re
import subprocess

WIDTHS = (8, 16, 64, 96, 128)
TYPES = {8: 'unsigned char', 16: 'unsigned short', 64: 'u2', 96: 'u3', 128: 'u4'}
LOADS = {8: 16, 16: 18, 32: 20, 64: 21, 96: 22, 128: 23}
STORES = {8: 24, 16: 26, 32: 28, 64: 29, 96: 30, 128: 31}


def run(args):
    return subprocess.run([str(a) for a in args], check=True, timeout=120,
                          text=True, capture_output=True).stdout


def check_object(b, obj):
    dump = run([b / 'llvm-objdump', '-d', '--mcpu=gfx90a', obj])
    obj.with_suffix('.dump').write_text(dump)
    seen = {}
    name = None
    for line in dump.splitlines():
        label = re.search(r'<(width_(\d+)_[du]_[01]_([0-3]))>:', line)
        if label:
            name, width, policy = label.group(1), int(label.group(2)), int(label.group(3))
            seen[name] = []
        # Strict GI at O0 reads kernel arguments with GLOBAL VMEM. These
        # ordinary reads use the ABI kernarg SGPR pair, not our off form.
        if re.search(r'global_load_dwordx2 .*s\[8:9\]', line):
            continue
        if re.search(r'\bglobal_(load|store)_', line):
            assert name, line
            words = re.search(r'//\s*[0-9A-Fa-f]+:\s*([0-9A-Fa-f]{8})', line)
            assert words, line
            word = int(words.group(1), 16)
            assert ((word >> 14) & 3) == 2, line  # GLOBAL, not FLAT.
            assert ((word >> 16) & 3) == policy, (name, line)
            assert not word & (1 << 25), line  # No SCC/reserved field.
            seen[name].append((word >> 18) & 127)
    assert len(seen) == len(WIDTHS) * 16, seen
    for name, ops in seen.items():
        width = int(name.split('_')[1])
        expected = [LOADS[width], STORES[width]]
        if width < 32:
            expected.append(STORES[32])  # Check zero extension after promotion.
        assert ops == expected, (name, ops, expected)
    return sum(map(len, seen.values()))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bin', type=pathlib.Path, required=True)
    parser.add_argument('--scratch', type=pathlib.Path, required=True)
    parser.add_argument('--rocm', type=pathlib.Path, default=pathlib.Path('/opt/rocm-7.2.1'))
    args = parser.parse_args()
    b, w = args.bin.resolve(), args.scratch.resolve()
    if any((x / '.git').exists() for x in (w, *w.parents)):
        parser.error('scratch must be outside Git')
    w.mkdir(parents=True, exist_ok=True)
    source = ''.join(f'typedef unsigned u{n} __attribute__((ext_vector_type({n})));\n' for n in (2, 3, 4))
    for width in WIDTHS:
        for kind in ('d', 'u'):
            for space in (0, 1):
                for policy in range(4):
                    named = f'__AMDCACHE({"L1_NO_REUSE" if policy & 1 else "L1_NORMAL"}, {"L2_STREAM" if policy & 2 else "L2_NORMAL"})'
                    attr = '__attribute__((address_space(1)))' if space else ''
                    offset = '1' if width == 8 else '2' if width == 16 else '(i & 1 ? 12 : 4)'
                    source += f'''extern "C" __attribute__((global))
void width_{width}_{kind}_{space}_{policy}(unsigned char {attr} *out, const unsigned char {attr} *in) {{
  unsigned i = {"__builtin_amdgcn_workitem_id_x()" if kind == 'd' else '0'};
  unsigned off = i * 32 + {offset};
  {TYPES[width]} bits = __builtin_amdgcn_global_load_cache_b{width}((const void {attr} *)(in + off), {named});
  __builtin_amdgcn_global_store_cache_b{width}((void {attr} *)(out + off), bits, {named});
'''
                    if width < 32:
                        source += f'  unsigned promoted = bits;\n  __builtin_amdgcn_global_store_cache_b32((void {attr} *)(out + i * 32 + 28), promoted, {named});\n'
                    source += '}\n'
    (w / 'kernels.hip').write_text(source)
    checks = 0
    for opt in (0, 2, 3):
        ir = w / f'kernels-O{opt}.ll'
        run([b / 'clang', '-cc1', '-triple', 'amdgcn-amd-amdhsa', '-target-cpu', 'gfx90a',
             '-x', 'hip', '-fcuda-is-device', f'-O{opt}', '-emit-llvm', w / 'kernels.hip', '-o', ir])
        text = ir.read_text()
        if opt == 0:
            assert 'addrspacecast ptr' in text
        assert '!tbaa' not in '\n'.join(l for l in text.splitlines() if 'call ' in l)
        bc = w / f'kernels-O{opt}.bc'
        run([b / 'llvm-as', ir, '-o', bc])
        linked = w / f'linked-O{opt}.bc'
        run([b / 'llvm-link', bc, '-o', linked])
        # Keep the actual requested optimization level, including O0.
        run([b / 'opt', f'-passes=default<O{opt}>', linked, '-o', linked])
        for selector in ('dag', 'gi'):
            obj = w / f'kernels-O{opt}-{selector}.o'
            run([b / 'llc', '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a', '-verify-machineinstrs', f'-O={opt}',
                 *(['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []),
                 '-filetype=obj', linked, '-o', obj])
            checks += check_object(b, obj)
            run([b / 'ld.lld', '-shared', obj, '-o', obj.with_suffix('.hsaco')])
    for selector in ('dag', 'gi'):
        image = w / f'lto-{selector}.hsaco'
        run([b / 'ld.lld', '-shared', '-plugin-opt=mcpu=gfx90a',
             *(['--mllvm=-global-isel', '--mllvm=-global-isel-abort=1'] if selector == 'gi' else []),
             w / 'kernels-O2.bc', '-o', image])
        checks += check_object(b, image)
    rejects = 0
    for width in WIDTHS:
        ty = 'i32' if width < 32 else f'<{width // 32} x i32>'
        for store in (False, True):
            for policy in (-1, 4, 16, 32, -2147483648):
                op, result = ('store', 'void') if store else ('load', ty)
                params = f'ptr addrspace(1), {ty}, i32 immarg' if store else 'ptr addrspace(1), i32 immarg'
                callargs = f'ptr addrspace(1) %p, {ty + " zeroinitializer, " if store else ""}i32 {policy}'
                bad = w / 'invalid.ll'
                bad.write_text(f'''declare {result} @llvm.amdgcn.global.{op}.cache.b{width}({params})
define amdgpu_kernel void @invalid(ptr addrspace(1) %p) {{
  {"" if store else "%v = "}call {result} @llvm.amdgcn.global.{op}.cache.b{width}({callargs})
  {"" if store else f"store {ty} %v, ptr addrspace(1) %p"}
  ret void
}}
''')
                bc = w / 'invalid.bc'
                run([b / 'llvm-as', bad, '-o', bc])
                for inp in (bad, bc):
                    for selector in ('dag', 'gi'):
                        proc = subprocess.run([str(b / 'llc'), '-mcpu=gfx90a', '-mtriple=amdgcn-amd-amdhsa',
                            *(['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []),
                            str(inp), '-o', '/dev/null'], text=True, capture_output=True, timeout=120)
                        assert proc.returncode and 'requires policy from 0 to 3' in proc.stderr, proc.stderr
                        rejects += 1
    structural = lto_rejects = 0
    for width in WIDTHS:
        ty = 'i32' if width < 32 else f'<{width // 32} x i32>'
        for store in (False, True):
            for mode, message in [('target', 'requires gfx90a'),
                                  ('metadata', 'rejects nontemporal metadata'),
                                  ('policy', 'requires policy from 0 to 3'),
                                  ('immarg', 'immarg operand has non-immediate parameter'),
                                  ('type', 'type expected'), ('space', 'type expected')]:
                data = 'i64' if mode == 'type' else ty
                ptr = 'ptr' if mode == 'space' else 'ptr addrspace(1)'
                policy = '%policy' if mode == 'immarg' else '4' if mode == 'policy' else '0'
                metadata = ', !nontemporal !0' if mode == 'metadata' else ''
                op, result = ('store', 'void') if store else ('load', data)
                params = f'{ptr}, {data}, i32 immarg' if store else f'{ptr}, i32 immarg'
                callargs = f'{ptr} %p, {data + " zeroinitializer, " if store else ""}i32 {policy}'
                bad = w / 'invalid.ll'
                layout = re.search(r'^target datalayout = .*$', text, re.MULTILINE)[0]
                bad.write_text(f'''{layout}
target triple = "amdgcn-amd-amdhsa"
declare {result} @llvm.amdgcn.global.{op}.cache.b{width}({params})
define amdgpu_kernel void @invalid({ptr} %p, i32 %policy) {{
  {"" if store else "%v = "}call {result} @llvm.amdgcn.global.{op}.cache.b{width}({callargs}){metadata}
  {"" if store else f"store {data} %v, {ptr} %p"}
  ret void
}}
!0 = !{{i32 1}}
''')
                bc = w / 'invalid.bc'
                invalid_ir = mode in ('immarg', 'type', 'space')
                if invalid_ir:
                    proc = subprocess.run([str(b / 'llvm-as'), str(bad), '-o', '/dev/null'],
                                          text=True, capture_output=True, timeout=120)
                    assert proc.returncode and message in proc.stderr, proc.stderr
                    structural += 1
                run([b / 'llvm-as', *(['-disable-verify'] if invalid_ir else []), bad, '-o', bc])
                for inp in (bad, bc):
                    for selector in ('dag', 'gi'):
                        flags = ['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []
                        proc = subprocess.run([str(b / 'llc'), '-mcpu=gfx942' if mode == 'target' else '-mcpu=gfx90a',
                            *flags, str(inp), '-o', '/dev/null'], text=True, capture_output=True, timeout=120)
                        assert proc.returncode and message in proc.stderr, (mode, proc.stderr)
                        structural += 1
                if mode == 'policy':
                    for selector in ('dag', 'gi'):
                        flags = ['--mllvm=-global-isel', '--mllvm=-global-isel-abort=1'] if selector == 'gi' else []
                        proc = subprocess.run([str(b / 'ld.lld'), '-shared', '-plugin-opt=mcpu=gfx90a',
                            *flags, str(bc), '-o', str(w / 'invalid.hsaco')], text=True, capture_output=True, timeout=120)
                        assert proc.returncode and message in proc.stderr, proc.stderr
                        lto_rejects += 1
    runtime = pathlib.Path(__file__).resolve().parent.parent / 'test/CodeGen/AMDGPU/Inputs/global-cache-widths-runtime.cpp'
    run(['g++', '-std=c++17', '-D__HIP_PLATFORM_AMD__', f'-I{args.rocm}/include', runtime,
         f'-L{args.rocm}/lib', f'-Wl,-rpath,{args.rocm}/lib', '-lamdhip64', '-o', w / 'runtime'])
    print(f'PASS: {checks} encoded accesses; {rejects} direct IR/bitcode policy rejections; '
          f'{structural} target/metadata/IR checks; {lto_rejects} LLD LTO rejections.')
    for image in [f'kernels-O{o}-{s}' for o in (0, 2, 3) for s in ('dag', 'gi')] + ['lto-dag', 'lto-gi']:
        print(f'GPU command: ~/mi210_lock {w}/runtime {w}/{image}.hsaco')


if __name__ == '__main__':
    main()
