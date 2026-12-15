#!/usr/bin/env python3
import json, os, re, subprocess, glob, collections
W='/srv/exp-u24'; L=W+'/linux.git'; M=W+'/linux-commits.git'
def g(repo,args):
    return subprocess.run(['git','-C',repo]+args,capture_output=True,text=True,errors='replace').stdout
def vkey(v):
    m=re.match(r'^(\d+)\.(\d+)(?:\.(\d+))?(?:-rc(\d+))?$',v)
    if not m: return None
    a,b,c,rc=m.groups()
    return (int(a),int(b),int(c or 0), int(rc) if rc else 999)
xenre=re.compile(r'xen',re.I)
def is_xen_file(f):
    if f.startswith('tools/') or f.startswith('Documentation/'): return False
    if f.startswith('arch/x86/kvm/'): return False
    if f.startswith('arch/arm') or f.startswith('arch/riscv') or f.startswith('arch/loongarch'): return False
    return bool(xenre.search(f))
rows=[]
nfiles=0
for f in glob.glob(W+'/vulns/cve/published/*/*.json'):
    nfiles+=1
    try: d=json.load(open(f))
    except Exception: continue
    c=d['containers']['cna']
    files=set()
    for a in c.get('affected',[]):
        for pf in a.get('programFiles',[]) or []: files.add(pf)
    xf=[x for x in files if is_xen_file(x)]
    title=c.get('title','')
    if not xf and not re.search(r'\bxen\b|xen[-_/]|xenbus|netback|blkback|pciback|netfront|blkfront|gntdev|privcmd|evtchn',title,re.I): continue
    aff_from=None; fix618=None; fixmain=None; others={}
    for a in c.get('affected',[]):
        for v in a.get('versions',[]):
            if v.get('versionType')=='git': continue
            if v.get('status')=='affected' and 'lessThan' not in v and 'lessThanOrEqual' not in v: aff_from=v.get('version')
            if v.get('status')=='unaffected':
                lte=v.get('lessThanOrEqual')
                if lte=='6.18.*': fix618=v.get('version')
                elif lte=='*': fixmain=v.get('version')
                elif lte: others[lte]=v.get('version')
    rows.append(dict(cve=d['cveMetadata']['cveId'],title=title,files=sorted(files),xen_files=xf,aff_from=aff_from,fix618=fix618,fixmain=fixmain,others=others))
print('CVE json files scanned',nfiles,'xen-related',len(rows))
K18=vkey('6.18')
def classify(r):
    fm=vkey(r['fixmain']) if r['fixmain'] else None
    af=vkey(r['aff_from']) if r['aff_from'] else None
    if r['fix618']:
        n=vkey(r['fix618'])[2]
        return 'fixed-in-6.18.%d'%n, n
    if fm and fm<=vkey('6.18'): return 'fixed-before-6.18-base',None
    if af and af>vkey('6.18'): return 'introduced-after-6.18 (not affected)',None
    if fm and fm>vkey('6.18'): return 'NO-6.18.y-FIX (mainline fix %s)'%r['fixmain'],None
    return 'unclear',None
cnt=collections.Counter()
table=[]
for r in sorted(rows,key=lambda r:(vkey(r['fix618']) if r['fix618'] else (0,0,0,0), r['cve'])):
    st,n=classify(r); r['status']=st
    if n is None: bucket=st.split(' ')[0]
    elif n<=64: bucket='in-current(<=6.18.64)'
    elif n<=66: bucket='in-testing-only(6.18.65-66)'
    else: bucket='newer-than-shipped(>=6.18.67)'
    r['bucket']=bucket; cnt[bucket]+=1; table.append(r)
print(cnt)
json.dump(table,open(W+'/out/linux-xen-cves.json','w'),indent=1)
print('== CVEs fixed on the 6.18.y line or without a 6.18.y fix')
for r in table:
    if r['bucket'] in ('fixed-before-6.18-base','introduced-after-6.18'): continue
    print('%-17s %-34s aff_from=%-8s main=%-9s | %s | %s'%(r['cve'],r['status'],r['aff_from'],r['fixmain'],r['title'][:70],','.join(r['xen_files'])[:60]))
