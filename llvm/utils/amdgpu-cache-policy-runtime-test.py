#!/usr/bin/env python3
"""Build existing-policy correctness kernels. Run emitted commands under the GPU lock."""
import argparse
from pathlib import Path
import re
import subprocess


def run(args):
    return subprocess.run([str(x) for x in args], check=True, text=True,
                          capture_output=True, timeout=120).stdout


def check_object(dump):
    families = {
        'raw': (('buffer_load_dword', 'buffer_store_dword'), ((1, 14), (2, 17), (16, 15))),
        'typed': (('tbuffer_load_format_x', 'tbuffer_store_format_x'), ((1, 14), (2, 54), (16, 53))),
        'scalar': (('s_buffer_load_dword',), ((1, 16),)),
        'lds': (('global_load_dword',), ((1, 16), (2, 17), (16, 25))),
        'buffer_lds': (('buffer_load_dword',), ((1, 14), (2, 17), (16, 15))),
        'fat7_lds': (('buffer_load_dword',), ((1, 14), (2, 17), (16, 15))),
        'image': (('image_load', 'image_store'), ((1, 13), (2, 25), (16, 7))),
        'atomic_used': (('buffer_atomic_add',), ((1, 14), (2, 17), (16, 15))),
        'atomic_unused': (('buffer_atomic_add',), ((1, 14), (2, 17), (16, 15))),
    }
    functions = {}
    name = None
    for line in dump.splitlines():
        label = re.match(r'^[0-9a-fA-F]+ <([^>]+)>:', line)
        if label:
            name = label[1]
            functions[name] = []
        elif name:
            functions[name].append(line)
    assert len(functions) == 30, functions.keys()
    checks = 0
    for name, lines in functions.items():
        kind, policy = name.rsplit('_', 1)
        opcodes, positions = families[kind]
        expected = int(policy) | (1 if kind == 'atomic_used' else 0)
        for opcode in opcodes:
            found = [line for line in lines if re.match(r'\s*' + opcode + r'\s', line)]
            assert len(found) == 1, (name, opcode, found)
            words = re.search(r'//\s*[0-9a-fA-F]+:\s*([0-9a-fA-F]{8}) ([0-9a-fA-F]{8})', found[0])
            assert words, found[0]
            word = int(words[1], 16) | (int(words[2], 16) << 32)
            actual = sum(mask for mask, bit in positions if word & (1 << bit))
            assert actual == expected, (name, opcode, actual, expected)
            checks += 1
    return checks


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--c-lds-readback', action='store_true', help='reproduce the inherited C LDS readback defect')
    p.add_argument('--bin', type=Path, required=True)
    p.add_argument('--scratch', type=Path, required=True)
    p.add_argument('--rocm', type=Path, default=Path('/opt/rocm-7.2.1'))
    a = p.parse_args()
    b, w = a.bin.resolve(), a.scratch.resolve()
    if any((x / '.git').exists() for x in (w, *w.parents)):
        p.error('scratch must be outside Git')
    w.mkdir(parents=True, exist_ok=True)
    inputs = Path(__file__).resolve().parent.parent / 'test/CodeGen/AMDGPU/Inputs'
    ir = w / 'kernels.ll'
    run([b / 'clang', '-cc1', '-triple', 'amdgcn-amd-amdhsa', '-target-cpu', 'gfx90a',
         *(['-DCACHE_POLICY_C_LDS_READBACK'] if a.c_lds_readback else []),
         '-x', 'hip', '-fcuda-is-device', '-O2', '-emit-llvm', inputs / 'cache-policy-runtime.hip', '-o', ir])
    text = ir.read_text()
    # There is no public MTBUF builtin. Replace only the marked raw operations
    # in typed kernels with existing typed IR intrinsics (32-bit UINT format).
    def typed(m):
        body = m[0]
        body = body.replace('llvm.amdgcn.raw.ptr.buffer.load.i32', 'llvm.amdgcn.raw.ptr.tbuffer.load.i32')
        body = body.replace('llvm.amdgcn.raw.ptr.buffer.store.i32', 'llvm.amdgcn.raw.ptr.tbuffer.store.i32')
        body = re.sub(r'(@llvm.amdgcn.raw.ptr.tbuffer.(?:load|store).i32\([^\n]*), i32 (\d+)\)', r'\1, i32 68, i32 \2)', body)
        return body
    text, n = re.subn(r'define[^\n]*@typed_[0-3]\([^}]+\n}', typed, text)
    assert n == 4
    text += '\ndeclare i32 @llvm.amdgcn.raw.ptr.tbuffer.load.i32(ptr addrspace(8), i32, i32, i32 immarg, i32 immarg)\n'
    text += 'declare void @llvm.amdgcn.raw.ptr.tbuffer.store.i32(i32, ptr addrspace(8), i32, i32, i32 immarg, i32 immarg)\n'
    # Reuse the same documented transfer and LDS readback through the existing
    # AS7 wrapper route. SWZ=8 remains a compiler control; descriptor
    # swizzling stays disabled. No extra hardware cache bit is requested.
    for space in (7,):
        for policy in range(4):
            match = re.search(r'^define[^\n]*@buffer_lds_' + str(policy) + r'\([\s\S]+?^}', text, re.MULTILINE)
            assert match
            body = match[0].replace(f'@buffer_lds_{policy}(', f'@fat{space}_lds_{policy}(')
            pattern = (r'(?m)^  tail call void @llvm.amdgcn.raw.ptr.buffer.load.lds\('
                       r'ptr addrspace\(8\)(?: nonnull)? (%[\w.]+), '
                       r'(ptr addrspace\(3\).*?), i32 4, i32 ([^,]+), i32 0, i32 0, i32 (\d+)\)')
            def wrap(m):
                return (f'  %fat.offset = getelementptr i8, ptr addrspace({space}) {m[1]}, i32 {m[3]}\n'
                        f'  call void @llvm.amdgcn.load.to.lds.p{space}(ptr addrspace({space}) %fat.offset, '
                        f'{m[2]}, i32 4, i32 0, i32 {policy | 8})')
            body, count = re.subn(pattern, wrap, body)
            assert count == 1, body
            body = body.replace('ptr addrspace(8)', f'ptr addrspace({space})')
            body = body.replace('make.buffer.rsrc.p8.', f'make.buffer.rsrc.p{space}.')
            text += '\n' + body + '\n'
        text += f'declare void @llvm.amdgcn.load.to.lds.p{space}(ptr addrspace({space}), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg)\n'
        text += f'declare ptr addrspace({space}) @llvm.amdgcn.make.buffer.rsrc.p{space}.p1.i64(ptr addrspace(1), i16, i64, i32)\n'
    ir.write_text(text)
    checks = 0
    for selector in ('dag', 'gi'):
        obj = w / f'kernels-{selector}.o'
        run([b / 'llc', '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a', '-verify-machineinstrs',
             *(['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []),
             '-filetype=obj', ir, '-o', obj])
        dump = run([b / 'llvm-objdump', '-d', '--mcpu=gfx90a', obj])
        (w / f'kernels-{selector}.dump').write_text(dump)
        checks += check_object(dump)
        run([b / 'ld.lld', '-shared', obj, '-o', w / f'kernels-{selector}.hsaco'])
    run(['g++', '-std=c++17', '-D__HIP_PLATFORM_AMD__', f'-I{a.rocm}/include',
         inputs / 'cache-policy-runtime.cpp', f'-L{a.rocm}/lib', f'-Wl,-rpath,{a.rocm}/lib',
         '-lamdhip64', '-o', w / 'runtime'])
    print(f'PASS: {checks} runtime-image object-word checks; 30 kernels per selector.')
    for selector in ('dag', 'gi'):
        print(f'GPU command: ~/mi210_lock {w}/runtime {w}/kernels-{selector}.hsaco')


if __name__ == '__main__':
    main()
