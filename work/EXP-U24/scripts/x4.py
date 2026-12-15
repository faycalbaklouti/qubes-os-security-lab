#!/usr/bin/env python3
import json, os, re, subprocess, collections
W='/srv/exp-u24'
print(open(W+'/logs/dl2.log').read().strip()[-300:])
G=['git','-C',W+'/xen.git']
def pids_for_range(rng):
    p1=subprocess.Popen(G+['log','-p','--no-merges','--format=commit %H',rng],stdout=subprocess.PIPE)
    p2=subprocess.run(['git','patch-id','--stable'],stdin=p1.stdout,capture_output=True,text=True)
    m=collections.defaultdict(list)
    for ln in p2.stdout.splitlines():
        pid,c=ln.split()
        m[pid].append(c[:12])
    return m
base=pids_for_range('RELEASE-4.19.6')
post=pids_for_range('RELEASE-4.19.6..stable-4.19')
print('patch-ids: base',len(base),'post',len(post))
def file_pids(path):
    try:
        data=open(path,'rb').read()
    except Exception as ex:
        return None
    r=subprocess.run(['git','patch-id','--stable'],input=data,capture_output=True)
    return [ln.split()[0] for ln in r.stdout.decode().splitlines() if ln.strip()]
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
res={}
for e in xs:
    n=int(e['xsa'])
    fl=e.get('files',[])
    rec={'files':len(fl),'matched_base':[],'matched_post':[],'nopid':0,'missing':0}
    for f in fl:
        p=W+'/xsa/files/'+f['name']
        ids=file_pids(p)
        if ids is None: rec['missing']+=1; continue
        if not ids: rec['nopid']+=1; continue
        hit_b=[c for i in ids for c in base.get(i,[])]
        hit_p=[c for i in ids for c in post.get(i,[])]
        if hit_b: rec['matched_base'].append((f['name'],hit_b[:3]))
        if hit_p: rec['matched_post'].append((f['name'],hit_p[:3]))
    res[n]=rec
json.dump(res,open(W+'/out/xsa-patchid.json','w'))
tot=sum(1 for n,r in res.items() if r['files'])
mb=sum(1 for n,r in res.items() if r['matched_base'])
print('XSAs with files',tot,'with >=1 patch-id match in RELEASE-4.19.6 ancestry',mb)
cm=json.load(open(W+'/out/xsa-commits.json'))['base']
def strong(n): return [c for c in cm.get(str(n),[]) if c[3]=='strong']
both=sum(1 for n,r in res.items() if r['matched_base'] and strong(n))
only_pid=[n for n,r in res.items() if r['matched_base'] and not strong(n)]
only_tag=[n for n,r in res.items() if not r['matched_base'] and strong(n)]
print('tag+pid',both,'pid-only',only_pid,'tag-only count',len(only_tag))
print('tag-only:',only_tag)
print('== mixed ones')
for n in (455,462,467,469,471,492,524):
    r=res[n]; print(n,'files',r['files'],'matched_base',len(r['matched_base']),[m[0] for m in r['matched_base']][:25],'post',r['matched_post'][:4],'tagged commits',[(c[0],c[2][:50]) for c in strong(n)][:25])
print('== Qubes queue security patches vs upstream')
Q=W+'/qubes-vmm-xen'
for tag in ('v4.19.6-7',):
    for p in subprocess.run(['git','-C',Q,'ls-tree','--name-only',tag],capture_output=True,text=True).stdout.split():
        if not re.match(r'^05\d\d-',p): continue
        data=subprocess.run(['git','-C',Q,'show',tag+':'+p],capture_output=True).stdout
        ids=[ln.split()[0] for ln in subprocess.run(['git','patch-id','--stable'],input=data,capture_output=True).stdout.decode().splitlines()]
        up=[c for i in ids for c in post.get(i,[])]
        # match xenbits files
        xf=[]
        for e in xs:
            if int(e['xsa'])<509: continue
            for f in e.get('files',[]):
                fi=file_pids(W+'/xsa/files/'+f['name'])
                if fi and set(fi)&set(ids): xf.append(f['name'])
        print('  %-70s upstream-stable-4.19=%s xenbits=%s'%(p,up,xf))
print('DONE-X4')
