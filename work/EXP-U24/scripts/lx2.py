#!/usr/bin/env python3
import json, os, re, subprocess, shutil, collections
W='/srv/exp-u24'; L=W+'/linux.git'
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
trees={'v6.18':'v6.18','q64-1':'qk-v6.18.64-1','q66-2':'qk-v6.18.66-2','v6.18.67':'v6.18.67'}
os.makedirs(W+'/work/idx',exist_ok=True)
def g(args,env=None,inp=None):
    e=dict(os.environ); 
    if env: e.update(env)
    return subprocess.run(['git','-C',L]+args,capture_output=True,text=True,errors='replace',env=e,input=inp)
for k,t in trees.items():
    f=W+'/work/idx/'+k+'.idx'
    if os.path.exists(f): os.remove(f)
    r=g(['read-tree',t],env={'GIT_INDEX_FILE':f})
    assert r.returncode==0,(k,r.stderr)
def fresh(k):
    dst=W+'/work/idx/tmp.idx'; shutil.copy(W+'/work/idx/'+k+'.idx',dst); return dst
def gapply(idx,p,rev=False):
    a=['apply','--cached','--whitespace=nowarn']
    if rev: a.append('-R')
    return g(a+[p],env={'GIT_INDEX_FILE':idx}).returncode==0
def test(series,k):
    idx=fresh(k)
    if all(gapply(idx,p,True) for p in reversed(series)): return 'present'
    idx=fresh(k)
    if all(gapply(idx,p) for p in series): return 'absent'
    det=[]
    for p in series:
        r=gapply(fresh(k),p,True); f=gapply(fresh(k),p)
        det.append('R' if r else ('F' if f else '?'))
    if all(d=='R' for d in det): return 'present(each)'
    if all(d=='F' for d in det): return 'absent(each)'
    return 'unknown['+''.join(det)+']'
# subjects in stable history
subj=collections.defaultdict(list)
for ln in g(['log','--format=%H%x01%s','linux-6.18.y']).stdout.splitlines():
    h,s=ln.split('\x01',1); subj[s.strip()].append(h)
def subjects(path):
    t=open(path,errors='replace').read(); out=[]
    for m in re.finditer(r'^Subject: (.*(?:\n[ \t].*)*)',t,re.M):
        s=re.sub(r'\n[ \t]+',' ',m.group(1)).strip(); s=re.sub(r'^\[[^\]]*\]\s*','',s); out.append(s)
    return out
def first_tag(h):
    r=g(['describe','--contains','--match','v6.18*',h]).stdout.strip()
    return re.sub(r'[~^].*$','',r) if r else None
def in_base(h): return g(['merge-base','--is-ancestor',h,'v6.18']).returncode==0
out={}
for e in xs:
    n=int(e['xsa'])
    fl=[f for f in e.get('files',[]) if (f.get('project')=='Linux' or f.get('upstream')=='Linux' or 'linux' in f['name'].lower()) and 'classic' not in f['name'] and '2.6.18' not in f['name']]
    if not fl: continue
    paths=[W+'/xsa/files/'+f['name'] for f in fl]
    rec={'title':e['title'],'date':e['public_time'][:10],'files':[f['name'] for f in fl],'res':{},'subj':[]}
    for k in trees: rec['res'][k]=test(paths,k)
    for p in paths:
        for s in subjects(p):
            hs=subj.get(s,[])
            where=[]
            for h in hs[:3]:
                where.append('base(v6.18)' if in_base(h) else (first_tag(h) or 'untagged-tip'))
            rec['subj'].append((os.path.basename(p),s[:70],where))
    out[n]=rec
    print(n,rec['date'],' '.join('%s=%s'%(k,v) for k,v in rec['res'].items()),'|',e['title'][:55])
    for sj in rec['subj']:
        if sj[2] or n>=457: print('      ',sj)
json.dump(out,open(W+'/out/linux-xsa-patchtest.json','w'),indent=1)
print('DONE-LX2')
