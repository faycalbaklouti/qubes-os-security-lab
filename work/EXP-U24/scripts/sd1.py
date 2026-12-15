#!/usr/bin/env python3
import json, os, re, subprocess, shutil, sys, collections
W='/srv/exp-u24'; L=W+'/linux.git'; Q=W+'/qubes-vmm-xen-stubdom-linux'
def g(args,env=None,inp=None,repo=L):
    e=dict(os.environ)
    if env: e.update(env)
    return subprocess.run(['git','-C',repo]+args,capture_output=True,text=True,errors='replace',env=e,input=inp)
print(open(W+'/logs/bgG.log').read())
# stubdom tree index: v6.6.44 + series patches
idx0=W+'/work/idx/stub.idx'
if os.path.exists(idx0): os.remove(idx0)
assert g(['read-tree','v6.6.44'],env={'GIT_INDEX_FILE':idx0}).returncode==0
series=[l.strip() for l in g(['show','v4.3.4:linux/patches/series'],repo=Q).stdout.splitlines() if l.strip() and not l.startswith('#')]
for p in series:
    data=g(['show','v4.3.4:linux/patches/'+p],repo=Q).stdout
    r=g(['apply','--cached','--whitespace=nowarn'],env={'GIT_INDEX_FILE':idx0},inp=data)
    print('stubdom patch',p,'applied' if r.returncode==0 else 'FAILED '+r.stderr[:200])
def fresh():
    dst=W+'/work/idx/tmp2.idx'; shutil.copy(idx0,dst); return dst
def gapply(idx,p,rev=False):
    a=['apply','--cached','--whitespace=nowarn']
    if rev: a.append('-R')
    return g(a+[p],env={'GIT_INDEX_FILE':idx}).returncode==0
def test(paths):
    idx=fresh()
    if all(gapply(idx,p,True) for p in reversed(paths)): return 'present'
    idx=fresh()
    if all(gapply(idx,p) for p in paths): return 'absent (patch applies cleanly)'
    det=[]
    for p in paths:
        det.append('R' if gapply(fresh(),p,True) else ('F' if gapply(fresh(),p) else '?'))
    return 'unknown['+''.join(det)+']'
xs={int(e['xsa']):e for e in json.load(open(W+'/xsa/xsa.json'))[0]['xsas']}
print('== XSA patches vs stubdom kernel tree (v6.6.44 + %d Qubes patches)'%len(series))
for n in (457,465,466,482,485,487,522,526,527,528,531,532,544,545,546,547):
    fl=[W+'/xsa/files/'+f['name'] for f in xs[n].get('files',[]) if (f.get('project')=='Linux' or f.get('upstream')=='Linux' or 'linux' in f['name'].lower())]
    per=[(os.path.basename(p), test([p])) for p in fl]
    print(' XSA-%d %s | %s'%(n, xs[n]['title'][:62], '; '.join('%s=%s'%x for x in per)))
# stable 6.6.y: which release fixed (by subject) 
subj=collections.defaultdict(list)
for ln in g(['log','--format=%H%x01%s','v6.6.44..linux-6.6.y']).stdout.splitlines():
    h,s=ln.split('\x01',1); subj[s.strip()].append(h)
def first_tag(h):
    r=g(['describe','--contains','--match','v6.6.*',h]).stdout.strip()
    return re.sub(r'[~^].*$','',r) if r else 'untagged'
def subjects(path):
    t=open(path,errors='replace').read(); out=[]
    for m in re.finditer(r'^Subject: (.*(?:\n[ \t].*)*)',t,re.M):
        s=re.sub(r'\n[ \t]+',' ',m.group(1)).strip(); s=re.sub(r'^\[[^\]]*\]\s*','',s); out.append(s)
    return out
print('== 6.6.y release carrying each fix (by subject)')
for n in (465,466,482,485,487,522,526,527,528,532,544,545,546,547):
    for f in xs[n].get('files',[]):
        if not ('linux' in f['name'].lower() or f.get('project')=='Linux'): continue
        for s in subjects(W+'/xsa/files/'+f['name']):
            hs=subj.get(s,[])
            print(' XSA-%d %-22s %-66s %s'%(n,os.path.basename(f['name']),s[:66],[first_tag(h) for h in hs[:2]] or 'NOT in 6.6.y'))
tip=g(['log','-1','--format=%h %cs %s','linux-6.6.y']).stdout.strip()
tot=g(['rev-list','--count','--no-merges','v6.6.44..linux-6.6.y']).stdout.strip()
print('== linux-6.6.y tip:',tip,'| commits after v6.6.44:',tot)
groups={'xen frontends/core (drivers/xen, arch/x86/xen, netfront, blkfront, pcifront, hvc_xen, include/xen)':['drivers/xen','arch/x86/xen','drivers/net/xen-netfront.c','drivers/block/xen-blkfront.c','drivers/pci/xen-pcifront.c','drivers/tty/hvc/hvc_xen.c','include/xen','arch/x86/include/asm/xen'],
        'net/bridge':['net/bridge'],'drivers/net/tun.c + tap':['drivers/net/tun.c','drivers/net/tap.c'],'net/core':['net/core'],'net/ipv4 (udhcpd path)':['net/ipv4'],'net/packet':['net/packet']}
res={}
for k,paths in groups.items():
    r=g(['log','--no-merges','--format=%h%x01%cs%x01%s','v6.6.44..linux-6.6.y','--']+paths).stdout.splitlines()
    res[k]=[x.split('\x01') for x in r]
    print('  %-90s %d commits'%(k,len(r)))
print('== xen-path commits missing from the stubdom kernel (v6.6.44..linux-6.6.y)')
for h,cs,s in res[list(groups)[0]]:
    print('   ',h,cs,first_tag(h),s[:100])
json.dump(res,open(W+'/out/stubdom-missing-commits.json','w'),indent=1)
# CVEs with 6.6.y fix > 6.6.44 in xen paths
cves=json.load(open(W+'/out/linux-xen-cves.json'))
print('== Xen-path CVEs fixed on the 6.6.y line after 6.6.44 (kernel CNA data)')
rows=[]
for r in cves:
    v=r['others'].get('6.6.*')
    if not v: continue
    m=re.match(r'^6\.6\.(\d+)$',v)
    if m and int(m.group(1))>44: rows.append((int(m.group(1)),r['cve'],r['title'],','.join(r['xen_files'])))
for x in sorted(rows): print('    6.6.%-4d %-16s %s | %s'%(x[0],x[1],x[2][:72],x[3][:60]))
json.dump(sorted(rows),open(W+'/out/stubdom-missing-cves.json','w'),indent=1)
print('DONE-SD1')
