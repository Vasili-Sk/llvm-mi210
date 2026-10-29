#!/usr/bin/env python3
"""Exercise the all-region publication decision in both normal pipelines."""
import json
import pathlib
import re
import subprocess
import sys

source, stem, opt, llc = sys.argv[1:]
base = pathlib.Path(source).read_text()
pattern = re.compile(r'^(  %[^ ]+ = load <4 x i32>, ptr addrspace\(1\) )(%[^,]+)(, align 16[^\n]*)$', re.M)
assert len(pattern.findall(base)) == 24
index = 0


def widen(m):
    global index
    i = index
    index += 1
    stage, group = divmod(i, 6)
    operand = '%a.coerce' if group < 4 else '%b.coerce'
    group %= 4
    if i % 6 >= 4:
        group = i % 6 - 4
    p = f'%pub{i}'
    return '\n'.join([
        f'  {p}.stride = zext i32 %stage_stride_x4 to i64',
        f'  {p}.stage = mul i64 {p}.stride, {stage}',
        f'  {p}.tid = zext i32 %0 to i64',
        f'  {p}.group = add i64 {p}.tid, {group * 256}',
        f'  {p}.off = add i64 {p}.stage, {p}.group',
        f'  {p}.ptr = getelementptr [16 x i8], ptr addrspace(1) {operand}, i64 {p}.off',
        m[1] + p + '.ptr' + m[3]])


base = pattern.sub(widen, base)


def run(cmd):
    result = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, timeout=120)
    assert result.returncode == 0, (cmd, result.stderr)
    return result


def report(stderr):
    lines = [line for line in stderr.splitlines()
             if line.startswith('AMDGPU-DIRECT-LDS-CFG-V2-PUBLICATION ')]
    assert len(lines) == 1, stderr
    return json.loads(lines[0].split(' ', 1)[1])


def module(mir):
    return '\n'.join(line[2:] for line in mir.split('\n...')[0].splitlines()[1:]) + '\n'


def check_plan(p, shift):
    assert p['planned_count'] == 24 and p['matcher_matched']
    assert p['original_queue_depth'] == 2 and p['new_live_tiles'] == 1
    assert p['proof_stage'] == 'before-kernel-argument-lowering'
    assert p['vmem_completion'] == 'required-before-publish-release'
    assert not p['prefetch_overlap_preserved']
    assert len(p['stages']) == 4 and len(p['producers']) == 24
    for s, events in enumerate(p['stages']):
        assert events['stage'] == s
        insert = events['insert_before']
        assert insert == events['old_stores'][0] == events['new_lds_lifetime'][0]
        assert events['old_loads'][1] < insert
        assert events['old_stores'][1] < events['publish_events'][0]
        assert events['publish_events'][2] < events['reads'][0]
        assert events['reads'][1] < events['release_events'][0]
        assert events['new_lds_lifetime'][1] == events['release_events'][2]
        assert events['vmem_complete_before'] == events['publish_events'][0]
        assert events['old_queue_interval'] == [events['old_loads'][0], events['old_stores'][1]]
        if s:
            assert p['stages'][s-1]['new_lds_lifetime'][1] < insert
    for i, producer in enumerate(p['producers']):
        group = i % 6
        group_base = shift + 4096 * group
        assert producer['index'] == i and producer['stage'] == i // 6
        assert producer['group_base'] == group_base
        assert producer['wave_bases'] == [group_base + 1024*w for w in range(4)]
        assert producer['address_proved'] and producer['motion_proved'] and producer['lifetime_proved']
        events = p['stages'][i // 6]
        assert len(producer['payload_links']) == 4
        for extract, store, read in producer['payload_links']:
            assert producer['old_load'] < extract < store
            assert events['old_stores'][0] <= store <= events['old_stores'][1]
            assert events['reads'][0] <= read <= events['reads'][1]


def check(name, text, reason='', failed=None, matched=True, shift=0):
    path = pathlib.Path(stem + '.' + name + '.ll')
    path.write_text(text)
    # Both snapshots include all IR and module metadata. Experimental planning
    # must not affect the module before the unchanged ABI lowering starts.
    snapshots = []
    plans = []
    for pm in ('0', '1'):
        common = [llc, '-enable-new-pm=' + pm, '-mtriple=amdgpu9.0a-amd-amdhsa',
                  '-mcpu=gfx90a', '-O2', path]
        off = pathlib.Path(stem + '.' + name + '.' + pm + '.off.o')
        on = pathlib.Path(stem + '.' + name + '.' + pm + '.on.o')
        run(common + ['-filetype=obj', '-o', off])
        result = run(common + ['-filetype=obj', '-amdgpu-direct-lds-cfg-v2-atomic', '-o', on])
        assert off.read_bytes() == on.read_bytes(), name + ': changed object'
        p = report(result.stderr)
        assert p['status'] == ('rejected' if reason else 'legal'), (name, p)
        assert p['reason'] == reason and p['failed_producer'] == failed, (name, p)
        assert p['matcher_matched'] == matched, (name, p)
        assert bool(p['matcher_reasons']) == (not matched), (name, p)
        assert not p['transform_ready'] and not p['ir_changed']
        assert p['resource_acceptance'] == p['cost_acceptance'] == 'pending'
        if reason:
            assert p['planned_count'] == 0 and p['stages'] == [] and p['producers'] == []
        else:
            check_plan(p, shift)
        plans.append(p)
        for enabled in (False, True):
            mir = pathlib.Path(stem + '.' + name + '.' + pm + '.' + str(enabled) + '.mir')
            flags = ['-amdgpu-direct-lds-cfg-v2-atomic'] if enabled else []
            run(common + flags + ['-stop-before=amdgpu-lower-kernel-arguments', '-o', mir])
            snapshots.append(module(mir.read_text()))
    assert plans[0] == plans[1], name + ': different pass-manager plans'
    assert len(set(snapshots)) == 1, name + ': module changed'
    # Repeated standalone analysis must preserve the exact normalized module.
    entry = pathlib.Path(stem + '.' + name + '.entry.ll')
    entry.write_text(snapshots[0])
    before = run([opt, '-mcpu=gfx90a', '-S', '-passes=verify', entry, '-o', '-']).stdout
    result = run([opt, '-mcpu=gfx90a', '-S', '-passes=amdgpu-cfg-v2-publication,amdgpu-cfg-v2-publication',
                  '-amdgpu-direct-lds-cfg-v2-atomic', '-verify-each', entry, '-o', '-'])
    assert result.stdout == before, name + ': standalone module changed'
    assert result.stderr.count('AMDGPU-DIRECT-LDS-CFG-V2-PUBLICATION ') == 2
    print('PASS', name, 'planner' if matched else 'early matcher', flush=True)


check('ordinary-wide', base)
# The original common-shift input has the same queue but old mixed-i32 source
# offsets. Transfer only its common LDS displacement to this wide fixture.
shifted = base.replace('[6144 x i32] undef', '[6145 x i32] undef')
shifted = shifted.replace('  %invariant.gep = getelementptr',
                          '  %pub.shift = add i32 %and.i, 1\n  %invariant.gep = getelementptr', 1)
# Both producer and consumer addresses use the same low-lane coordinate.
shifted = shifted.replace('i32 %and.i', 'i32 %pub.shift')
shifted = shifted.replace('%pub.shift = add i32 %pub.shift', '%pub.shift = add i32 %and.i')
check('common-shift', shifted, shift=4)
for i in (0, 12, 23):
    marker = next(m[0] for m in re.finditer(r'^  %[^ ]+ = load <4 x i32>[^\n]+', base, re.M)
                  if f'%pub{i}.ptr,' in m[0])
    value = marker.split(' =')[0].strip()
    extra = base.replace('i32 noundef %stage_stride_x4)',
                         'ptr addrspace(1) noalias writeonly %extra, i32 noundef %stage_stride_x4)')
    extra = extra.replace(marker, marker + f'\n  store <4 x i32> {value}, ptr addrspace(1) %extra, align 16')
    check('payload-use-' + str(i), extra, 'extra-producer-payload-use', i)
scalar = base.replace('i32 noundef %stage_stride_x4)',
                      'ptr addrspace(1) noalias writeonly %extra, i32 noundef %stage_stride_x4)')
extract = re.search(r'^  %vecext = extractelement[^\n]+', scalar, re.M)[0]
scalar = scalar.replace(extract, extract + '\n  store i32 %vecext, ptr addrspace(1) %extra, align 4')
check('scalar-payload-use', scalar, 'extra-producer-payload-use', 0)
check('missing-readonly', base.replace('readonly ', ''),
      'unavailable-readonly-noalias-provenance', 0)
check('missing-noalias', base.replace('noalias ', ''),
      'unavailable-readonly-noalias-provenance', 0)
write = base.replace('readonly ', '')
marker = next(m[0] for m in re.finditer(r'^  %[^ ]+ = load <4 x i32>[^\n]+', write, re.M))
write = write.replace(marker, marker + '\n  store i32 123, ptr addrspace(1) %a.coerce, align 4')
check('aliasing-write', write, 'possibly-aliasing-source-write', 0)
unknown = base.replace('entry:\n', 'entry:\n  %unknown.cond = icmp eq i32 %stage_stride_x4, 0\n  %unknown.base = select i1 %unknown.cond, ptr addrspace(1) %a.coerce, ptr addrspace(1) %b.coerce\n', 1)
unknown = re.sub(r'(getelementptr \[16 x i8\], ptr addrspace\(1\) )%a.coerce', r'\1%unknown.base', unknown)
check('unknown-source-alias', unknown, 'unavailable-readonly-noalias-provenance', 0)
check('stronger-fence', base.replace('syncscope("workgroup") release',
                                   'syncscope("workgroup") acq_rel', 1),
      'unsupported-publication-fence-order')
check('missing-release', base.replace('  fence syncscope("workgroup") release\n', '', 1),
      'matcher-rejected', matched=False)
check('reordered-fence', base.replace('  fence syncscope("workgroup") release\n  tail call void @llvm.amdgcn.s.barrier()',
                                    '  tail call void @llvm.amdgcn.s.barrier()\n  fence syncscope("workgroup") release', 1),
      'matcher-rejected', matched=False)
check('missing-barrier', base.replace('  tail call void @llvm.amdgcn.s.barrier()\n', '', 1),
      'matcher-rejected', matched=False)
# Move the complete first consumer block after its release. Move its uses
# with it, so this remains valid SSA but lacks a release after the live reads.
read = re.search(r'^  %[^ ]+ = load i32, ptr addrspace\(3\) [^\n]+', base, re.M)[0]
a = base.index(read)
b = base.index('  fence syncscope("workgroup") release\n', a)
consumer_block = base[a:b]
late = base[:a] + base[b:]
barrier = '  tail call void @llvm.amdgcn.s.barrier()\n  fence syncscope("workgroup") acquire\n'
release_end = late.index(barrier, a) + len(barrier)
late = late[:release_end] + consumer_block + late[release_end:]
check('late-reader', late, 'matcher-rejected', matched=False)
# Write the next stage before all waves have released the previous readers.
overwrite = re.search(r'  %vecext197 = extractelement[^\n]+\n  store i32 %vecext197,[^\n]+\n', base)[0]
early = base.replace(overwrite, '')
first = early.index('  fence syncscope("workgroup") release\n')
second = early.index('  fence syncscope("workgroup") release\n', first + 1)
early = early[:second] + overwrite + early[second:]
check('early-overwrite', early, 'matcher-rejected', matched=False)
# Existing tests cover the unsafe physical three-live-stage source schedule.
three = pathlib.Path(source).with_name('direct-lds-cfg-v2-three-live.ll').read_text()
check('unsupported-live-stage', three, 'matcher-rejected', matched=False)
# The normal lowering keeps running. At its output there is no original source
# Argument provenance for a new invocation of this planner to rely on.
path = pathlib.Path(stem + '.ordinary-wide.ll')
mir = pathlib.Path(stem + '.lowered.mir')
run([llc, '-mcpu=gfx90a', '-O2', '-stop-before=amdgpu-auto-direct-lds', path, '-o', mir])
entry = pathlib.Path(stem + '.lowered.ll')
entry.write_text(module(mir.read_text()))
result = run([opt, '-mcpu=gfx90a', '-passes=amdgpu-cfg-v2-publication',
              '-amdgpu-direct-lds-cfg-v2-atomic', '-disable-output', entry])
p = report(result.stderr)
assert p['status'] == 'rejected' and p['planned_count'] == 0, p
assert p['reason'] in ('unavailable-readonly-noalias-provenance', 'unproved-fence-source-invariance'), p
check('already-lowered', entry.read_text(), 'unavailable-readonly-noalias-provenance', 0)
