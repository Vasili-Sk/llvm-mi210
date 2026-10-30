#!/usr/bin/env python3
"""Check the actual B1 transaction, unchanged rejections, and linked resources."""
import collections
import json
from pathlib import Path
import re
import subprocess
import sys

source, stem, llc, opt = sys.argv[1:]
base = Path(source).read_text()
atomic = '-amdgpu-direct-lds-cfg-v2-atomic=true'
override = '-amdgpu-direct-lds-cfg-v2-allow-unknown-cost=true'
headers = re.findall(r'^define protected amdgpu_kernel void @([^ (]+).*$', base, re.M)
symbol = next(x for x in headers if 'Lb1ELNS_25InMemoryDataOperationEnumE0' in x and x.endswith('Li2ELNS_10TailNumberE10EEEvNT_8ArgumentE'))
start = base.index('define protected amdgpu_kernel void @'+symbol+'(')
end = base.index('\n}', start) + 2
body = base[start:end]
commands = []


def run(cmd, label):
    cmd = list(map(str, cmd))
    z = subprocess.run(cmd, capture_output=True, text=True, timeout=240)
    Path(stem+'.'+label+'.stderr').write_text(z.stderr)
    commands.append(dict(argv=cmd, returncode=z.returncode))
    Path(stem+'.commands.json').write_text(json.dumps(commands, indent=2)+'\n')
    assert z.returncode == 0, (label, z.stderr[-5000:])
    return z


def decision(text):
    records = [json.loads(x.split(' ', 1)[1]) for x in text.splitlines() if x.startswith('AMDGPU-DIRECT-LDS-ACTUAL-B1 ')]
    return next(x for x in records if x['function'] == symbol)


def replace_function(fn):
    return base[:start]+fn+base[end:]


def once(text, old, new):
    assert text.count(old) == 1, (old, text.count(old))
    return text.replace(old, new, 1)


def policy(name, text, accepted=False, level=3):
    inp = Path(stem+'.'+name+'.ll')
    inp.write_text(text)
    results = []
    for mode, flags in [('off', []), ('cost-only', [override]), ('atomic-only', [atomic]), ('on', [atomic, override])]:
        out = Path(stem+'.'+name+'.'+mode+'.ll')
        z = run([opt, '-mcpu=gfx90a', '--codegen-opt-level='+str(level), *flags,
                 '-passes=amdgpu-cfg-v2-publication,verify', '-S', inp, '-o', out], name+'.'+mode)
        results.append(out.read_bytes())
        if mode == 'on':
            d = decision(z.stderr)
            assert d['ir_changed'] == accepted, (name, d)
            if accepted:
                assert d['legal'] and d['producers'] == d['pairs'] == 24, d
                f = out.read_text().split('define protected amdgpu_kernel void @'+symbol+'(', 1)[1].split('\n}', 1)[0]
                assert f.count('call void @llvm.amdgcn.global.load.lds.base(') == 24
                assert f.count('call void @llvm.amdgcn.s.barrier(') == 40
                assert f.count('call void @llvm.amdgcn.s.waitcnt(i32 112)') == 4
                assert f.count('call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(') == 512
                assert 'ck.b1.epilogue' in f and 'ck.b1.result' in f
                assert 'ck.b1.resource' not in out.read_text()
                assert 'amdgpu-waves-per-eu"="2,2' in out.read_text()
                assert re.findall(r'@__hip_cuid_[0-9a-f]+', out.read_text()) == re.findall(r'@__hip_cuid_[0-9a-f]+', base)
    assert results[0] == results[1] == results[2], name
    assert (results[0] != results[3]) == accepted, name


policy('positive', base, True)
policy('positive-o2', base, True, 2)
policy('o1', base, False, 1)
# Each mutation remains valid IR. The opt-only unsafe cases never reach a GPU.
negatives = {}
negatives['abi-align'] = replace_function(once(body, 'align 8 captures(none) %0', 'align 4 captures(none) %0'))
negatives['preload-inreg'] = replace_function(once(body, '(ptr addrspace(4) nofree noundef readonly byref(', '(i32 inreg %b1.preload, ptr addrspace(4) nofree noundef readonly byref('))
negatives['record-not-readonly'] = replace_function(once(body, 'noundef readonly byref(', 'noundef byref('))
negatives['workgroup'] = once(base, '"amdgpu-flat-work-group-size"="1,256"', '"amdgpu-flat-work-group-size"="128,256"') if base.count('"amdgpu-flat-work-group-size"="1,256"') == 1 else base.replace('"amdgpu-flat-work-group-size"="1,256"', '"amdgpu-flat-work-group-size"="128,256"')
negatives['target'] = base.replace('amdgpu9.0a', 'amdgcn').replace('"target-cpu"="gfx90a"', '"target-cpu"="gfx942"')
negatives['other-wave-target'] = base.replace('amdgpu9.0a', 'amdgcn').replace('"target-cpu"="gfx90a"', '"target-cpu"="gfx1100"')
for name, value in [('missing-minimum', None), ('other-minimum', '1'), ('excessive-minimum', '8'), ('unknown-lds', None), ('small-lds', '16384'), ('large-lds', '65536')]:
    key = 'amdgpu-lds-size' if 'lds' in name else 'amdgpu-waves-per-eu'
    old = '"'+key+'"="'+('24576' if 'lds' in name else '2')+'"'
    assert old in base
    negatives[name] = base.replace(old, '' if value is None else '"'+key+'"="'+value+'"')
negatives['sgpr-budget'] = base.replace('"amdgpu-waves-per-eu"="2"', '"amdgpu-waves-per-eu"="2" "amdgpu-num-sgpr"="8"')
rawlines = [l for l in body.splitlines() if 'call <4 x i32> @llvm.amdgcn.raw.ptr.buffer.load.v4i32(' in l]
assert len(rawlines) == 24
for idx in (0, 12, 23):
    changed = rawlines[idx].replace(', i32 0, i32 0)', ', i32 16, i32 0)')
    negatives['transaction-'+str(idx)] = replace_function(once(body, rawlines[idx], changed))
for name, suffix in [('cache-flags', ', i32 0, i32 1)'), ('wrapping-soffset', ', i32 -1, i32 0)')]:
    negatives[name] = replace_function(once(body, rawlines[0], rawlines[0].replace(', i32 0, i32 0)', suffix)))
negatives['missing-alias-proof'] = replace_function(once(body, rawlines[0], rawlines[0].split(', !alias.scope')[0]))
resources = [l for l in body.splitlines() if '@llvm.amdgcn.make.buffer.rsrc.p8.p1.i64(' in l]
for name, old, new in [('stride', ', i16 0,', ', i16 1,'), ('config', ', i32 131072)', ', i32 0)')]:
    negatives[name] = replace_function(once(body, resources[0], resources[0].replace(old, new)))
for name, value in [('short-extent', '65520'), ('zero-extent', '0'), ('wrapping-extent', '4294967296')]:
    changed = re.sub(r', i64 %[^,]+, i32 131072\)', ', i64 '+value+', i32 131072)', resources[0])
    assert changed != resources[0]
    negatives[name] = replace_function(once(body, resources[0], changed))
for name, pointer in [('unknown-base', 'null'), ('high-bits', 'inttoptr (i64 562949953421312 to ptr addrspace(1))')]:
    changed = re.sub(r'\(ptr addrspace\(1\) %[^,]+,', '(ptr addrspace(1) '+pointer+',', resources[0])
    negatives[name] = replace_function(once(body, resources[0], changed))
# A new divergent/misaligned pointer cannot acquire source provenance from AS8.
for name, offset in [('misaligned-base', '8'), ('divergent-base', '%94')]:
    line = resources[0]
    original = re.search(r'\(ptr addrspace\(1\) (%[^,]+),', line)[1]
    instruction = '  %b1.bad.base = getelementptr i8, ptr addrspace(1) '+original+', i32 '+offset+'\n'
    negatives[name] = replace_function(once(body, line, instruction+line.replace(original, '%b1.bad.base', 1)))
# Mutate real i32 init/step/latch, not the old V05 i64 extraction.
iv = next(l for l in body.splitlines() if '%i.0.i.i.i.i = phi i32' in l)
negatives['iv-init'] = replace_function(once(body, iv, iv.replace('[ 0,', '[ 2,', 1)))
step = next(l for l in body.splitlines() if re.search(r'^  %add.i.i.i.i = add ', l))
negatives['iv-step'] = replace_function(once(body, step, step.rsplit(', 2', 1)[0]+', 4'))
latch = next(l for l in body.splitlines() if '%cmp.i500.i.i.i = icmp slt ' in l)
negatives['iv-latch'] = replace_function(once(body, latch, latch.replace('icmp slt', 'icmp sle')))
store = next(l for l in body.splitlines() if l.strip().startswith('store <4 x i32>'))
negatives['incomplete-producer'] = replace_function(once(body, store+'\n', ''))
negatives['extra-producer'] = replace_function(once(body, store, store+'\n'+store))
read = next(l for l in body.splitlines() if ' = load <4 x i32>' in l)
extra_read = re.sub(r'^  %[^ ]+ =', '  %b1.extra.read =', read)
negatives['extra-reader'] = replace_function(once(body, read, read+'\n'+extra_read))
read_name = read.strip().split(' =')[0]
extra = '  %b1.extra.word = extractelement <4 x i32> '+read_name+', i32 0'
negatives['extra-reader-use'] = replace_function(once(body, read, read+'\n'+extra))
# A shuffle write must cover the old observed word in its own epoch.
scalar_store = next(l for l in body.splitlines() if l.strip().startswith('store i32 '))
negatives['changed-shuffle'] = replace_function(once(body, scalar_store+'\n', ''))
wait = next(l for l in body.splitlines() if '@llvm.amdgcn.s.waitcnt(i32 49279)' in l)
negatives['publication-wait'] = replace_function(body.replace(wait, wait.replace('49279', '112'), 1))
# A third live stage cannot overwrite a still-consumed tile.
stores = [l for l in body.splitlines() if l.strip().startswith('store <4 x i32>')]
third = once(body, stores[12]+'\n', '')
third = once(third, rawlines[12], rawlines[12]+'\n'+stores[12])
negatives['third-live-stage'] = replace_function(third)
pointer = re.search(r'ptr addrspace\(3\) (%[^,]+),', store)[1]
observer = '  call void @b1_observer(ptr addrspace(3) '+pointer+')'
negatives['observer'] = replace_function(body.replace(wait, observer+'\n'+wait, 1))+'\ndeclare void @b1_observer(ptr addrspace(3))\n'
for name, text in negatives.items():
    policy(name, text)

# Both backend managers, O2/O3, final codegen including classic fallback.
# No image from this fixture is imported or launched.
flags = ['-mcpu=gfx90a', '-verify-machineinstrs', '-amdgpu-kernarg-preload-count=32',
         '-lsr-drop-solution=1', '-amdgpu-early-inline-all=true', '-amdgpu-function-calls=false',
         '-enable-post-misched=0']
for level in (2, 3):
    for pm in (0, 1):
        inp = Path(stem+'.machine-input.ll')
        inp.write_text(base)
        obj = Path(stem+f'.machine-o{level}-pm{pm}.o')
        z = run([llc, *flags, '-O'+str(level), '-enable-new-pm='+str(pm), atomic, override,
                 '-filetype=obj', inp, '-o', obj], f'machine-o{level}-pm{pm}')
        assert decision(z.stderr)['ir_changed']
        readobj = str(Path(llc).parent/'llvm-readobj') if '/' in llc else 'llvm-readobj'
        meta = run([readobj, '--notes', obj], f'metadata-o{level}-pm{pm}').stdout
        entry = next(x for x in re.split(r'(?m)^  - ', meta) if re.search(r'(?m)^    \.name:\s+'+re.escape(symbol)+r'$', x))
        for key in ('private_segment_fixed_size', 'sgpr_spill_count', 'vgpr_spill_count'):
            assert re.search(r'\.'+key+r':\s+0\b', entry), (level, pm, key)
        for key, limit in [('sgpr_count', 102), ('vgpr_count', 256)]:
            assert int(re.search(r'\.'+key+r':\s+(\d+)', entry)[1]) <= limit
print('Actual B1: positive, cost/off identity,', len(negatives), 'rejections, and four backend images passed')
