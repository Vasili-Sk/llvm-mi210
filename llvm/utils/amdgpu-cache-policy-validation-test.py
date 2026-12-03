#!/usr/bin/env python3
"""Check existing gfx90a policies through IR, bitcode, and object words.

This does not run GPU code. Use amdgpu-cache-policy-runtime-test.py for execution.
All generated files must stay outside Git repositories.
"""
import argparse
import itertools
from pathlib import Path
import re
import subprocess


def run(args):
    return subprocess.run([str(a) for a in args], check=True, text=True,
                          capture_output=True, timeout=120).stdout


def cases():
    # name, result, argument types, call arguments, opcode, hardware positions,
    # supported hardware and compiler bits. Scalar policy is always SMEM-safe.
    buf = [(1, 14), (2, 17), (16, 15)]
    typed = [(1, 14), (2, 54), (16, 53)]
    glob = [(1, 16), (2, 17), (16, 25)]
    for ptr in (False, True):
        r = 'ptr addrspace(8)' if ptr else '<4 x i32>'
        for structured in (False, True):
            prefix = ('struct' if structured else 'raw') + ('.ptr' if ptr else '')
            index = ', i32' if structured else ''
            idxarg = ', i32 0' if structured else ''
            for typed_op in (False, True):
                family = 'tbuffer' if typed_op else 'buffer'
                fmt = ', i32 immarg' if typed_op else ''
                fmtarg = ', i32 68' if typed_op else ''  # 32-bit UINT
                ty = f'{r}{index}, i32, i32{fmt}, i32 immarg'
                args = f'{r} %r{idxarg}, i32 %offset, i32 0{fmtarg}, i32 POLICY'
                for store in (False, True):
                    op = 'store' if store else 'load'
                    yield (f'{prefix}.{family}.{op}.i32', 'void' if store else 'i32',
                           ('i32, ' if store else '') + ty,
                           ('i32 42, ' if store else '') + args,
                           ('tbuffer_' + op + '_format_x') if typed_op else ('buffer_' + op + '_dword'),
                           typed if typed_op else buf, [1, 2, 8, 16, 0x80000000], r)
            # MUBUF format operations use descriptor format, not MTBUF format.
            for store in (False, True):
                op = 'store' if store else 'load'
                yield (f'{prefix}.buffer.{op}.format.f32', 'void' if store else 'float',
                       ('float, ' if store else '') + f'{r}{index}, i32, i32, i32 immarg',
                       ('float 1.0, ' if store else '') + f'{r} %r{idxarg}, i32 %offset, i32 0, i32 POLICY',
                       f'buffer_{op}_format_x', buf, [1, 2, 8, 16, 0x80000000], r)
            # Atomic loads use transfer opcodes. Explicit GLC is not RMW GLC.
            aprefix = ('struct' if structured else 'raw') + ('.ptr' if ptr else '')
            yield (f'{aprefix}.atomic.buffer.load.i32', 'i32', f'{r}{index}, i32, i32, i32 immarg',
                   f'{r} %r{idxarg}, i32 %offset, i32 0, i32 POLICY',
                   'buffer_load_dword', buf, [1, 2, 8, 16, 0x80000000], r)
            # RMW has an implicit return-selection GLC bit.
            ty = f'i32, {r}{index}, i32, i32, i32 immarg'
            args = f'i32 1, {r} %r{idxarg}, i32 %offset, i32 0, i32 POLICY'
            yield (f'{prefix}.buffer.atomic.add.i32', 'i32', ty, args,
                   'buffer_atomic_add', buf, [2, 8, 16, 0x80000000], r)
        name = 'ptr.s.buffer.load.i32' if ptr else 's.buffer.load.i32'
        yield (name, 'i32', f'{r}, i32, i32 immarg',
               f'{r} %r, i32 0, i32 POLICY', 's_buffer_load_dword',
               [(1, 16)], [1], r)
        yield (name, 'i32', f'{r}, i32, i32 immarg',
               f'{r} %r, i32 %offset, i32 POLICY', 'buffer_load_dword', buf, [1], r)
    for op in ('load', 'store'):
        store = op == 'store'
        yield (f'image.{op}.2d.f32.i32.v8i32', 'void' if store else 'float',
               ('float, ' if store else '') + 'i32 immarg, i32, i32, <8 x i32>, i32 immarg, i32 immarg',
               ('float 1.0, ' if store else '') + 'i32 1, i32 %offset, i32 0, <8 x i32> %r, i32 0, i32 POLICY',
               f'image_{op}', [(1, 13), (2, 25), (16, 7)], [1, 2, 16, 0x80000000], '<8 x i32>')
    yield ('image.atomic.add.2d.i32.i32', 'i32',
           'i32, i32, i32, <8 x i32>, i32 immarg, i32 immarg',
           'i32 1, i32 %offset, i32 0, <8 x i32> %r, i32 0, i32 POLICY',
           'image_atomic_add', [(1, 13), (2, 25), (16, 7)], [2, 16, 0x80000000], '<8 x i32>')
    yield ('image.getresinfo.2d.v4f32.i32', '<4 x float>',
           'i32 immarg, i32, <8 x i32>, i32 immarg, i32 immarg',
           'i32 15, i32 %offset, <8 x i32> %r, i32 0, i32 POLICY',
           'image_get_resinfo', [(1, 13), (2, 25), (16, 7)], [1, 2, 16], '<8 x i32>')
    yield ('image.getlod.2d.v2f32.f32', '<2 x float>',
           'i32 immarg, float, float, <8 x i32>, <4 x i32>, i1 immarg, i32 immarg, i32 immarg',
           'i32 3, float 0.0, float 0.0, <8 x i32> %r, <4 x i32> zeroinitializer, i1 false, i32 0, i32 POLICY',
           'image_get_lod', [(1, 13), (2, 25), (16, 7)], [1, 2, 16], '<8 x i32>')
    yield ('global.load.lds', 'void', 'ptr addrspace(1), ptr addrspace(3), i32 immarg, i32 immarg, i32 immarg',
           'ptr addrspace(1) %r, ptr addrspace(3) %lds, i32 4, i32 0, i32 POLICY',
           'global_load_dword', glob, [1, 2, 16, 0x80000000], 'ptr addrspace(1)')
    for ptr in (False, True):
        r = 'ptr addrspace(8)' if ptr else '<4 x i32>'
        prefix = 'raw.ptr' if ptr else 'raw'
        yield (f'{prefix}.buffer.load.lds', 'void', f'{r}, ptr addrspace(3), i32 immarg, i32, i32, i32 immarg, i32 immarg',
               f'{r} %r, ptr addrspace(3) %lds, i32 4, i32 %offset, i32 0, i32 0, i32 POLICY',
               'buffer_load_dword', buf, [1, 2, 8, 16, 0x80000000], r)


def ir(case, policy, label='test', used=True):
    name, ret, types, args, _, _, _, r = case
    decl = f'declare {ret} @llvm.amdgcn.{name}({types})\n'
    call = f'{"%value = " if ret != "void" else ""}call {ret} @llvm.amdgcn.{name}({args.replace("POLICY", str(policy))})'
    result = 'ret void' if ret == 'void' or not used else f'ret {ret} %value'
    function_ret = ret if used else 'void'
    return decl + f'define {function_ret} @{label}({r} inreg %r, i32 %offset, ptr addrspace(3) inreg %lds) {{\n {call}\n {result}\n}}\n'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--bin', type=Path, required=True)
    parser.add_argument('--scratch', type=Path, required=True)
    a = parser.parse_args()
    b, w = a.bin.resolve(), a.scratch.resolve()
    if any((p / '.git').exists() for p in (w, *w.parents)):
        parser.error('scratch must be outside Git')
    w.mkdir(parents=True, exist_ok=True)
    positives = rejects = 0
    for case in cases():
        name, _, _, _, opcode, positions, bits, _ = case
        policies = [sum(x) for n in range(len(bits) + 1) for x in itertools.combinations(bits, n)]
        for selector in ('dag', 'gi'):
            opts = ['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []
            base = [b / 'llc', '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a', '-verify-machineinstrs', *opts]
            rmw = '.buffer.atomic.' in name or name.startswith('image.atomic.')
            for used in ((True, False) if rmw else (True,)):
                for policy in policies:
                    label = f'p{policy}'
                    src, obj = w / 'positive.ll', w / 'positive.o'
                    src.write_text(ir(case, policy, label, used))
                    run([*base, '-filetype=obj', src, '-o', obj])
                    dump = run([b / 'llvm-objdump', '-d', '--mcpu=gfx90a', obj])
                    (w / f'{name}-{selector}-{policy}-{used}.dump').write_text(dump)
                    lines = [l for l in dump.splitlines() if re.match(r'\s*' + opcode + r'\s', l)]
                    if opcode == 'image_get_lod' and not lines:
                        # The existing gfx90a disassembler does not decode this
                        # form. Check the emitted opcode and both object words.
                        raw = re.findall(r'//\s*[0-9A-Fa-f]+:\s*([0-9A-Fa-f]{8})', dump)
                        candidates = [i for i, word in enumerate(raw)
                                      if int(word, 16) & ~0x02002080 == 0xf1800300]
                        assert len(candidates) == 1, (name, policy, dump)
                        i = candidates[0]
                        word = int(raw[i], 16) | (int(raw[i + 1], 16) << 32)
                    else:
                        assert len(lines) == 1, (name, selector, policy, dump)
                        words = re.search(r'//\s*[0-9A-Fa-f]+:\s*([0-9A-Fa-f]{8}) ([0-9A-Fa-f]{8})', lines[0])
                        assert words, lines[0]
                        word = int(words[1], 16) | (int(words[2], 16) << 32)
                    actual = sum(mask for mask, bit in positions if word & (1 << bit))
                    expected = policy & 19
                    if rmw:
                        expected = (expected | 1) if used else (expected & ~1)
                    elif policy & 0x80000000 and '.store.' not in name:
                        expected |= 1
                    assert actual == expected, (name, selector, policy, hex(word), actual, expected)
                    positives += 1
            invalid = {-1, 4, 32, 64}
            invalid.update(bit for bit in (1, 2, 8, 16, 0x80000000) if bit not in bits)
            for policy in sorted(invalid):
                src, bc = w / 'invalid.ll', w / 'invalid.bc'
                src.write_text(ir(case, policy))
                run([b / 'llvm-as', src, '-o', bc])
                for inp in (src, bc):
                    res = subprocess.run([str(x) for x in [*base, inp, '-o', '/dev/null']],
                                         text=True, capture_output=True, timeout=120)
                    assert res.returncode and 'gfx90a cache policy has unsupported bits' in res.stderr, (name, selector, policy, res.stderr)
                    rejects += 1
        print(f'PASS {name} ({opcode}): all {len(policies)} admitted auxiliary values, both selectors')
    # AS9 has no implemented wrapper lowering on gfx90a. Reject the route
    # before AS9 pointer arithmetic reaches either instruction selector.
    repro = Path(__file__).resolve().parent.parent / 'test/CodeGen/AMDGPU/cache-policy-as9-lds-invalid.ll'
    original = repro.read_text()
    for policy in (0, 1, 2, 3, 8):
        src, bc = w / 'as9-invalid.ll', w / 'as9-invalid.bc'
        src.write_text(original.replace('i32 4, i32 0, i32 0)', f'i32 4, i32 0, i32 {policy})'))
        run([b / 'llvm-as', src, '-o', bc])
        for inp in (src, bc):
            for selector in ('dag', 'gi'):
                opts = ['-global-isel', '-global-isel-abort=1'] if selector == 'gi' else []
                res = subprocess.run([str(x) for x in [b / 'llc', '-mcpu=gfx90a', *opts, inp, '-o', '/dev/null']],
                                     text=True, capture_output=True, timeout=120)
                assert res.returncode and 'gfx90a load to LDS does not support address space 9' in res.stderr, res.stderr
                rejects += 1
    print('LIMIT: IMAGE_GET_LOD object words checked; gfx90a mnemonic decode unavailable.')
    print(f'PASS: {positives} object-word checks; {rejects} IR/bitcode rejects. No GPU execution.')


if __name__ == '__main__':
    main()
