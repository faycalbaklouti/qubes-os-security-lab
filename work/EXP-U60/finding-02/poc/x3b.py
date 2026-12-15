#!/usr/bin/env python3
import json, os, re, subprocess
W='/srv/lanes/EXP-U60/tmp/work'; T=W+'/xentree'; XS='/srv/lanes/EXP-U60/tmp/xsa'
xs={int(e['xsa']):e for e in json.load(open(XS+'/xsa.json'))[0]['xsas']}
def ver(s):
    s=str(s)
    if 'unstable' in s: return (99,0)
    m=re.match(r'^(\d+)\.(\d+)',s)
    return (int(m.group(1)),int(m.group(2))) if m else None
def covers(vers,target):
    for r in vers or []:
        vs=[ver(x) for x in r]
        if any(v is None for v in vs): continue
        if len(vs)==1 and vs[0]==target: return True
        if len(vs)>1 and vs[0]<=target<=vs[-1]: return True
    return False
def run(cmd): return subprocess.run(cmd,cwd=T,capture_output=True,text=True,errors='replace')
def reset(tree): run(['git','checkout','-q','-f',tree]); run(['git','clean','-fdqx'])
def gapply(p,rev=False,check=False):
    c=['git','apply','--whitespace=nowarn']+(['-R'] if rev else [])+(['--check'] if check else [])
    return run(c+[p]).returncode==0
def papply(p,rev=False):
    c=['patch','-p1','-s','-f','--fuzz=2','--no-backup-if-mismatch','-i',p]
    if rev: c.insert(1,'-R')
    return run(c).returncode==0
def test(series,tree):
    reset(tree)
    if all(gapply(p,rev=True) for p in reversed(series)): return 'present-exact'
    reset(tree)
    if all(papply(p,rev=True) for p in reversed(series)): return 'present-fuzzy'
    reset(tree)
    if all(gapply(p) for p in series): return 'absent-clean'
    reset(tree)
    if all(papply(p) for p in series): return 'absent-fuzzy'
    det=[]
    for p in series:
        reset(tree); det.append('%s:%s/%s'%(os.path.basename(p),'fwd-ok' if gapply(p,check=True) else 'fwd-fail','rev-ok' if gapply(p,rev=True,check=True) else 'rev-fail'))
    return 'mixed['+' '.join(det)+']'
targets={'R4.3 (Xen 4.19)':((4,19),['base-4.19.6','q-release4.3']),'R4.4 (Xen 4.22)':((4,22),['base-4.22.0','q-main'])}
out={}
for n in (533,534,536,537,538,539,540,541):
    e=xs[n]; files=[f for f in e.get('files',[]) if f.get('project')=='xen']
    for rel,(tv,trees) in targets.items():
        sel=[f['name'] for f in files if covers(f.get('versions'),tv)]
        res={}
        for t in trees:
            if sel: res[t]=test([XS+'/files/'+s for s in sel],t)
            else:
                info=[]
                for f in files:
                    st=test([XS+'/files/'+f['name']],t); info.append(f['name']+'='+st)
                res[t]='no-patch-for-this-version (info: '+'; '.join(info)+')'
        out.setdefault(n,{})[rel]={'selected':sel,'result':res}
        print('XSA-%d %-16s sel=%-22s %s'%(n,rel,','.join(sel) or '-',' | '.join('%s=%s'%(k,v) for k,v in res.items())))
reset('q-release4.3')
json.dump(out,open('/srv/lanes/EXP-U60/tmp/out/xen-patchtest.json','w'),indent=1)
print('DONE-X3B')
