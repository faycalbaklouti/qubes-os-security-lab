#!/usr/bin/env python3
import json, os, re, subprocess, sys
W='/srv/exp-u24'; T=W+'/work/xentree'
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
def ver(s):
    if s is None: return None
    s=str(s)
    if 'unstable' in s: return (99,0)
    m=re.match(r'^(\d+)\.(\d+)',s)
    return (int(m.group(1)),int(m.group(2))) if m else None
def covers(vers,target=(4,19)):
    for r in vers or []:
        vs=[ver(x) for x in r]
        if any(v is None for v in vs): continue
        if len(vs)==1:
            if vs[0]==target: return True
        else:
            if vs[0]<=target<=vs[-1]: return True
    return False
def run(cmd,inp=None):
    return subprocess.run(cmd,cwd=T,capture_output=True,text=True,errors='replace',input=inp)
def reset(tree):
    run(['git','checkout','-q','-f',tree]); run(['git','clean','-fdqx'])
def gapply(p,rev=False,check=False):
    c=['git','apply','--whitespace=nowarn']
    if rev: c.append('-R')
    if check: c.append('--check')
    return run(c+[p]).returncode==0
def papply(p,rev=False):
    c=['patch','-p1','-s','-f','--fuzz=2','--no-backup-if-mismatch','-i',p]
    if rev: c.insert(1,'-R')
    return run(c).returncode==0
def test(series,tree):
    reset(tree)
    if all(gapply(p,rev=True) for p in reversed(series)): return 'present-exact',None
    reset(tree)
    if all(papply(p,rev=True) for p in reversed(series)): return 'present-fuzzy',None
    reset(tree)
    if all(gapply(p) for p in series): return 'absent-clean',None
    reset(tree)
    if all(papply(p) for p in series): return 'absent-fuzzy',None
    # per patch detail on pristine tree state
    det=[]
    for p in series:
        reset(tree)
        f=gapply(p,check=True); r=gapply(p,rev=True,check=True)
        det.append((os.path.basename(p),'fwd-ok' if f else 'fwd-fail','rev-ok' if r else 'rev-fail'))
    return 'mixed',det
trees=['base','q-v4.19.6-5','q-v4.19.6-7']
out={}
for e in xs:
    n=int(e['xsa'])
    if n<455 or 'title' not in e: continue
    files=[f for f in e.get('files',[]) if f.get('project')=='xen']
    sel=[f['name'] for f in files if covers(f.get('versions'))]
    rec={'title':e['title'],'date':e['public_time'][:10],'xen_files':len(files),'sel':sel,'res':{}}
    if sel:
        paths=[W+'/xsa/files/'+s for s in sel]
        for t in trees:
            st,det=test(paths,t)
            rec['res'][t]=st
            if det: rec.setdefault('detail',{})[t]=det
    out[n]=rec
    print(n,rec['date'],'| sel=%d/%d'%(len(sel),len(files)),'|',' '.join('%s=%s'%(t.replace('q-v4.19.6-','q'),rec['res'].get(t,'-')) for t in trees),'|',e['title'][:60])
    if 'detail' in rec:
        for t,d in rec['detail'].items(): print('     ',t,d)
reset('base')
json.dump(out,open(W+'/out/xen-patchtest.json','w'),indent=1)
print('DONE-X3')
