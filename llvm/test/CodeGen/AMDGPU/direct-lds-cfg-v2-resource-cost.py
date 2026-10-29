#!/usr/bin/env python3
"""Check requested resource admission and unknown-cost automatic rejection."""
import json
import pathlib
import re
import subprocess
import sys

source, stem, opt, llc = sys.argv[1:]
base = pathlib.Path(source).read_text()
pattern = re.compile(r'^(  %[^ ]+ = load <4 x i32>, ptr addrspace\(1\) )(%[^,]+)(, align 16[^\n]*)$', re.M)
index = 0


def widen(m):
    global index
    i = index
    index += 1
    stage, group = divmod(i, 6)
    operand = '%a.coerce' if group < 4 else '%b.coerce'
    group = group if group < 4 else group - 4
    p = f'%cost{i}'
    return '\n'.join([
        f'  {p}.stride = zext i32 %stage_stride_x4 to i64',
        f'  {p}.stage = mul i64 {p}.stride, {stage}',
        f'  {p}.tid = zext i32 %0 to i64',
        f'  {p}.group = add i64 {p}.tid, {group * 256}',
        f'  {p}.off = add i64 {p}.stage, {p}.group',
        f'  {p}.ptr = getelementptr [16 x i8], ptr addrspace(1) {operand}, i64 {p}.off',
        m[1] + p + '.ptr' + m[3]])


base = pattern.sub(widen, base)
assert index == 24
marker = '"amdgpu-flat-work-group-size"="1,256"'
base = base.replace(marker, marker + ' "amdgpu-waves-per-eu"="2,2"')


def run(cmd, allow_failure=False):
    p = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, timeout=120)
    assert allow_failure or p.returncode == 0, (cmd, p.stderr)
    return p


def report(stderr):
    lines = [line for line in stderr.splitlines()
             if line.startswith('AMDGPU-DIRECT-LDS-CFG-V2-RESOURCE-COST ')]
    assert len(lines) == 1, stderr
    return json.loads(lines[0].split(' ', 1)[1])


def module(mir):
    return '\n'.join(line[2:] for line in mir.split('\n...')[0].splitlines()[1:]) + '\n'


def check(name, text, resource='enforced-requested-allocation-target', legal=True,
          codegen_invalid=False, cpu='gfx90a'):
    path = pathlib.Path(stem + '.' + name + '.ll')
    path.write_text(text)
    plans = []
    for pm in ('0', '1'):
        common = [llc, '-enable-new-pm=' + pm, '-mtriple=' +
                  ('amdgcn-amd-amdhsa' if cpu != 'gfx90a' else 'amdgpu9.0a-amd-amdhsa'),
                  '-mcpu=gfx90a', '-O2', path]
        off = pathlib.Path(stem + '.' + name + '.' + pm + '.off.o')
        on = pathlib.Path(stem + '.' + name + '.' + pm + '.on.o')
        a = run(common + ['-filetype=obj', '-o', off], codegen_invalid)
        b = run(common + ['-amdgpu-direct-lds-cfg-v2-atomic', '-filetype=obj', '-o', on], codegen_invalid)
        assert a.returncode == b.returncode, (name, a.stderr, b.stderr)
        if codegen_invalid:
            assert a.returncode != 0, name + ': invalid normal codegen unexpectedly succeeded'
        if a.returncode == 0:
            assert off.read_bytes() == on.read_bytes(), name + ': changed object'
        else:
            assert codegen_invalid, name
        p = report(b.stderr)
        assert p['publication_legal'] == legal and p['resource_reason'] == resource, (name, p)
        accepted = resource == 'enforced-requested-allocation-target'
        assert p['resource_status'] == ('accepted' if accepted else 'rejected'), (name, p)
        assert p['cost_status'] == ('unknown' if legal else 'unavailable'), (name, p)
        assert not p['automatic_eligible'] and not p['transform_ready'] and not p['ir_changed']
        assert p['subtarget_cpu'] == cpu
        assert p['final_allocation'] == p['spill_freedom'] == p['actual_residency'] == 'unproved'
        if legal:
            bounds = p['instruction_bounds']
            assert bounds['removed-global-loads'] == bounds['removed-ds-writes'] == 24
            assert bounds['added-direct-loads'] == bounds['added-m0'] == 24
            assert p['payload_peak_ir_dwords'] == 48 and not p['payload_peak_is_ra_saving']
            assert p['cost_reason'] == 'unknown-fact'
            assert p['missing_cost_facts'] == [
                'added-scalar-base-address', 'added-residual-address', 'added-lds-base-address',
                'added-waits', 'added-hazard-repairs', 'added-other', 'one-time-setup']
        if accepted:
            facts = p['resource_facts']
            assert facts['architectural_max_waves'] == 8
            assert facts['requested_waves'] == facts['effective_waves'] == 2
            assert facts['nonregister_max_waves'] == facts['register_budget_max_waves'] == 2
            assert facts['static_lds_bytes'] == 24576 and facts['waves_per_max_workgroup'] == 4
            assert facts['sgpr_budget'] > 0 and facts['unified_vector_budget'] > 0
            assert facts['conditional_vgpr_partition'] + facts['conditional_agpr_partition'] <= facts['unified_vector_budget']
        plans.append(p)
        snapshots = []
        for enabled in (False, True):
            mir = pathlib.Path(stem + '.' + name + '.' + pm + '.' + str(enabled) + '.mir')
            flags = ['-amdgpu-direct-lds-cfg-v2-atomic'] if enabled else []
            captured = run(common + flags + ['-stop-before=amdgpu-lower-kernel-arguments', '-o', mir], codegen_invalid)
            snapshots.append(module(mir.read_text()) if captured.returncode == 0 else None)
        assert snapshots[0] == snapshots[1], name + ': changed module'
        if snapshots[0] is None:
            # Invalid contracts can stop normal LLVM codegen before a snapshot
            # is written. Check rejection there, then check standalone module
            # identity on the same canonical region with that invalid contract.
            canonical = module(pathlib.Path(stem + '.whole-plan-unknown-cost.' + pm + '.False.mir').read_text())
            if name == 'malformed':
                canonical = canonical.replace('"amdgpu-waves-per-eu"="2,2"', '"amdgpu-waves-per-eu"="bad"')
            elif name == 'excessive-lds':
                canonical = canonical.replace('[6144 x i32]', '[32768 x i32]')
            else:
                raise AssertionError(name + ': no canonical invalid-input fixture')
            snapshots = [canonical]
        # Standalone registration must use the real function subtarget, too.
        entry = pathlib.Path(stem + '.' + name + '.' + pm + '.entry.ll')
        entry.write_text(snapshots[0])
        a = run([opt, '-mcpu=gfx90a', '-S', '-passes=verify', entry, '-o', '-'])
        b = run([opt, '-mcpu=gfx90a', '-S', '-passes=amdgpu-cfg-v2-publication',
                 '-amdgpu-direct-lds-cfg-v2-atomic', '-verify-each', entry, '-o', '-'])
        assert a.stdout == b.stdout, name + ': changed standalone module'
        assert report(b.stderr) == p, (name, p, b.stderr)
    assert plans[0] == plans[1], name + ': different PM decision'
    print('PASS', name, 'invalid normal codegen' if codegen_invalid else 'object identity', flush=True)


check('whole-plan-unknown-cost', base)
attr = '"amdgpu-waves-per-eu"="2,2"'
check('missing', base.replace(attr, ''), 'missing-requested-occupancy')
check('unequal', base.replace(attr, '"amdgpu-waves-per-eu"="2,3"'), 'unequal-requested-occupancy')
check('impossible', base.replace(attr, '"amdgpu-waves-per-eu"="9,9"'), 'impossible-requested-occupancy')
check('clamped', base.replace(attr, '"amdgpu-waves-per-eu"="3,3"'), 'clamped-requested-occupancy')
check('unsupported', base.replace(attr, '"amdgpu-waves-per-eu"="1,1"'), 'unsupported-requested-occupancy')
check('malformed', base.replace(attr, '"amdgpu-waves-per-eu"="bad"'), 'malformed-requested-occupancy', codegen_invalid=True)
check('lds-clamp', base.replace('[6144 x i32] undef', '[12288 x i32] undef'), 'clamped-requested-occupancy')
check('excessive-lds', base.replace('[6144 x i32] undef', '[32768 x i32] undef'),
      'excessive-static-lds', codegen_invalid=True)
for name in ('vgpr', 'sgpr'):
    check('zero-' + name, base.replace(attr, attr + f' "amdgpu-num-{name}"="0"'), 'invalid-register-budget')
    check('clamped-' + name, base.replace(attr, attr + f' "amdgpu-num-{name}"="999"'), 'clamped-register-budget')
check('unsupported-agpr', base.replace('"amdgpu-agpr-alloc"="0"', '"amdgpu-agpr-alloc"="4,4"'), 'unsupported-agpr-contract')
check('wrong-function-subtarget', base.replace('"target-cpu"="gfx90a"', '"target-cpu"="gfx942"'),
      'publication-plan-unavailable', legal=False, cpu='gfx942')
# A missing input CPU attribute legitimately inherits the explicit command CPU.
# The normal pipeline installs that real contract before this proof point.
check('inherited-command-subtarget', base.replace('"target-cpu"="gfx90a"', ''))
for i in (0, 12, 23):
    load = next(m[0] for m in re.finditer(r'^  %[^ ]+ = load <4 x i32>[^\n]+', base, re.M)
                if f'%cost{i}.ptr,' in m[0])
    value = load.split(' =')[0].strip()
    extra = base.replace('i32 noundef %stage_stride_x4)',
                         'ptr addrspace(1) noalias writeonly %extra, i32 noundef %stage_stride_x4)')
    extra = extra.replace(load, load + f'\n  store <4 x i32> {value}, ptr addrspace(1) %extra, align 16')
    check('incomplete-plan-' + str(i), extra, 'publication-plan-unavailable', legal=False)
