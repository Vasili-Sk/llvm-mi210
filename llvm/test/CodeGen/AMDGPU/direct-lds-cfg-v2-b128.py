#!/usr/bin/env python3
"""Check complete CK b128 pair transactions and unchanged-module rejection."""
import json
from pathlib import Path
import re
import subprocess
import sys
source,stem,opt,llc=sys.argv[1:]
base=Path(source).read_text()
atomic='-amdgpu-direct-lds-cfg-v2-atomic'
override='-amdgpu-direct-lds-cfg-v2-allow-unknown-cost'

def run(cmd):
    p=subprocess.run(list(map(str,cmd)),capture_output=True,text=True,timeout=120)
    assert p.returncode==0,(cmd,p.stderr)
    return p

def decision(s):
    return json.loads(next(x.split(' ',1)[1] for x in s.splitlines() if x.startswith('AMDGPU-DIRECT-LDS-CFG-V2-B128 ')))

def module(s):
    return '\n'.join(x[2:] for x in s.split('\n...')[0].splitlines()[1:])+'\n'

def check(name,text,accepted=False):
    inp=Path(stem+'.'+name+'.ll');inp.write_text(text)
    for pm in (0,1):
        for gisel in (False,True):
            common=[llc,'-mtriple=amdgcn-amd-amdhsa','-mcpu=gfx90a','-O2','-verify-machineinstrs','-enable-new-pm='+str(pm)]
            if gisel:common+=['-global-isel=1','-global-isel-abort=1']
            objs=[]
            for i,flags in enumerate(([],[atomic],[override],[atomic,override])):
                obj=Path(stem+f'.{name}.{pm}.{gisel}.{i}.o')
                p=run([*common,*flags,'-filetype=obj',inp,'-o',obj]);objs.append(obj.read_bytes())
                if i==3:
                    d=decision(p.stderr);assert d['ir_changed']==accepted,(name,d)
                    if accepted:assert d['legal'],(name,d)
                    assert not d['automatic_eligible']
            assert objs[0]==objs[1]==objs[2],name
            assert (objs[0]!=objs[3])==accepted,name
        snaps=[]
        for on in (False,True):
            mir=Path(stem+f'.{name}.{pm}.{on}.mir')
            run([llc,'-mtriple=amdgcn-amd-amdhsa','-mcpu=gfx90a','-O2','-enable-new-pm='+str(pm),*([atomic,override] if on else []),'-stop-before=amdgpu-lower-kernel-arguments',inp,'-o',mir])
            snaps.append(module(mir.read_text()))
        if accepted:
            after=snaps[1]
            assert after.count('call void @llvm.amdgcn.global.load.lds.base(')==24
            assert not re.search(r'load <4 x i32>, ptr addrspace\(1\)',after)
            assert not re.search(r'store <4 x i32> .*ptr addrspace\(3\)',after)
            assert len(re.findall(r'load <4 x i32>, ptr addrspace\(3\)',after))==96
            assert after.count('call <16 x i32> @llvm.amdgcn.mfma.i32.32x32x8i8(')==256
            assert after.count('fence syncscope("workgroup")')==16
            assert after.count('call void @llvm.amdgcn.s.barrier()')==8
        else:assert snaps[0]==snaps[1],name+': partial module mutation'
        entry=Path(stem+f'.{name}.{pm}.entry.ll');entry.write_text(snaps[0])
        p=run([opt,'-mcpu=gfx90a',atomic,override,'-passes=amdgpu-cfg-v2-publication,verify,require<scalar-evolution>,require<aa>','-verify-each','-S',entry,'-o','-'])
        assert decision(p.stderr)['ir_changed']==accepted
        if not accepted:assert p.stdout==run([opt,'-mcpu=gfx90a','-passes=verify','-S',entry,'-o','-']).stdout
    print('PASS',name,flush=True)

check('real-geometry-pair',base,True)
check('missing-readonly',base.replace(' noundef readonly',' noundef',1))
check('missing-noalias',base.replace(' noalias','',1))
check('missing-resource',base.replace('"amdgpu-waves-per-eu"="2,2"',''))
reads=list(re.finditer(r'^  %[^ ]+ = load <4 x i32>, ptr addrspace\(3\) (%[^,]+),[^\n]+',base,re.M))
assert len(reads)==48
for i in (0,24,47):
    m=reads[i];ptr=m[1];new=f'%bad.reader.{i}'
    bad=base[:m.start()]+f'  {new} = getelementptr i8, ptr addrspace(3) {ptr}, i32 4\n'+m[0].replace(ptr+',',new+',')+base[m.end():]
    check('wrong-reader-'+str(i),bad)
stores=list(re.finditer(r'^  store <4 x i32> (%[^,]+), ptr addrspace\(3\) [^\n]+',base,re.M));assert len(stores)==24
tid=re.search(r'^  (%[^ ]+) = .*@llvm.amdgcn.workitem.id.x\(\)',base,re.M)[1]
for i in (0,12,23):
    line=stores[i][0]; value=stores[i][1]
    extra=base.replace('%numeric.coerce)', '%numeric.coerce, ptr addrspace(1) noalias writeonly %escape)')
    inserted=f'  %escape.addr = getelementptr <4 x i32>, ptr addrspace(1) %escape, i32 {tid}\n  store <4 x i32> {value}, ptr addrspace(1) %escape.addr, align 16'
    check('extra-payload-use-'+str(i),extra.replace(line,line+'\n'+inserted,1))
# A wrapped 32-bit shift is not a host 64-bit shift. It cannot reconstruct tid.
m=re.search(r'^  (%[^ ]+) = lshr i32 (%[^,]+), 2$',base,re.M);assert m
bad=base.replace(m[0],f'  %wrapped = shl i32 {m[2]}, 31\n'+f'  {m[1]} = lshr i32 %wrapped, 31',1)
check('wrapped-local-index',bad)
check('missing-final-release',base.replace('fence syncscope("workgroup") release','fence syncscope("workgroup") seq_cst',1))
print('PASS complete b128 pair matrix')
