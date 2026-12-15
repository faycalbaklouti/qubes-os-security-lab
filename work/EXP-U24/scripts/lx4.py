#!/usr/bin/env python3
import json, os, re, subprocess, collections, sys
W='/srv/exp-u24'; L=W+'/linux.git'; M=W+'/linux-commits.git'
def g(repo,args,inp=None):
    return subprocess.run(['git','-C',repo]+args,capture_output=True,text=True,errors='replace',input=inp)
def P(*a):
    print(*a); sys.stdout.flush()
if not os.path.exists(M+'/objects/info/commit-graph') and not os.path.isdir(M+'/objects/info/commit-graphs'):
    r=g(M,['commit-graph','write','--reachable']); P('commit-graph rc',r.returncode,r.stderr[-200:])
P('mainline head:',g(M,['log','-1','--format=%h %cs %s','master']).stdout.strip())
subj=collections.defaultdict(list)
for ln in g(M,['log','--format=%H%x01%s','master']).stdout.splitlines():
    h,s=ln.split('\x01',1); subj[s.strip()].append(h)
P('mainline subjects',len(subj))
def subjects(path):
    try: t=open(path,errors='replace').read()
    except Exception: return []
    out=[]
    for m in re.finditer(r'^Subject: (.*(?:\n[ \t].*)*)',t,re.M):
        s=re.sub(r'\n[ \t]+',' ',m.group(1)).strip(); s=re.sub(r'^\[[^\]]*\]\s*','',s); out.append(s)
    return out
def anc(h,ref='v6.18'): return g(M,['merge-base','--is-ancestor',h,ref]).returncode==0
def namerev(hs):
    if not hs: return {}
    out=g(M,['name-rev','--tags','--refs=v[0-9]*','--name-only','--stdin'],inp='\n'.join(hs)+'\n').stdout.split('\n')
    res={}
    for h,o in zip(hs,out):
        res[h]=re.sub(r'[~^].*$','',o.strip())
    return res
pt=json.load(open(W+'/out/linux-xsa-patchtest.json'))
cand=[]; per={}
for n,rec in sorted(pt.items(),key=lambda kv:int(kv[0])):
    rows=[]
    for fn in rec['files']:
        for s in subjects(W+'/xsa/files/'+fn):
            hs=subj.get(s,[])[:2]
            rows.append((fn,s,hs)); cand+=hs
    per[int(n)]=rows
nr=namerev(sorted(set(cand)))
res={}
for n,rows in per.items():
    out=[]
    for fn,s,hs in rows:
        out.append((fn,s[:70],[(h[:12],nr.get(h,''),'in-v6.18' if anc(h) else 'after-v6.18') for h in hs]))
    res[n]=out
    tot=len(out); found=sum(1 for r in out if r[2]); inb=sum(1 for r in out if r[2] and all(x[2]=='in-v6.18' for x in r[2]))
    P('XSA-%d files=%d subjects=%d found-in-mainline=%d in-v6.18-base=%d content(v6.18)=%s'%(n,len(pt[str(n)]['files']),tot,found,inb,pt[str(n)]['res']['v6.18']))
    for r in out:
        if not r[2] or any(x[2]!='in-v6.18' for x in r[2]): P('      ',r)
json.dump(res,open(W+'/out/linux-xsa-mainline.json','w'),indent=1)
paths=['drivers/xen','drivers/net/xen-netback','drivers/net/xen-netfront.c','drivers/block/xen-blkback','drivers/block/xen-blkfront.c','arch/x86/xen','include/xen','arch/x86/include/asm/xen','drivers/pci/xen-pcifront.c','arch/x86/pci/xen.c','net/9p/trans_xen.c','drivers/scsi/xen-scsifront.c','drivers/tty/hvc/hvc_xen.c','drivers/usb/host/xen-hcd.c','drivers/video/fbdev/xen-fbfront.c','drivers/input/misc/xen-kbdfront.c','drivers/char/tpm/xen-tpmfront.c','sound/xen','drivers/gpu/drm/xen','include/uapi/xen']
out={}
for a,b in (('v6.18','v6.18.64'),('v6.18.64','v6.18.66'),('v6.18.66','v6.18.67')):
    r=g(L,['log','--no-merges','--format=%h%x01%cs%x01%s','%s..%s'%(a,b),'--']+paths).stdout.splitlines()
    out['%s..%s'%(a,b)]=[x.split('\x01') for x in r]
    P('== stable xen-path commits %s..%s: %d'%(a,b,len(r)))
    if a!='v6.18':
        for x in r: P('    ',x.replace('\x01',' '))
json.dump(out,open(W+'/out/linux-stable-xen-commits.json','w'),indent=1)
ups=set()
for m in re.finditer(r'(?:commit ([0-9a-f]{40}) upstream|\[ Upstream commit ([0-9a-f]{40}) \])',g(L,['log','--format=%b','v6.18..linux-6.18.y']).stdout):
    ups.add(m.group(1) or m.group(2))
P('upstream refs in 6.18.y:',len(ups))
stable_subj=set(g(L,['log','--format=%s','v6.18..linux-6.18.y']).stdout.splitlines())
ml=g(M,['log','--no-merges','--format=%H%x01%cs%x01%s%x01%b%x02','v6.18..master','--']+paths).stdout
nb=[]; tot=0; back=0
for rec in ml.split('\x02'):
    rec=rec.strip('\n')
    if not rec: continue
    h,cs,s,b=rec.split('\x01',3); tot+=1
    if h in ups or s in stable_subj: back+=1; continue
    fixes=re.findall(r'^Fixes: ([0-9a-f]{8,40})',b,re.M)
    stable=bool(re.search(r'^Cc:.*stable@',b,re.M|re.I))
    if not fixes and not stable: continue
    inbase=[]
    for f in fixes:
        full=g(M,['rev-parse','--verify','-q',f+'^{commit}']).stdout.strip()
        inbase.append(bool(full) and anc(full))
    nb.append([h,cs,s,fixes,inbase,stable])
nr2=namerev([x[0] for x in nb])
P('== mainline xen-path commits v6.18..master: %d; backported to 6.18.y: %d; with Fixes:/Cc:stable and NO 6.18.y backport: %d'%(tot,back,len(nb)))
for x in nb:
    rel='bug-in-6.18-base' if (any(x[4]) or (not x[3] and x[5])) else 'bug-introduced-after-6.18'
    x.append(nr2.get(x[0],'')); x.append(rel)
    P('    ',x[0][:12],x[1],x[6],rel,'| stable-cc' if x[5] else '|',x[2][:90])
json.dump(nb,open(W+'/out/linux-mainline-xen-nobackport.json','w'),indent=1)
P('DONE-LX4')
