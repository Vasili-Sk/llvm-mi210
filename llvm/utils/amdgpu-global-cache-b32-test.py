#!/usr/bin/env python3
"""Test the fixed gfx90a cache API. This is not the old-interface baseline.

All generated files stay in --scratch. GPU execution is a separate command:
  ~/mi210_lock <scratch>/runtime <scratch>/kernels-dag.hsaco
The runtime checks values only. It does not measure cache effects.
"""
import argparse
import pathlib
import re
import subprocess


def run(args, **kwargs):
    return subprocess.run([str(a) for a in args], check=True, timeout=120,
                          text=True, capture_output=True, **kwargs).stdout


def check_object(b, obj):
    w = obj.parent
    checks = 0
    dump = run([b / 'llvm-objdump', '-d', '--mcpu=gfx90a', obj])
    (w / f'{obj.stem}.dump').write_text(dump)
    seen = {}
    name = None
    for line in dump.splitlines():
        label = re.search(r'<(cache_[du]_[0-3])>:', line)
        if label:
            name = label.group(1)
            seen[name] = []
        if re.search(r'\bglobal_(load|store)_dword\b', line):
            words = re.search(r'//\s*[0-9A-Fa-f]+:\s*([0-9A-Fa-f]{8})', line)
            assert words, line
            word = int(words.group(1), 16)
            actual = ((word >> 16) & 1) | (((word >> 17) & 1) << 1)
            assert actual == int(name[-1]), (name, line, actual)
            # GLOBAL reserved/SCC bit must remain zero on gfx90a.
            assert not word & (1 << 25), (name, line)
            seen[name].append('load' if 'global_load' in line else 'store')
            checks += 1
    assert len(seen) == 8, seen
    assert all(v == ['load', 'store'] for v in seen.values()), seen
    return checks


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bin', type=pathlib.Path, required=True)
    parser.add_argument('--scratch', type=pathlib.Path, required=True)
    parser.add_argument('--rocm', type=pathlib.Path, default=pathlib.Path('/opt/rocm-7.2.1'))
    args = parser.parse_args()
    args.scratch.mkdir(parents=True, exist_ok=True)
    b, w = args.bin.resolve(), args.scratch.resolve()
    source = ''
    for divergent in (False, True):
        for policy in range(4):
            name = f'cache_{"d" if divergent else "u"}_{policy}'
            l1 = 'L1_NO_REUSE' if policy & 1 else 'L1_NORMAL'
            l2 = 'L2_STREAM' if policy & 2 else 'L2_NORMAL'
            named_policy = f'__AMDCACHE({l1}, {l2})'
            source += f'''extern "C" __attribute__((global))
void {name}(unsigned *out, const unsigned *in) {{
  unsigned i = {"__builtin_amdgcn_workitem_id_x()" if divergent else "0"};
  unsigned bits = __builtin_amdgcn_global_load_cache_b32((const void *)(in + i), {named_policy});
  __builtin_amdgcn_global_store_cache_b32((void *)(out + i), bits, {named_policy});
}}
'''
    (w / 'kernels.hip').write_text(source)
    checks = 0
    for opt in (0, 2, 3):
        ir = w / f'kernels-O{opt}.ll'
        run([b / 'clang', '-cc1', '-triple', 'amdgcn-amd-amdhsa',
             '-target-cpu', 'gfx90a', '-x', 'hip', '-fcuda-is-device',
             f'-O{opt}', '-emit-llvm', w / 'kernels.hip', '-o', ir])
        text = ir.read_text()
        if opt == 0:
            assert 'addrspacecast ptr' in text
        assert '!tbaa' not in '\n'.join(l for l in text.splitlines() if 'call ' in l)
        bc = w / f'kernels-O{opt}.bc'
        run([b / 'llvm-as', ir, '-o', bc])
        # Exercise a bitcode link and optimization round trip.
        linked = w / f'linked-O{opt}.bc'
        run([b / 'llvm-link', bc, '-o', linked])
        run([b / 'opt', '-passes=default<O2>', linked, '-o', linked])
        for selector in ('dag', 'gi'):
            obj = w / f'kernels-O{opt}-{selector}.o'
            run([b / 'llc', '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a',
                 '-verify-machineinstrs', f'-O={opt}',
                 *(['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []),
                 '-filetype=obj', linked, '-o', obj])
            checks += check_object(b, obj)
            if opt == 2:
                run([b / 'ld.lld', '-shared', obj, '-o', w / f'kernels-{selector}.hsaco'])
    # Run actual linker LTO with both selectors, not only llvm-link.
    for selector in ('dag', 'gi'):
        image = w / f'lto-{selector}.hsaco'
        run([b / 'ld.lld', '-shared', '-plugin-opt=mcpu=gfx90a',
             *(['--mllvm=-global-isel', '--mllvm=-global-isel-abort=1'] if selector == 'gi' else []),
             w / 'kernels-O2.bc', '-o', image])
        checks += check_object(b, image)
    # Invalid policies reach both backends through direct IR and bitcode.
    rejects = 0
    for store in (False, True):
        for policy in (-1, 4, 16, 32, -2147483648):
            op = 'store' if store else 'load'
            decl = ('void' if store else 'i32')
            params = 'ptr addrspace(1), i32, i32 immarg' if store else 'ptr addrspace(1), i32 immarg'
            callargs = f'ptr addrspace(1) %p, {"i32 42, " if store else ""}i32 {policy}'
            bad = w / 'invalid.ll'
            bad.write_text(f'''declare {decl} @llvm.amdgcn.global.{op}.cache.b32({params})
define amdgpu_kernel void @invalid(ptr addrspace(1) %p) {{
  {"" if store else "%v = "}call {decl} @llvm.amdgcn.global.{op}.cache.b32({callargs})
  {"" if store else "store i32 %v, ptr addrspace(1) %p"}
  ret void
}}
''')
            bc = w / 'invalid.bc'
            run([b / 'llvm-as', bad, '-o', bc])
            for inp in (bad, bc):
                for selector in ('dag', 'gi'):
                    result = subprocess.run([str(b / 'llc'), '-mcpu=gfx90a',
                        '-mtriple=amdgcn-amd-amdhsa',
                        *(['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []),
                        str(inp), '-o', '/dev/null'], text=True, capture_output=True, timeout=120)
                    assert result.returncode and 'requires policy from 0 to 3' in result.stderr, result.stderr
                    rejects += 1
    runtime = pathlib.Path(__file__).resolve().parent.parent / 'test/CodeGen/AMDGPU/Inputs/global-cache-b32-runtime.cpp'
    run(['g++', '-std=c++17', '-D__HIP_PLATFORM_AMD__', f'-I{args.rocm}/include',
         runtime, f'-L{args.rocm}/lib', f'-Wl,-rpath,{args.rocm}/lib', '-lamdhip64',
         '-o', w / 'runtime'])
    print(f'PASS: {checks} encoded accesses; {rejects} direct IR/bitcode policy rejections.')
    for image in ('kernels-dag', 'kernels-gi', 'lto-dag', 'lto-gi'):
        print(f'GPU command: ~/mi210_lock {w}/runtime {w}/{image}.hsaco')


if __name__ == '__main__':
    main()
