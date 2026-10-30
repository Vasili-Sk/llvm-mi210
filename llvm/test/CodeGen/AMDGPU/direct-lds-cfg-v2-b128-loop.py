#!/usr/bin/env python3
"""Check one complete dynamic CK transaction and unchanged rejection."""
import json
from pathlib import Path
import re
import subprocess
import sys
source, stem, llc, opt = sys.argv[1:]
base = Path(source).read_text()
atomic = '-amdgpu-direct-lds-cfg-v2-atomic'
override = '-amdgpu-direct-lds-cfg-v2-allow-unknown-cost'


def run(cmd):
    p = subprocess.run(list(map(str, cmd)), capture_output=True, text=True, timeout=180)
    assert p.returncode == 0, (cmd, p.stderr[-6000:])
    return p


def decision(s):
    return json.loads(next(x.split(' ', 1)[1] for x in s.splitlines()
                           if x.startswith('AMDGPU-DIRECT-LDS-CFG-V2-B128 ')))


def module(s):
    return '\n'.join(x[2:] for x in s.split('\n...')[0].splitlines()[1:])+'\n'


def check(name, text, accepted=False, reason=None, level=2, selector=False):
    inp = Path(stem+'.'+name+'.ll')
    inp.write_text(text)
    observed_reason = None
    for pm in (0, 1):
        common = [llc, '-mtriple=amdgcn-amd-amdhsa', '-mcpu=gfx90a', '-O'+str(level),
                  '-verify-machineinstrs', '-enable-new-pm='+str(pm)]
        if selector:
            common += ['-global-isel=1', '-global-isel-abort=1']
        objs = []
        for n, flags in enumerate(([], [atomic], [override], [atomic, override])):
            out = Path(stem+f'.{name}.{pm}.{n}.o')
            p = run([*common, *flags, '-filetype=obj', inp, '-o', out])
            Path(str(out)+'.stderr').write_text(p.stderr)
            objs.append(out.read_bytes())
            if n == 3:
                d = decision(p.stderr)
                assert d['ir_changed'] == accepted, (name, d)
                assert not d['automatic_eligible']
                if accepted:
                    assert d['legal'] and d['pairs'] == d['producers'] == 24, d
                    assert d['dynamic_stages'] == '2*T+2' and d['loop_proofs_complete']
                else:
                    if pm == 0:
                        observed_reason = d['reason']
                    assert d['reason'] == observed_reason, (name, d)
                    if reason:
                        assert d['reason'] == reason, (name, d)
        assert objs[0] == objs[1] == objs[2], name
        assert (objs[0] != objs[3]) == accepted, name
        snaps = []
        for on in (False, True):
            out = Path(stem+f'.{name}.{pm}.{on}.mir')
            run([*common, *([atomic, override] if on else []),
                 '-stop-before=amdgpu-lower-kernel-arguments', inp, '-o', out])
            snaps.append(module(out.read_text()))
        if accepted:
            after = snaps[1]
            assert after.count('call void @llvm.amdgcn.global.load.lds.base(') == 24
            assert not re.search(r'load <4 x i32>, ptr addrspace\(1\)', after)
            assert not re.search(r'store <4 x i32> .*ptr addrspace\(3\)', after)
            assert len(re.findall(r'load <4 x i32>, ptr addrspace\(3\)', after)) == 96
            assert after.count('call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(') == 256
            assert after.count('call void @llvm.amdgcn.s.barrier()') == 8
            assert after.count('fence syncscope("workgroup")') == 16
            assert re.search(r'br i1 %[^,]+, label %do.body, label %do.end', after)
            assert not re.search(r'phi <4 x i32>', after)
        else:
            assert snaps[0] == snaps[1], name+': partial module mutation'
        # Direct opt checks use the same codegen entry IR. Selector/O1 guards
        # belong to the codegen pipeline, not a separately constructed opt TM.
        if not selector and level >= 2:
            entry = Path(stem+f'.{name}.{pm}.entry.ll')
            entry.write_text(snaps[0])
            p = run([opt, '--codegen-opt-level=2', '-mcpu=gfx90a', atomic, override,
                     '-passes=amdgpu-cfg-v2-publication,verify,require<scalar-evolution>,require<aa>',
                     '-verify-each', '-S', entry, '-o', '-'])
            d = decision(p.stderr)
            assert d['ir_changed'] == accepted, (name, d)
            if not accepted:
                assert p.stdout == run([opt, '-mcpu=gfx90a', '-passes=verify',
                                        '-S', entry, '-o', '-']).stdout, name
    print('PASS', name, observed_reason or 'complete-loop', flush=True)


check('full-loop-o2', base, True)
check('full-loop-o3', base, True, level=3)
check('o1-unsupported', base, reason='unsupported-b128-loop-backend', level=1)
check('gisel-unsupported', base, reason='unsupported-b128-loop-backend', selector=True)
check('wrong-step', base.replace('%add21 = add nuw nsw i64 %i.0, 2',
                                 '%add21 = add i64 %i.0, 4'), reason='unsupported-b128-loop-form')
check('wrong-init', base.replace('phi i64 [ 0, %if.end ]', 'phi i64 [ 2, %if.end ]'),
      reason='unsupported-b128-loop-form')
check('wrong-guard', base.replace('add i64 %trips, -65', 'add i64 %trips, -66'),
      reason='unsupported-b128-loop-form')
check('wrong-latch-predicate', base.replace('icmp samesign ult i64 %add21',
                                           'icmp slt i64 %add21'), reason='unsupported-b128-loop-form')
check('wrong-source-recurrence', base.replace('%add23 = add nuw nsw i64 %i.0, 3',
                                             '%add23 = add i64 %i.0, 4'),
      reason='unproved-b128-loop-source-recurrence')
check('missing-readonly', base.replace(' noundef readonly', ' noundef', 1),
      reason='unavailable-readonly-noalias-provenance')
check('missing-noalias', base.replace(' noalias', '', 1),
      reason='unavailable-readonly-noalias-provenance')
check('missing-resource', base.replace('"amdgpu-waves-per-eu"="2,2"', ''))
# A late reader retains an old logical value after destination reuse.
late = ('  %late.old = load <4 x i32>, ptr addrspace(3) %add.ptr.i139, align 16\n'
        '  store <4 x i32> %late.old, ptr addrspace(1) %operands.coerce, align 16\n')
check('late-old-reader', base.replace('  %add23 =', late+'  %add23 =', 1),
      reason='incomplete-b128-events')
# A third queued stage is live across the entire body, not a dead extra read.
extra = ('  %third.live = load <4 x i32>, ptr addrspace(1) %a.coerce, align 16\n')
third = base.replace('  br label %do.body', extra+'  br label %do.body', 1)
third = third.replace('do.end: ', 'do.end: ', 1)
third = third.replace('  %mul16.i619 =',
                      '  store <4 x i32> %third.live, ptr addrspace(1) %operands.coerce, align 16\n  %mul16.i619 =', 1)
assert 'store <4 x i32> %third.live' in third
check('third-live-stage', third, reason='incomplete-b128-events')
# Unexpected PHI users must not be dropped when the payload PHI is removed.
phi = re.search(r'(%aq.sroa.[^ ]+) = phi <4 x i32>', base)[1]
check('escaped-payload-phi', base.replace('  %add21 =',
      f'  store <4 x i32> {phi}, ptr addrspace(1) %operands.coerce, align 16\n  %add21 =', 1),
      reason='unproved-b128-loop-payload-recurrence')
check('wrong-phi-backedge', base.replace('[ %212, %do.body ]', '[ %211, %do.body ]', 1),
      reason='unproved-b128-loop-event-placement')
# The valid opaque residual is the middle-end u24 multiply seen by llc.
opaque = base.replace('%mul5.i = mul nuw nsw i32 %shr.i, 520',
                       '%mul5.i = call i32 @llvm.amdgcn.mul.u24.i32(i32 %shr.i, i32 520)')
opaque += '\ndeclare i32 @llvm.amdgcn.mul.u24.i32(i32, i32)\n'
check('opaque-u24-residual', opaque, True)
# Add an unevaluable lane term. It is not an IV sample or a host bound.
unknown = base.replace('  %idxprom.i = zext nneg i32 %add6.i to i64',
    '  %unproved.term = freeze i32 undef\n  %lane.term = add i32 %add6.i, %unproved.term\n'
    '  %idxprom.i = zext i32 %lane.term to i64', 1)
check('unevaluable-residual', unknown)
# First-word start fits u32; its complete 16-byte access does not.
overflow = base.replace('  %idxprom.i = zext nneg i32 %add6.i to i64',
    '  %edge.lane = and i32 %2, 1\n  %edge.wide = zext i32 %edge.lane to i64\n'
    '  %idxprom.i = mul i64 %edge.wide, 4294967292', 1)
check('final-word-boundary-overflow', overflow)
# A divergent pointer selection has no proved uniform base or provenance.
entry = ('  %bad.tid = call i32 @llvm.amdgcn.workitem.id.x()\n'
         '  %bad.cond = icmp ult i32 %bad.tid, 64\n'
         '  %bad.base = select i1 %bad.cond, ptr addrspace(1) %a.coerce, ptr addrspace(1) %b.coerce\n')
lines = base.splitlines(True)
start = next(i for i, l in enumerate(lines) if l == 'entry:\n')
lines[start+1:] = [l.replace('%a.coerce', '%bad.base') for l in lines[start+1:]]
lines.insert(start+1, entry)
check('divergent-base', ''.join(lines))
