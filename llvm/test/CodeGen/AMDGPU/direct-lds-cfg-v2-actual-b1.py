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
machine_facts = {}


def run(cmd, label):
    cmd = list(map(str, cmd))
    z = subprocess.run(cmd, capture_output=True, text=True, timeout=240)
    Path(stem+'.'+label+'.stdout').write_text(z.stdout)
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


def selected_function(text):
    marker = 'define protected amdgpu_kernel void @'+symbol+'('
    begin = text.index(marker)
    finish = text.index('\n}', begin) + 2
    return text[begin:finish]


def ssa_definitions(function):
    return {m[1]: m[2] for m in re.finditer(r'^\s*(%[-\w.$]+) = (.*)$', function, re.M)}


def dependencies(definitions, root):
    seen = set()
    pending = [root]
    while pending:
        value = pending.pop()
        if value in seen:
            continue
        seen.add(value)
        pending.extend(x for x in re.findall(r'%[-\w.$]+', definitions.get(value, ''))
                       if x in definitions)
    return seen


def source_prefix_audit(function):
    labels = list(re.finditer(r'^([-\w.$]+):[^\n]*$', function, re.M))
    blocks = {}
    for index, match in enumerate(labels):
        stop = labels[index+1].start() if index+1 < len(labels) else function.rfind('\n}')
        blocks[match[1]] = [x.strip() for x in function[match.end():stop].splitlines()
                            if x.strip() and not x.strip().startswith(';')]
    assert labels and labels[0][1] == 'entry'
    gate = next(name for name, lines in blocks.items()
                if any(x.startswith('br i1 %c2.geometry.eligibility,') for x in lines))
    graph = {}
    prefix = {}
    pending = ['entry']
    while pending:
        name = pending.pop()
        if name in graph:
            continue
        assert name in blocks and blocks[name]
        lines = blocks[name]
        if name == gate:
            branch = next(i for i, line in enumerate(lines)
                          if line.startswith('br i1 %c2.geometry.eligibility,'))
            prefix[name] = lines[:branch+1]
            graph[name] = []
            continue
        term = lines[-1]
        assert term.startswith('br '), (name, term)
        edges = re.findall(r'label %([-\w.$]+)', term)
        assert len(edges) in (1, 2), (name, term)
        graph[name] = edges
        prefix[name] = lines[:-1]
        pending.extend(edges)
    grey = set()
    order = []

    def visit(name):
        assert name not in grey, ('prefix cycle', name)
        if name in order:
            return
        grey.add(name)
        for successor in graph[name]:
            visit(successor)
        grey.remove(name)
        order.append(name)

    visit('entry')
    path_count = {}
    max_edges = {}
    for name in order:
        if name == gate:
            path_count[name] = 1
            max_edges[name] = 0
        else:
            path_count[name] = sum(path_count[x] for x in graph[name])
            max_edges[name] = 1 + max(max_edges[x] for x in graph[name])
    allowed_calls = {
        'llvm.amdgcn.workgroup.id.x', 'llvm.amdgcn.workgroup.id.z',
        'llvm.amdgcn.workitem.id.x', 'llvm.experimental.noalias.scope.decl',
        'llvm.amdgcn.rcp.f32', 'llvm.amdgcn.readfirstlane.i32',
        'llvm.amdgcn.make.buffer.rsrc.p8.p1.i64', 'llvm.amdgcn.dispatch.ptr'
    }
    for name in order:
        for line in prefix[name]:
            assert ' volatile ' not in line and ' atomic ' not in line
            assert not line.startswith(('store ', 'fence ')), (name, line)
            rhs = line.split(' = ', 1)[-1]
            if re.match(r'(?:tail )?call ', rhs):
                callee = re.search(r'@([-\w.$]+)\(', rhs)
                assert callee and callee[1] in allowed_calls, (name, line)
                assert 'convergencectrl' not in line
            elif rhs.startswith('load '):
                assert 'ptr addrspace(4)' in rhs, (name, line)
            assert '@llvm.amdgcn.s.barrier' not in line
            assert '@llvm.amdgcn.ballot' not in line
            assert '@llvm.amdgcn.raw.ptr.buffer.load' not in line
    return dict(blocks=len(graph), paths=path_count['entry'],
                max_edges=max_edges['entry'], gate=gate)


def audit_emission(text):
    function = selected_function(text)
    definitions = ssa_definitions(function)
    roots = {
        16: '%karg.sroa.1.0.copyload', 24: '%karg.sroa.3.0.copyload',
        28: '%karg.sroa.6.0.copyload', 32: '%karg.sroa.7.0.copyload',
        48: '%karg.sroa.11.0.copyload', 60: '%karg.sroa.127.0.copyload',
        68: '%karg.sroa.138.0.copyload'
    }
    required = {16: 256, 24: 256, 28: 256, 32: 256, 48: 1, 60: 256, 68: 16}
    for byte, root in roots.items():
        choice = f'%c2.i32.byte{byte}.freeze'
        assert definitions[choice] == 'freeze i32 '+root
        uses = re.findall(r'(?<![-\w.$])'+re.escape(root)+r'(?![-\w.$])', function)
        assert len(uses) == 2, (byte, len(uses))
        assert definitions[f'%c2.i32.byte{byte}.eq'] == f'icmp eq i32 {choice}, {required[byte]}'
    nroot = '%karg.sroa.2.0.copyload'
    nchoice = '%karg.sroa.2.0.copyload.fr'
    assert definitions[nchoice] == 'freeze i32 '+nroot
    assert len(re.findall(r'(?<![-\w.$])'+re.escape(nroot)+r'(?![-\w.$])', function)) == 2
    assert definitions['%c2.n.fr.eq'] == 'icmp eq i32 '+nchoice+', 128'
    assert definitions['%c2.group.z.eq'].endswith(', 0')
    assert definitions['%c2.group.x.eq'].endswith(', 0')
    for identifier in ('c2.integer.eligibility', 'c2.resources.eligibility',
                       'c2.local.complete.eligibility', 'c2.geometry.eligibility',
                       'c2.agreed.eligibility'):
        assert '%'+identifier in definitions
        assert identifier.replace('.eligibility', '.eligible') not in function
    for observation, choices in {
        '%90': {'%c2.i32.byte16.freeze', nchoice},
        '%91': {'%c2.i32.byte16.freeze', nchoice},
        '%96': {'%c2.i32.byte68.freeze'}
    }.items():
        assert '@llvm.amdgcn.readfirstlane.i32' in definitions[observation]
        assert choices <= dependencies(definitions, observation), observation
    snapshots = {}
    for name in ('a', 'b'):
        snapshot = '%c2.snapshot.'+name
        match = re.fullmatch(r'freeze ptr addrspace\(8\) (%[-\w.$]+)', definitions[snapshot])
        assert match
        snapshots[name] = match[1]
        assert definitions[f'%c2.resource.{name}.bits'] == \
               f'ptrtoint ptr addrspace(8) {snapshot} to i128'
        for suffix in ('aligned', 'range', 'stride.eq', 'extent.eq', 'configuration.eq', 'ok'):
            assert f'%c2.resource.{name}.{suffix}' in definitions
    assert definitions['%c2.resource.a.extent.eq'].endswith(', 65536')
    assert definitions['%c2.resource.b.extent.eq'].endswith(', 32768')
    assert definitions['%c2.resource.a.configuration.eq'].endswith(', 131072')
    assert definitions['%c2.resource.b.configuration.eq'].endswith(', 131072')
    direct = [x.strip() for x in function.splitlines()
              if '@llvm.amdgcn.gfx90a.as8.global.load.lds.x4(' in x]
    classic = [x.strip() for x in function.splitlines()
               if '@llvm.amdgcn.raw.ptr.buffer.load.v4i32(' in x]
    assert len(direct) == len(classic) == 24
    assert sum('ptr addrspace(8) %c2.snapshot.a,' in x for x in direct) == 16
    assert sum('ptr addrspace(8) %c2.snapshot.b,' in x for x in direct) == 8
    assert sum('ptr addrspace(8) '+snapshots['a']+',' in x for x in classic) == 16
    assert sum('ptr addrspace(8) '+snapshots['b']+',' in x for x in classic) == 8
    assert all(', i32 16, i32 ' in x and x.endswith(', i32 0, i32 0, i32 0)')
               and '!alias.scope' not in x and '!noalias' not in x for x in direct)
    snapshot_position = min(function.index('%c2.snapshot.a ='), function.index('%c2.snapshot.b ='))
    assert snapshot_position < function.index('%c2.resources.eligibility =')
    assert snapshot_position < function.index('@llvm.amdgcn.gfx90a.as8.global.load.lds.x4(')
    assert 'br i1 %c2.geometry.eligibility, label %c2.agreement, label %ck.b1.classic.prefetch' in function
    assert 'br i1 %c2.agreed.eligibility, label %ck.b1.classic.prefetch.b1.direct, label %ck.b1.classic.prefetch' in function
    assert function.count('call i64 @llvm.amdgcn.ballot.i64(i1 %c2.local.complete.eligibility)') == 1
    assert function.count('store i32 %c2.agreement.vote,') == 1
    assert function.count('fence syncscope("workgroup") release') == 1
    assert function.count('fence syncscope("workgroup") acquire') == 1
    assert function.count('call void @llvm.amdgcn.s.barrier()') == 41
    assert function.count('call void @llvm.amdgcn.s.waitcnt(i32 112)') == 4
    assert function.count('call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(') == 512
    assert 'ck.b1.epilogue' in function and 'ck.b1.result' in function
    vote_name = '@llvm.amdgcn.kernel.'+symbol+'.c2.votes'
    vote = re.search(r'^'+re.escape(vote_name)+
                     r' = internal addrspace\(3\) global \[4 x i32\] poison, align 16, !absolute_symbol !(\d+)$',
                     text, re.M)
    assert vote and re.search(r'^!'+vote[1]+r' = !\{i32 24576, i32 24577\}$', text, re.M)
    payload_name = '@llvm.amdgcn.kernel.'+symbol+'.lds'
    payload = next(x for x in text.splitlines() if x.startswith(payload_name+' = '))
    payload_meta = re.search(r'!absolute_symbol !(\d+)', payload)
    assert payload_meta and re.search(r'^!'+payload_meta[1]+r' = !\{i32 0, i32 1\}$', text, re.M)
    payload_type = payload.split(' global ', 1)[1].split(' poison', 1)[0]
    assert payload_type+' = type { [24576 x i8] }' in text
    group = re.search(r'#(\d+)\b', function.splitlines()[0])[1]
    attrs = re.search(r'^attributes #'+group+r' = \{([^\n]+)\}$', text, re.M)[1]
    assert '"amdgpu-lds-size"="24592"' in attrs
    assert '"amdgpu-waves-per-eu"="2,2"' in attrs
    assert text.count('llvm.assume') == base.count('llvm.assume')
    prefix = source_prefix_audit(function)
    return dict(prefix=prefix, resources=snapshots, direct=24, classic=24,
                barriers=41, publication_waits=4)


def audit_uniformity(report):
    marker = "UniformityInfo for function '"+symbol+"':"
    start = report.index(marker)
    end = report.find("\nUniformityInfo for function '", start+len(marker))
    section = report[start:end if end >= 0 else len(report)]

    def line_for(name):
        return next(x for x in section.splitlines() if name+' =' in x)

    for name in ('%c2.snapshot.a', '%c2.snapshot.b', '%c2.integer.eligibility',
                 '%c2.resources.eligibility', '%c2.local.complete.eligibility',
                 '%c2.geometry.eligibility', '%c2.agreement.ballot',
                 '%c2.agreement.wave.pass', '%c2.agreement.vote',
                 '%c2.agreed.eligibility'):
        assert 'DIVERGENT:' not in line_for(name), (name, line_for(name))
    for name in ('%c2.agreement.wave', '%c2.agreement.lane', '%c2.agreement.leader'):
        assert 'DIVERGENT:' in line_for(name), (name, line_for(name))
    assert 'DIVERGENT:' not in next(x for x in section.splitlines()
                                    if 'br i1 %c2.geometry.eligibility,' in x)
    assert 'DIVERGENT:' not in next(x for x in section.splitlines()
                                    if 'br i1 %c2.agreed.eligibility,' in x)


def parse_isa(text):
    instructions = []
    for line in text.splitlines():
        match = re.match(r'^\s+([a-z][a-z0-9_.]+)(?:\s+(.*?))?\s+//\s+([0-9A-Fa-f]+):', line)
        if match:
            instructions.append(dict(op=match[1], args=(match[2] or '').strip(),
                                     pc=int(match[3], 16), line=line.strip()))
    assert instructions
    return instructions


def audit_machine(isa, metadata):
    code = parse_isa(isa)
    counts = collections.Counter(x['op'] for x in code)
    direct = [i for i, x in enumerate(code)
              if x['op'] == 'global_load_dwordx4' and x['args'].endswith(' lds')]
    assert len(direct) == 24
    sources = collections.Counter(re.search(r', (s(?:\[\d+:\d+\]|\d+)) lds$', code[i]['args'])[1]
                                  for i in direct)
    assert sorted(sources.values()) == [8, 16], sources
    for index in direct:
        assert code[index-1]['op'] == 's_nop' and code[index-1]['args'] == '0'
        assert code[index-2]['op'] == 's_mov_b32' and code[index-2]['args'].startswith('m0, ')
    for group in range(4):
        chunk = direct[group*6:(group+1)*6]
        limit = direct[(group+1)*6] if group != 3 else len(code)
        barrier = next(i for i in range(chunk[-1]+1, limit) if code[i]['op'] == 's_barrier')
        assert code[barrier-1]['op'] == 's_waitcnt'
        assert 'vmcnt(0)' in code[barrier-1]['args']
        assert any(x['op'] == 'ds_read_b128' for x in code[barrier+1:limit])
    vote_stores = [i for i, x in enumerate(code)
                   if x['op'] == 'ds_write_b32' and 'offset:24576' in x['args']]
    vote_reads = [i for i, x in enumerate(code)
                  if x['op'] == 'ds_read_b128' and 'offset:24576' in x['args']]
    assert len(vote_stores) == len(vote_reads) == 1
    store, read = vote_stores[0], vote_reads[0]
    assert [x['op'] for x in code[store-3:store+1]] == [
        'v_lshrrev_b32_e32', 'v_and_b32_e32', 'v_mov_b32_e32', 'ds_write_b32']
    assert ', 4, v0' in code[store-3]['args'] and ', 12, ' in code[store-2]['args']
    assert [x['op'] for x in code[store+1:read+1]] == [
        's_or_b64', 's_waitcnt', 's_barrier', 'v_mov_b32_e32', 'ds_read_b128']
    assert code[store+1]['args'].startswith('exec, exec, ')
    assert code[store+2]['args'] == 'lgkmcnt(0)'
    assert code[read+1]['op'] == 's_waitcnt' and code[read+1]['args'] == 'lgkmcnt(0)'
    assert [x['op'] for x in code[read+2:read+5]] == [
        'v_and_b32_e32', 'v_and_b32_e32', 'v_and_b32_e32']
    lane = max(i for i in range(store)
               if code[i]['op'] == 'v_and_b32_e32' and ', 63, v0' in code[i]['args'])
    assert [x['op'] for x in code[lane:store+1]] == [
        'v_and_b32_e32', 's_and_b64', 's_cselect_b32', 'v_cmp_ne_u32_e64',
        'v_cmp_eq_u32_e32', 's_and_saveexec_b64', 's_cbranch_execz',
        's_cmp_eq_u64', 's_cselect_b32', 'v_lshrrev_b32_e32',
        'v_and_b32_e32', 'v_mov_b32_e32', 'ds_write_b32']
    gates = [i for i in range(store) if code[i]['op'] == 's_cbranch_vccnz']
    assert len(gates) == 1
    gate = gates[0]

    def target(index):
        value = int(code[index]['args'].split()[0], 0)
        if value >= 32768:
            value -= 65536
        return code[index]['pc'] + 4 + 4*value

    by_pc = {x['pc']: i for i, x in enumerate(code)}
    bypass_pc = target(gate)
    assert bypass_pc in by_pc and read < by_pc[bypass_pc]
    assert code[by_pc[bypass_pc]]['op'] == 's_mov_b64'
    assert code[by_pc[bypass_pc]]['args'].endswith(', -1')
    assert code[by_pc[bypass_pc]+1]['op'] == 's_mov_b64'
    assert code[by_pc[bypass_pc]+1]['args'].endswith(', 0')
    graph = {}
    pending = [0]
    while pending:
        index = pending.pop()
        if index in graph:
            continue
        assert index <= gate
        if index == gate:
            graph[index] = []
            continue
        instruction = code[index]
        assert instruction['op'] != 's_endpgm'
        assert 'saveexec' not in instruction['op'] and 'cmpx' not in instruction['op']
        assert not re.match(r'exec(?:_lo|_hi)?(?:,|$)', instruction['args'])
        assert instruction['op'] != 's_barrier'
        assert not instruction['op'].startswith(('ds_write', 'global_store', 'buffer_store',
                                                  'flat_store', 'scratch_store'))
        if instruction['op'] == 's_branch':
            edges = [by_pc[target(index)]]
        elif instruction['op'].startswith('s_cbranch_'):
            edges = [by_pc[target(index)], index+1]
        else:
            edges = [index+1]
        graph[index] = edges
        pending.extend(edges)
    grey = set()
    done = set()
    paths = {}
    depth = {}

    def visit(index):
        assert index not in grey, ('machine prefix cycle', code[index])
        if index in done:
            return
        grey.add(index)
        for successor in graph[index]:
            visit(successor)
        grey.remove(index)
        done.add(index)
        paths[index] = 1 if index == gate else sum(paths[x] for x in graph[index])
        depth[index] = 0 if index == gate else 1+max(depth[x] for x in graph[index])

    visit(0)
    entry = next(x for x in re.split(r'(?m)^  - ', metadata)
                 if re.search(r'(?m)^    \.name:\s+'+re.escape(symbol)+r'$', x))

    def fact(name):
        match = re.search(r'\.'+name+r':\s+(\d+)\b', entry)
        assert match, name
        return int(match[1])

    facts = {name: fact(name) for name in (
        'group_segment_fixed_size', 'private_segment_fixed_size',
        'kernarg_segment_size', 'kernarg_segment_align', 'sgpr_count',
        'vgpr_count', 'agpr_count', 'sgpr_spill_count', 'vgpr_spill_count',
        'wavefront_size', 'max_flat_workgroup_size')}
    assert facts['group_segment_fixed_size'] == 24592
    assert facts['private_segment_fixed_size'] == 0
    assert facts['kernarg_segment_size'] == 136 and facts['kernarg_segment_align'] == 8
    assert facts['sgpr_count'] <= 102 and facts['vgpr_count'] <= 256
    assert facts['agpr_count'] == facts['sgpr_spill_count'] == facts['vgpr_spill_count'] == 0
    assert facts['wavefront_size'] == 64 and facts['max_flat_workgroup_size'] == 256
    assert counts['s_barrier'] == 41
    assert counts['v_mfma_i32_32x32x8i8'] == 512
    assert counts['ds_write_b128'] == 24
    assert not any(x['op'].startswith('scratch_') for x in code)
    selection = next(i for i in range(read+1, len(code))
                     if code[i]['op'] == 's_cbranch_vccz')
    assert by_pc[bypass_pc] < selection
    direct_block = by_pc[target(selection)]
    assert selection < direct_block <= direct[0]
    classic_path = code[selection+1:direct_block]
    classic_counts = collections.Counter(x['op'] for x in classic_path)
    assert classic_counts['buffer_load_dwordx4'] == 16
    assert classic_counts['ds_write_b128'] == 24
    assert classic_counts['ds_read_b128'] == 48
    assert classic_counts['v_mfma_i32_32x32x8i8'] == 256
    assert classic_counts['s_barrier'] == 12
    assert classic_path[-1]['op'] == 's_branch'
    epilogue = by_pc[target(direct_block-1)]
    direct_path = code[direct_block:epilogue]
    direct_counts = collections.Counter(x['op'] for x in direct_path)
    assert direct_counts['global_load_dwordx4'] == 24
    assert direct_counts['ds_write_b128'] == 0
    assert direct_counts['ds_read_b128'] == 96
    assert direct_counts['v_mfma_i32_32x32x8i8'] == 256
    assert direct_counts['s_barrier'] == 12
    return dict(metadata=facts, opcodes=dict(counts), direct_producers=24,
                source_pair_uses=sorted(sources.values()), prefix_paths=paths[0],
                prefix_max_instructions=depth[0], geometry_gate_pc=code[gate]['pc'],
                vote_store_pc=code[store]['pc'], vote_read_pc=code[read]['pc'],
                selection_pc=code[selection]['pc'],
                classic_static_opcodes=dict(classic_counts),
                direct_static_opcodes=dict(direct_counts),
                shared_epilogue_pc=code[epilogue]['pc'])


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
                assert d['agreement'] == 'g1-g2-and-256' and d['vote_bytes'] == 16
                assert d['final_ir_resource_gate'] is True
                assert d['final_allocation'] == d['actual_residency'] == \
                       d['spill_freedom'] == 'unproved'
                emitted = out.read_text()
                facts = audit_emission(emitted)
                Path(stem+'.'+name+'.emission.json').write_text(json.dumps(facts, indent=2)+'\n')
                assert 'ck.b1.resource' not in emitted
                assert re.findall(r'@__hip_cuid_[0-9a-f]+', emitted) == re.findall(r'@__hip_cuid_[0-9a-f]+', base)
                if name == 'positive':
                    uniformity = run([opt, '-mcpu=gfx90a', '-passes=print<uniformity>',
                                      '-disable-output', out], 'positive-uniformity')
                    audit_uniformity(uniformity.stderr)
                    counter = once(emitted,
                                   '  %c2.i32.byte68.freeze = freeze i32 %karg.sroa.138.0.copyload\n',
                                   '  %c2.i32.byte68.freeze = freeze i32 20\n')
                    counter_in = Path(stem+'.byte68-defined-20.ll')
                    counter_out = Path(stem+'.byte68-defined-20-folded.ll')
                    counter_in.write_text(counter)
                    run([opt, '-passes=instcombine,verify', '-S', counter_in,
                         '-o', counter_out], 'byte68-defined-20')
                    folded = selected_function(counter_out.read_text())
                    assert '@llvm.amdgcn.ballot' not in folded
                    assert 'store i32 0, ptr addrspace(3) %c2.agreement.slot, align 4' in folded
                    assert 'label %ck.b1.classic.prefetch, label %ck.b1.classic.prefetch.b1.direct' in folded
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
negatives['resource-layout'] = once(
    base, 'p8:128:128:128:48', 'p8:64:64:64:48')
negatives['resource-index-width'] = once(
    base, 'p8:128:128:128:48', 'p8:128:128:128:64')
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
resources = [l for l in body.splitlines()
             if '@llvm.amdgcn.make.buffer.rsrc.p8.p1.i64(' in l]
assert len(resources) == 5
resources = resources[:2]
root68 = next(l for l in body.splitlines()
              if '%karg.sroa.138.0.copyload = load i32' in l)
negatives['integer-root-extra-use'] = replace_function(once(
    body, root68, root68+'\n  %b1.extra.root.use = add i32 %karg.sroa.138.0.copyload, 0'))
for index, resource in enumerate(resources):
    resource_name = resource.strip().split(' =', 1)[0]
    suffix = '' if index == 0 else '-b'
    negatives['resource-extra-use'+suffix] = replace_function(once(
        body, resource, resource+'\n  %b1.extra.resource.bits'+suffix.replace('-', '.')+
        ' = ptrtoint ptr addrspace(8) '+resource_name+' to i128'))
b_extent = next(l for l in body.splitlines()
                if ' = ashr exact i64 ' in l and '.i180.i.i.i.i' in l)
negatives['b-extent-not-exact'] = replace_function(once(
    body, b_extent, b_extent.replace('ashr exact', 'ashr', 1)))
negatives['prefix-effect'] = replace_function(once(
    body, rawlines[0], '  call void @b1_prefix_observer()\n'+rawlines[0])) + \
    '\ndeclare void @b1_prefix_observer()\n'
negatives['mixed-lds-global'] = replace_function(once(
    body, rawlines[0], '  %b1.extra.lds.value = load i32, ptr addrspace(3) @b1.extra.lds, align 4\n'+rawlines[0])) + \
    '\n@b1.extra.lds = internal addrspace(3) global i32 poison, align 4\n'
for index, resource in enumerate(resources):
    suffix = '' if index == 0 else '-b'
    for name, old, new in [('stride', ', i16 0,', ', i16 1,'),
                           ('config', ', i32 131072)', ', i32 0)')]:
        negatives[name+suffix] = replace_function(once(
            body, resource, resource.replace(old, new)))
for name, value in [('short-extent', '65520'), ('zero-extent', '0'), ('wrapping-extent', '4294967296')]:
    changed = re.sub(r', i64 %[^,]+, i32 131072\)', ', i64 '+value+', i32 131072)', resources[0])
    assert changed != resources[0]
    negatives[name] = replace_function(once(body, resources[0], changed))
for name, pointer in [('unknown-base', 'null'), ('high-bits', 'inttoptr (i64 562949953421312 to ptr addrspace(1))')]:
    changed = re.sub(r'\(ptr addrspace\(1\) %[^,]+,', '(ptr addrspace(1) '+pointer+',', resources[0])
    negatives[name] = replace_function(once(body, resources[0], changed))
b_resource_short = re.sub(r', i64 %[^,]+, i32 131072\)',
                          ', i64 32752, i32 131072)', resources[1])
assert b_resource_short != resources[1]
negatives['short-extent-b'] = replace_function(once(
    body, resources[1], b_resource_short))
b_resource_unknown = re.sub(r'\(ptr addrspace\(1\) %[^,]+,',
                            '(ptr addrspace(1) null,', resources[1])
assert b_resource_unknown != resources[1]
negatives['unknown-base-b'] = replace_function(once(
    body, resources[1], b_resource_unknown))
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
# Poison/freeze cases stay CPU-only. Rejection must preserve the entire module,
# including attributes and declarations. Do not remove the constraining assume.
offset = re.search(r'\(ptr addrspace\(8\) [^,]+, i32 ([^,]+),', rawlines[0])[1]

def offset_expression(lines, assume=False):
    text = replace_function(once(body, rawlines[0], '\n'.join(
        ['  '+x for x in lines] +
        (['  %p1.allowed = icmp eq i32 %p1.offset, 0',
          '  call void @llvm.assume(i1 %p1.allowed)'] if assume else []) +
        [rawlines[0].replace(', i32 '+offset+',', ', i32 %p1.offset,', 1)])))
    return text + ('\ndeclare void @llvm.assume(i1 noundef)\n' if assume else '')

poison = {}
poison['exact-independent-counterexample'] = offset_expression([
    '%p1.overflow = add nuw i32 '+offset+', -1',
    '%p1.choice = freeze i32 %p1.overflow',
    '%p1.offset = add i32 %p1.choice, 1'], True)
for name, expr, restore in [
    ('nuw-add', 'add nuw i32 '+offset+', -1', 'add i32 %p1.value, 1'),
    ('nsw-add', 'add nsw i32 '+offset+', 2147483647', 'sub i32 %p1.value, 2147483647'),
    ('nuw-sub', 'sub nuw i32 '+offset+', 1', 'add i32 %p1.value, 1'),
    ('disjoint', 'or disjoint i32 '+offset+', '+offset, 'add i32 %p1.value, 0'),
    ('overshift', 'shl i32 '+offset+', 32', 'add i32 %p1.value, 0'),
    ('zero-divisor', 'udiv i32 '+offset+', 0', 'add i32 %p1.value, 0'),
    ('signed-div-overflow', 'sdiv i32 -2147483648, -1', 'add i32 %p1.value, '+offset),
    ('signed-rem-overflow', 'srem i32 -2147483648, -1', 'add i32 %p1.value, '+offset),
    ('trunc-nuw', 'trunc nuw i32 '+offset+' to i8', 'zext i8 %p1.value to i32'),
    ('trunc-nsw', 'trunc nsw i32 '+offset+' to i8', 'sext i8 %p1.value to i32'),
    ('zext-nneg', 'zext nneg i8 -1 to i32', 'sub i32 %p1.value, 255'),
    ('exact-division', 'udiv exact i32 '+offset+', 3', 'mul i32 %p1.value, 3'),
]:
    poison[name] = offset_expression(['%p1.value = '+expr, '%p1.offset = '+restore])
poison['icmp-samesign'] = offset_expression([
    '%p1.cmp = icmp samesign ult i32 '+offset+', -1',
    '%p1.bit = zext i1 %p1.cmp to i32',
    '%p1.zero = sub i32 %p1.bit, %p1.bit',
    '%p1.offset = add i32 '+offset+', %p1.zero'])
for op in ('lshr', 'ashr'):
    poison[op+'-exact'] = offset_expression([
        '%p1.odd = or i32 '+offset+', 1',
        '%p1.value = '+op+' exact i32 %p1.odd, 1',
        '%p1.offset = shl i32 %p1.value, 1'])
for flag in ('nuw', 'nsw'):
    poison['shl-'+flag] = offset_expression([
        '%p1.value = shl '+flag+' i32 '+offset+', 24',
        '%p1.offset = lshr i32 %p1.value, 24'])
poison['unknown-freeze-no-flags'] = offset_expression([
    '%p1.offset = freeze i32 '+offset], True)
poison['guard-dependent-cache'] = offset_expression([
    '%p1.choice = freeze i32 '+offset,
    '%p1.delta = sub i32 %p1.choice, '+offset,
    '%p1.offset = add i32 '+offset+', %p1.delta'], True)
# A prefix freeze whose operand depends on another guarded choice is not an
# independent definedness root for a new divergent freeze.
frozen = next(l for l in body.splitlines() if ' = freeze i32 %karg.' in l)
frozen_name = frozen.strip().split(' =')[0]
poison['guarded-choice-not-independent'] = offset_expression([
    '%p1.value = add i32 '+offset+', '+frozen_name,
    '%p1.choice = freeze i32 %p1.value',
    '%p1.offset = sub i32 %p1.choice, '+frozen_name], True)
# Preserve exactness requirements when scalar values supply the uniform path.
raw_field = frozen.split('freeze i32 ')[1]
prefix = '  %p1.prefix = add nuw i32 '+raw_field+', -1\n'+frozen.replace('freeze i32 '+raw_field, 'freeze i32 %p1.prefix')
poison['prefix-poison-choice'] = replace_function(once(body, frozen, prefix))
# A wrapped GEP index cannot acquire validity from a matching wrapped offset.
pointer_offset = re.search(r'ptr addrspace\(3\) (%[^,]+),', store)[1]
poison['gep-wrapped-index'] = replace_function(once(body, store,
    '  %p1.gep = getelementptr inbounds i8, ptr addrspace(3) '+pointer_offset+', i64 4294967296\n'+
    store.replace(pointer_offset, '%p1.gep', 1)))

for name, text in negatives.items():
    policy(name, text)
for level in (2, 3):
    for name, text in poison.items():
        policy('poison-o'+str(level)+'-'+name, text, level=level)
    # Preserve supported wrapping arithmetic and independently defined freezes.
    policy('safe-wrap-o'+str(level), offset_expression([
        '%p1.value = add i32 '+offset+', -1',
        '%p1.offset = add i32 %p1.value, 1']), True, level)
    tid = re.search(r'^  (%[^ ]+) = .*@llvm.amdgcn.workitem.id.x\(\)', body, re.M)[1]
    policy('safe-freeze-o'+str(level), offset_expression([
        '%p1.choice = freeze i32 '+tid,
        '%p1.delta = sub i32 %p1.choice, '+tid,
        '%p1.offset = add nuw nsw i32 '+offset+', %p1.delta']), True, level)
    policy('safe-wide-trunc-o'+str(level), offset_expression([
        '%p1.wide = zext nneg i32 '+offset+' to i64',
        '%p1.offset = trunc nuw nsw i64 %p1.wide to i32']), True, level)
    policy('safe-signed-o'+str(level), offset_expression([
        '%p1.negative = mul nsw i32 '+offset+', -1',
        '%p1.offset = sub nsw i32 0, %p1.negative']), True, level)
    policy('safe-exact-div-o'+str(level), offset_expression([
        '%p1.value = sdiv exact i32 '+offset+', 16',
        '%p1.offset = mul nuw nsw i32 %p1.value, 16']), True, level)
    policy('safe-exact-o'+str(level), offset_expression([
        '%p1.value = lshr exact i32 '+offset+', 4',
        '%p1.offset = shl nuw nsw i32 %p1.value, 4']), True, level)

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
        selected = decision(z.stderr)
        assert selected['ir_changed'] and selected['final_ir_resource_gate'] is True
        assert selected['final_allocation'] == selected['actual_residency'] == \
               selected['spill_freedom'] == 'unproved'
        bindir = Path(llc).parent if '/' in llc else Path()
        readobj = str(bindir/'llvm-readobj') if '/' in llc else 'llvm-readobj'
        objdump = str(bindir/'llvm-objdump') if '/' in llc else 'llvm-objdump'
        meta = run([readobj, '--notes', obj], f'metadata-o{level}-pm{pm}').stdout
        isa = run([objdump, '-d', '--disassemble-symbols='+symbol, obj],
                  f'isa-o{level}-pm{pm}').stdout
        key = f'o{level}-pm{pm}'
        machine_facts[key] = audit_machine(isa, meta)
        Path(stem+'.machine-facts.json').write_text(json.dumps(machine_facts, indent=2)+'\n')
print('Actual B1: shared choices, AS8 snapshots, geometry bypass, agreement,',
      len(negatives), 'rejections,', len(poison)*2,
      'poison rejections, and four CPU-only backend images passed')
