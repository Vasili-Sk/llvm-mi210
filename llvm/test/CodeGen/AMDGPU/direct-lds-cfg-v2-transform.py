#!/usr/bin/env python3
"""Test atomic materialization, feature combinations, and uniform block bases."""
import json
import pathlib
import re
import subprocess
import sys
source, stem, opt, llc = sys.argv[1:]
base = pathlib.Path(source).read_text()
pat = re.compile(r'^(  %[^ ]+ = load <4 x i32>, ptr addrspace\(1\) )(%[^,]+)(, align 16[^\n]*)$', re.M)
index = 0


def widen(m):
    global index
    i = index
    index += 1
    stage, group = divmod(i, 6)
    operand = '%a.coerce' if group < 4 else '%b.coerce'
    group = group if group < 4 else group - 4
    p = f'%exp{i}'
    return '\n'.join([f'  {p}.stride = zext i32 %stage_stride_x4 to i64',
                      f'  {p}.stage = mul i64 {p}.stride, {stage}',
                      f'  {p}.tid = zext i32 %0 to i64',
                      f'  {p}.group = add i64 {p}.tid, {group*256}',
                      f'  {p}.off = add i64 {p}.stage, {p}.group',
                      f'  {p}.ptr = getelementptr [16 x i8], ptr addrspace(1) {operand}, i64 {p}.off',
                      m[1] + p + '.ptr' + m[3]])


base = pat.sub(widen, base)
assert index == 24
attr = '"amdgpu-waves-per-eu"="2,2"'
base = base.replace('"amdgpu-flat-work-group-size"="1,256"', '"amdgpu-flat-work-group-size"="1,256" ' + attr)
feature = '-amdgpu-direct-lds-cfg-v2-atomic'
override = '-amdgpu-direct-lds-cfg-v2-allow-unknown-cost'


def run(cmd):
    p = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, timeout=120)
    assert p.returncode == 0, (cmd, p.stderr)
    return p


def module(s):
    return '\n'.join(line[2:] for line in s.split('\n...')[0].splitlines()[1:]) + '\n'


def selection(stderr):
    lines = [s for s in stderr.splitlines() if s.startswith('AMDGPU-DIRECT-LDS-CFG-V2-TRANSFORM ')]
    assert len(lines) == 1, stderr
    return json.loads(lines[0].split(' ', 1)[1])


def check(name, text, accepted=True, cpu='gfx90a', publication_reason=None):
    inp = pathlib.Path(stem + '.' + name + '.ll')
    inp.write_text(text)
    for pm in ('0', '1'):
        for isel in ('dag', 'gisel'):
            common = [llc, '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a',
                      '-enable-new-pm=' + pm, '-O2', '-verify-machineinstrs', inp]
            if isel == 'gisel':
                common += ['-global-isel=1', '-global-isel-abort=1']
            objects = []
            for flags in ([], [feature], [override], [feature, override]):
                tag = str(len(objects))
                obj = pathlib.Path(stem + '.' + name + '.' + pm + '.' + isel + '.' + tag + '.o')
                result = run(common + flags + ['-filetype=obj', '-o', obj])
                objects.append(obj.read_bytes())
                if flags == [feature, override]:
                    result_plan = selection(result.stderr)
                    assert result_plan['experimental_selected'] == result_plan['ir_changed'] == accepted, (name, result_plan)
                    assert not result_plan['automatic_eligible']
                    if publication_reason:
                        proof = json.loads(next(line.split(' ', 1)[1] for line in result.stderr.splitlines()
                            if line.startswith('AMDGPU-DIRECT-LDS-CFG-V2-PUBLICATION ')))
                        assert proof['matcher_matched'] and proof['reason'] == publication_reason, (name, proof)
            assert objects[0] == objects[1] == objects[2], name + ': ordinary policy changed code'
            assert (objects[0] != objects[3]) == accepted, name + ': transaction object decision'
        # Compare complete pre-argument-lowering modules, including declarations.
        snapshots = []
        for enabled in (False, True):
            mir = pathlib.Path(stem + '.' + name + '.' + pm + '.' + str(enabled) + '.mir')
            run([llc, '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a', '-O2', '-enable-new-pm=' + pm,
                 *([feature, override] if enabled else []), '-stop-before=amdgpu-lower-kernel-arguments', inp, '-o', mir])
            snapshots.append(module(mir.read_text()))
        if accepted:
            after = snapshots[1]
            assert len(re.findall(r'call void @llvm.amdgcn.global.load.lds.base\(', after)) == 24
            assert not re.search(r'load <4 x i32>, ptr addrspace\(1\)', after)
            assert not re.search(r'extractelement <4 x i32>', after)
            assert not re.search(r'store i32 .*ptr addrspace\(3\)', after)
            assert len(re.findall(r'load i32, ptr addrspace\(3\)', after)) == 96
            assert after.count('fence syncscope("workgroup")') == 16
            assert after.count('call void @llvm.amdgcn.s.barrier()') == 8
        else:
            assert snapshots[0] == snapshots[1], name + ': rejected module changed'
        # The standalone pass reports changes and invalidates SE/UI/AA. Running
        # verifier and fresh analyses after it must remain valid in both cases.
        canonical = pathlib.Path(stem + '.' + name + '.' + pm + '.entry.ll')
        canonical.write_text(snapshots[0])
        result = run([opt, '-mcpu=gfx90a', feature, override,
                      '-passes=amdgpu-cfg-v2-publication,verify,require<scalar-evolution>,require<aa>',
                      '-verify-each', '-S', canonical, '-o', '-'])
        assert selection(result.stderr)['ir_changed'] == accepted
        if not accepted:
            expected = run([opt, '-mcpu=gfx90a', '-passes=verify', '-S', canonical, '-o', '-']).stdout
            assert result.stdout == expected
    print('PASS', name, 'applied' if accepted else 'unchanged rejection', flush=True)


check('ordinary-wide', base)
for i in (0, 12, 23):
    load = next(m[0] for m in re.finditer(r'^  %[^ ]+ = load <4 x i32>[^\n]+', base, re.M) if f'%exp{i}.ptr,' in m[0])
    value = load.split(' =')[0].strip()
    extra = base.replace('i32 noundef %stage_stride_x4)', 'ptr addrspace(1) noalias writeonly %extra, i32 noundef %stage_stride_x4)')
    extra = extra.replace(load, load + f'\n  store <4 x i32> {value}, ptr addrspace(1) %extra, align 16')
    check('atomic-failure-' + str(i), extra, False)
check('missing-readonly', base.replace('readonly ', ''), False)
check('missing-resource', base.replace(attr, ''), False)
check('clamped-resource', base.replace(attr, '"amdgpu-waves-per-eu"="3,3"'), False)
check('missing-release', base.replace('  fence syncscope("workgroup") release\n', '', 1), False)
alias_write = base.replace('readonly ', '')
load = next(re.finditer(r'^  %[^ ]+ = load <4 x i32>[^\n]+', alias_write, re.M))[0]
alias_write = alias_write.replace(load, load + '\n  store i32 123, ptr addrspace(1) %a.coerce, align 4')
check('source-motion-write', alias_write, False)
# The final publication window is outside every old load-to-insertion interval.
# Its observer/order effects must still reject before any module mutation.
stage3_load = next(m[0] for m in re.finditer(r'^  %[^ ]+ = load <4 x i32>[^\n]+', base, re.M)
                   if '%exp18.ptr,' in m[0]).split(' =')[0].strip()
stage3_extract = re.search(r'^  (%[-\w.]+) = extractelement <4 x i32> ' +
                          re.escape(stage3_load) + r', i64 0$', base, re.M)[1]
last_store = re.search(r'^  store i32 ' + re.escape(stage3_extract) +
                       r', ptr addrspace\(3\) [^\n]+', base, re.M)[0]
observer = base.replace(last_store, last_store + '\n  call void @publication_observer()', 1)
observer += '\ndeclare void @publication_observer() convergent\n'
check('last-publication-observer', observer, False,
      publication_reason='publication-window-call-or-order-effect')
ordering = base.replace(last_store, last_store + '\n  fence syncscope("workgroup") release', 1)
check('last-publication-extra-order', ordering, False,
      publication_reason='publication-window-call-or-order-effect')
check('wrong-target', base.replace('"target-cpu"="gfx90a"', '"target-cpu"="gfx942"'), False, 'gfx942')
# A proved common uniform block term can be different for A and B. It must
# cancel exactly within the same original argument, never across A/B roots.
block = base.replace('entry:\n', '''entry:
  %bid = call i32 @llvm.amdgcn.workgroup.id.x()
  %bid64 = zext i32 %bid to i64
  %stride64 = zext i32 %stage_stride_x4 to i64
  %block = mul i64 %bid64, %stride64
  %ablock = mul i64 %block, 4
  %bblock = mul i64 %block, 8
  %aroot = getelementptr [16 x i8], ptr addrspace(1) %a.coerce, i64 %ablock
  %broot = getelementptr [16 x i8], ptr addrspace(1) %b.coerce, i64 %bblock
''', 1)
block = block.replace('ptr addrspace(1) %a.coerce, i64 %exp', 'ptr addrspace(1) %aroot, i64 %exp')
block = block.replace('ptr addrspace(1) %b.coerce, i64 %exp', 'ptr addrspace(1) %broot, i64 %exp')
block += '\ndeclare i32 @llvm.amdgcn.workgroup.id.x()\n'
check('common-distinct-block-bases', block)
badblock = block.replace('%exp12.stage = mul i64 %exp12.stride, 2',
                         '%exp12.raw = mul i64 %exp12.stride, 2\n  %exp12.stage = add i64 %exp12.raw, %bid64')
check('inconsistent-block-base', badblock, False)
nonlinear = base
for i in range(24):
    nonlinear = nonlinear.replace(f'%exp{i}.stage = mul i64 %exp{i}.stride, {i//6}',
        f'%exp{i}.square = mul i64 %exp{i}.stride, %exp{i}.stride\n  %exp{i}.stage = mul i64 %exp{i}.square, {i//6}')
check('nonlinear-stride', nonlinear, False)
wrapping = base
for i in range(24):
    wrapping = wrapping.replace(f'%exp{i}.stride = zext i32 %stage_stride_x4 to i64',
        f'%exp{i}.narrow = mul i32 %stage_stride_x4, {i//6}\n  %exp{i}.stride = zext i32 %exp{i}.narrow to i64')
    wrapping = wrapping.replace(f'%exp{i}.stage = mul i64 %exp{i}.stride, {i//6}',
                                f'%exp{i}.stage = add i64 %exp{i}.stride, 0')
check('wrapping-stage-stride', wrapping, False)
check('negative-coefficient', base.replace('%exp18.stride, 3', '%exp18.stride, -1'), False)
check('wrong-coefficient', base.replace('%exp12.stride, 2', '%exp12.stride, 3'), False)
divergent = base.replace('  %exp0.stride', '  %dc = icmp eq i32 %0, 0\n  %dbase = select i1 %dc, ptr addrspace(1) %a.coerce, ptr addrspace(1) %b.coerce\n  %exp0.stride', 1)
divergent = divergent.replace('ptr addrspace(1) %a.coerce, i64 %exp0.off', 'ptr addrspace(1) %dbase, i64 %exp0.off')
check('divergent-base-no-cancellation', divergent, False)
# A wave32 target remains a classic fallback, never an override of safety.
check('wave32', base.replace('"target-cpu"="gfx90a"', '"target-cpu"="gfx1100" "target-features"="+wavefrontsize32"'), False, 'gfx1100')

# Supported optimization levels use the same all-24 transaction. Unsupported
# source shapes still pass through the negative checks above without mutation.
p = pathlib.Path(stem + '.ordinary-wide.ll')
for level in ('1', '3'):
    for pm in ('0', '1'):
        result = run([llc, '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a', '-O' + level,
                      '-enable-new-pm=' + pm, feature, override, '-verify-machineinstrs', p, '-o', '-'])
        assert selection(result.stderr)['ir_changed']
        assert len(re.findall(r'global_load_dwordx4 .*\blds\b', result.stdout)) == 24
print('PASS O1/O3 supported normal pipelines', flush=True)
