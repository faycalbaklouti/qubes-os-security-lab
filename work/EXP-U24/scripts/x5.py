#!/usr/bin/env python3
import json, os, re, subprocess, collections, email, email.header
W='/srv/exp-u24'; T=W+'/work/xentree'
print('dl2 log:',repr(open(W+'/logs/dl2.log').read()[-400:]))
print('dl2 running:',subprocess.run('pgrep -af dl2.py | grep -v pgrep | wc -l',shell=True,capture_output=True,text=True).stdout.strip())
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
allf=[f['name'] for e in xs for f in e.get('files',[])]
have=[n for n in allf if os.path.exists(W+'/xsa/files/'+n) and os.path.getsize(W+'/xsa/files/'+n)>0]
print('files listed',len(allf),'unique',len(set(allf)),'on disk',len(set(have)))
G=['git','-C',W+'/xen.git']
subj=collections.defaultdict(list)
for ln in subprocess.run(G+['log','--format=%h%x01%cs%x01%s','RELEASE-4.19.6'],capture_output=True,text=True,errors='replace').stdout.splitlines():
    h,cs,s=ln.split('\x01',2); subj[s.strip()].append((h,cs))
def subjects(path):
    out=[]
    try: t=open(path,errors='replace').read()
    except Exception: return out
    for m in re.finditer(r'^Subject: (.*(?:\n[ \t].*)*)',t,re.M):
        s=re.sub(r'\n[ \t]+',' ',m.group(1)).strip()
        s=re.sub(r'^\[[^\]]*\]\s*','',s)
        out.append(s)
    return out
def ver(s):
    s=str(s)
    if 'unstable' in s: return (99,0)
    m=re.match(r'^(\d+)\.(\d+)',s); return (int(m.group(1)),int(m.group(2))) if m else None
def covers(vers,target=(4,19)):
    for r in vers or []:
        vs=[ver(x) for x in r]
        if any(v is None for v in vs): continue
        if (len(vs)==1 and vs[0]==target) or (len(vs)>1 and vs[0]<=target<=vs[-1]): return True
    return False
res={}
for e in xs:
    n=int(e['xsa'])
    if n<455: continue
    sel=[f['name'] for f in e.get('files',[]) if f.get('project')=='xen' and covers(f.get('versions'))]
    if not sel: continue
    tot=0; hit=0; miss=[]
    for s in sel:
        for sj in subjects(W+'/xsa/files/'+s):
            tot+=1
            if sj in subj: hit+=1
            else: miss.append((s,sj))
    res[n]=(len(sel),tot,hit,miss)
    if n in (455,462,467,469,471,492,500,524) or (hit!=tot):
        print(n,'sel files',len(sel),'subjects',tot,'found in RELEASE-4.19.6 history',hit,'missing',miss[:6])
json.dump({str(k):v for k,v in res.items()},open(W+'/out/xen-subjectmatch.json','w'))
# XSA-524 content: apply upstream commits onto base and compare with Qubes trees
def run(cmd,cwd=T,inp=None): return subprocess.run(cmd,cwd=cwd,capture_output=True,text=True,errors='replace',input=inp)
run(['git','checkout','-q','-f','base']); run(['git','clean','-fdqx'])
ok=True
for c in ('db213afe22','392c0df218'):
    patch=subprocess.run(G+['format-patch','-1','--stdout',c],capture_output=True,text=True).stdout
    r=run(['git','apply','--whitespace=nowarn'],inp=patch); ok=ok and r.returncode==0
files=run(['git','diff','--name-only']).stdout.split()
print('XSA-524 upstream commits applied on base:',ok,'files',files)
for t in ('q-v4.19.6-5','q-v4.19.6-7'):
    d=run(['git','diff','--stat',t,'--']+files).stdout.strip()
    print('   working tree (base+upstream 524 commits) vs',t,'on those files:', 'IDENTICAL' if not d else d)
run(['git','checkout','-q','-f','base']); run(['git','clean','-fdqx'])
print('DONE-X5')
