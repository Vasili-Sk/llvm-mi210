#!/usr/bin/env python3
"""Check the complete queue's address decision without a hidden stride bound."""
import json
import pathlib
import re
import subprocess
import sys

source, stem, opt, llc = sys.argv[1:]
base = pathlib.Path(source).read_text()
pattern = re.compile(r'^(  %[^ ]+ = load <4 x i32>, ptr addrspace\(1\) )(%[^,]+)(, align 16[^\n]*)$', re.M)
assert len(pattern.findall(base)) == 24


def fixture(form='combined', special=None):
    index = 0

    def address(m):
        nonlocal index
        i = index
        index += 1
        stage, group = divmod(i, 6)
        operand = '%a.coerce' if group < 4 else '%b.coerce'
        group = group if group < 4 else group - 4
        prefix = f'%proof{i}'
        # Widen before adding. Do not attach any wrap flags or bounds to stride.
        lines = [f'  {prefix}.stride = zext i32 %stage_stride_x4 to i64',
                 f'  {prefix}.stage = mul i64 {prefix}.stride, {stage}',
                 f'  {prefix}.tid = zext i32 %0 to i64',
                 f'  {prefix}.lane = add i64 {prefix}.tid, 0']
        constant = group * 4096
        if special and i == special[0]:
            constant += special[1]
        lines += [f'  {prefix}.res = add i64 {prefix}.lane, {constant // 16}']
        if form == 'preserved':
            lines += [f'  {prefix}.base = getelementptr [16 x i8], ptr addrspace(1) {operand}, i64 {prefix}.stage',
                      f'  {prefix}.ptr = getelementptr [16 x i8], ptr addrspace(1) {prefix}.base, i64 {prefix}.res']
        else:
            lines += [f'  {prefix}.wide = add i64 {prefix}.stage, 0',
                      f'  {prefix}.off = add i64 {prefix}.wide, {prefix}.res',
                      f'  {prefix}.ptr = getelementptr [16 x i8], ptr addrspace(1) {operand}, i64 {prefix}.off']
        return '\n'.join(lines) + '\n' + m[1] + prefix + '.ptr' + m[3]

    return pattern.sub(address, base)


def run(cmd, good=True):
    p = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, timeout=120)
    assert (p.returncode == 0) == good, (cmd, p.stderr)
    return p


def record(stderr, tag):
    return json.loads(next(line.split(' ', 1)[1] for line in stderr.splitlines()
                           if line.startswith(tag + ' ')))


def check(name, text, valid, reason=None, boundary=False):
    path = pathlib.Path(stem + '.' + name + '.ll')
    path.write_text(text)
    normalized = run([opt, '-mtriple=amdgpu9.0a-amd-amdhsa', '-mcpu=gfx90a',
                      '-S', '-passes=verify', path, '-o', '-']).stdout
    result = run([opt, '-mtriple=amdgpu9.0a-amd-amdhsa', '-mcpu=gfx90a',
                  '-passes=amdgpu-auto-direct-lds', '-amdgpu-direct-lds-cfg-v2-atomic',
                  '-verify-each', '-S', path, '-o', '-'])
    assert normalized == result.stdout, name + ': IR changed'
    # Recheck identity at the exact codegen entry point. Its IR has lowered
    # kernel arguments and the consumer canonicalization used by this matcher.
    pre = pathlib.Path(stem + '.' + name + '.pre.mir')
    run([llc, '-mtriple=amdgpu9.0a-amd-amdhsa', '-mcpu=gfx90a', '-O2',
         '-stop-before=amdgpu-auto-direct-lds', path, '-o', pre])
    module = pre.read_text().split('\n...')[0].splitlines()[1:]
    entry = pathlib.Path(stem + '.' + name + '.entry.ll')
    entry.write_text('\n'.join(line[2:] for line in module) + '\n')
    baseline = run([opt, '-mcpu=gfx90a', '-S', '-passes=verify', entry, '-o', '-']).stdout
    unchanged = run([opt, '-mcpu=gfx90a', '-passes=amdgpu-auto-direct-lds',
                     '-amdgpu-direct-lds-cfg-v2-atomic',
                     '-amdgpu-direct-lds-cfg-v2-diagnostic', '-verify-each',
                     '-S', entry, '-o', '-'])
    assert baseline == unchanged.stdout, name + ': entry IR changed'
    if valid:
        assert record(unchanged.stderr, 'AMDGPU-DIRECT-LDS-CFG-V2-ADDRESS')['proven_count'] == 24
    elif reason and 'AMDGPU-DIRECT-LDS-CFG-V2-ATOMIC ' in unchanged.stderr:
        assert record(unchanged.stderr, 'AMDGPU-DIRECT-LDS-CFG-V2-ATOMIC')['reason'] == reason
    reports = []
    for pm in ('0', '1'):
        common = [llc, '-mtriple=amdgpu9.0a-amd-amdhsa', '-mcpu=gfx90a', '-O2',
                  '-enable-new-pm=' + pm, '-filetype=obj', path]
        off = pathlib.Path(stem + '.' + name + '.' + pm + '.off.o')
        on = pathlib.Path(stem + '.' + name + '.' + pm + '.on.o')
        run(common + ['-o', off])
        result = run(common + ['-amdgpu-direct-lds-cfg-v2-atomic', '-amdgpu-direct-lds-cfg-v2-diagnostic', '-o', on])
        assert off.read_bytes() == on.read_bytes(), name + ': object changed'
        reports.append(result.stderr)
        if reason and 'AMDGPU-DIRECT-LDS-CFG-V2-ATOMIC ' not in result.stderr:
            assert reason in result.stderr, (name, result.stderr)
            continue
        atomic = record(result.stderr, 'AMDGPU-DIRECT-LDS-CFG-V2-ATOMIC')
        proof = record(result.stderr, 'AMDGPU-DIRECT-LDS-CFG-V2-ADDRESS')
        assert atomic['offset_proof'] == valid, (name, result.stderr)
        assert not atomic['ir_changed'] and not proof['ir_changed']
        if reason:
            assert atomic['reason'] == reason, (name, result.stderr)
        if valid:
            assert proof['producer_count'] == proof['proven_count'] == 24
            for i, p in enumerate(proof['producers']):
                group = i % 6 if i % 6 < 4 else i % 6 - 4
                low = group * 4096
                if boundary and i == 0:
                    low += 4294963200
                assert p == dict(index=i, proved=True, residual_min=low,
                                 residual_max=low + 4080, complete_max=low + 4095), (name, p)
    assert reports[0] == reports[1], name + ': pass-manager reports differ'
    print('PASS', name, flush=True)


check('combined', fixture(), True)
check('preserved', fixture('preserved'), True)
# The unrestricted stride already permits bases above UINT32_MAX. This case
# also makes the large displacement explicit in compiler-visible argument IR.
check('large-uniform', fixture().replace('i32 noundef %stage_stride_x4)',
    'i32 noundef range(i32 268435456, 0) %stage_stride_x4)'), True)
check('last-complete-byte', fixture(special=(0, 4294963200)), True, boundary=True)
for index in (0, 12, 23):
    check('overflow-' + str(index), fixture(special=(index, 4294963216)), False,
          'unproved-i32-global-offset-range')
check('negative', fixture(special=(0, -16)), False, 'unproved-i32-global-offset-range')
check('wrap64', fixture(special=(0, -4096)), False, 'unproved-i32-global-offset-range')
check('mixed-i32-wrap', base, False, 'unproved-i32-global-offset-range')
# The divergent pointer is not a usable scalar base. No name check is allowed.
divergent = fixture()
divergent = divergent.replace('  %proof0.stride', '  %choose = icmp eq i32 %0, 0\n  %divbase = select i1 %choose, ptr addrspace(1) %a.coerce, ptr addrspace(1) %b.coerce\n  %proof0.stride', 1)
divergent = divergent.replace('ptr addrspace(1) %a.coerce, i64 %proof0.off', 'ptr addrspace(1) %divbase, i64 %proof0.off', 1)
check('divergent-base', divergent, False, 'divergent-base')
check('unsupported-as', fixture().replace('addrspace(1)', 'addrspace(4)'), False, 'producer-count')
check('alignment', fixture().replace('align 16, !tbaa', 'align 4, !tbaa', 1), False,
      'unproved-global-address-alignment')
check('renamed', fixture().replace('cfg_v2_queue_extract', 'ordinary_queue'), True)
# A non-dominating definition is invalid SSA. Require the verifier to reject it
# before the address pass. Do not use disable-verify to manufacture valid input.
bad = fixture().replace('  %proof0.stride = zext i32 %stage_stride_x4 to i64\n', '')
bad = bad.replace('  %proof1.stride', '  %proof0.stride = zext i32 %stage_stride_x4 to i64\n  %proof1.stride', 1)
p = pathlib.Path(stem + '.missing-dominance.ll')
p.write_text(bad)
assert 'does not dominate' in run([opt, '-passes=verify', '-disable-output', p], good=False).stderr
print('PASS missing-dominance (invalid SSA rejected)', flush=True)
