#!/usr/bin/env python3
import json, os, re, subprocess, collections
W='/srv/exp-u24'
os.makedirs(W+'/out',exist_ok=True)
xs=json.load(open(W+'/xsa/xsa.json'))[0]['xsas']
SEC=['ISSUE DESCRIPTION','IMPACT','VULNERABLE SYSTEMS','MITIGATION','CREDITS','RESOLUTION','NOTE REGARDING LACK OF EMBARGO','DEPLOYMENT DURING EMBARGO','UPDATES IN VERSION','NOTE ON SUPPORT STATUS','NOTE CONCERNING','ANALYSIS','NOTE']
adv={}
for e in xs:
    n=int(e['xsa'])
    p=W+'/xsa/adv/advisory-%d.txt'%n
    if not os.path.exists(p): continue
    t=open(p,errors='replace').read()
    secs={}
    cur=None
    for ln in t.splitlines():
        m=re.match(r'^([A-Z][A-Z0-9 /\-\(\)]{3,})\s*$',ln)
        if m and re.search(r'[A-Z]{4}',ln) and not ln.startswith('-----'):
            cur=m.group(1).strip(); secs.setdefault(cur,[]); continue
        if ln.startswith('=====') or ln.startswith('-----'): continue
        if cur: secs[cur].append(ln)
    adv[n]={k:'\n'.join(v).strip() for k,v in secs.items()}
json.dump(adv,open(W+'/out/adv-sections.json','w'),indent=0)
print('advisories parsed',len(adv))
hist=collections.Counter()
for n,s in adv.items(): hist.update(s.keys())
print(hist.most_common(25))

# commit map
G=['git','-C',W+'/xen.git']
def log(rng):
    out=subprocess.run(G+['log','--format=%H%x01%cs%x01%s%x01%b%x02',rng],capture_output=True,text=True,errors='replace').stdout
    res=[]
    for rec in out.split('\x02'):
        rec=rec.strip('\n')
        if not rec: continue
        parts=rec.split('\x01')
        if len(parts)<4: continue
        res.append(parts)
    return res
strong=re.compile(r'(?:This is|This is part of|part of|is)\s+(?:CVE-[0-9-]+\s*/\s*)?XSA-?\s?(\d+)',re.I)
anyx=re.compile(r'XSA[- ]?(\d+)',re.I)
def build(rng):
    m=collections.defaultdict(list)
    for h,cs,s,b in log(rng):
        txt=s+'\n'+b
        st=set(int(x) for x in strong.findall(txt))
        # subject mention counts strong
        st|=set(int(x) for x in anyx.findall(s))
        # lines like "XSA-123" or "CVE-xxxx / XSA-123" alone
        for ln in b.splitlines():
            l=ln.strip()
            mm=re.match(r'^(?:This is\s+)?(?:(?:CVE-[0-9-]+[ ,/&and]*)+)?XSA-?\s?(\d+)(?:\s*/\s*CVE-[0-9-]+)?\.?$',l,re.I)
            if mm: st.add(int(mm.group(1)))
        wk=set(int(x) for x in anyx.findall(txt))-st
        for n in st: m[n].append((h[:12],cs,s,'strong'))
        for n in wk: m[n].append((h[:12],cs,s,'weak'))
    return m
maps={}
maps['base']=build('RELEASE-4.19.6')
maps['post']=build('RELEASE-4.19.6..stable-4.19')
maps['master']=build('master')
maps['r4190']=build('RELEASE-4.19.0')
json.dump({k:{str(n):v for n,v in m.items()} for k,m in maps.items()},open(W+'/out/xsa-commits.json','w'))
for k,m in maps.items():
    print(k,'xsas with strong:',len([n for n,v in m.items() if any(x[3]=='strong' for x in v)]),'weak-only:',len([n for n,v in m.items() if not any(x[3]=='strong' for x in v)]))
print('== post-release map')
for n in sorted(maps['post']):
    for c in maps['post'][n]: print(n,c)
# coverage by XSA number for base (strong)
have=set(n for n,v in maps['base'].items() if any(x[3]=='strong' for x in v))
allx=[int(e['xsa']) for e in xs if 'title' in e]
miss=[n for n in allx if n not in have]
print('titled XSAs',len(allx),'with strong commit in RELEASE-4.19.6 ancestry',len([n for n in allx if n in have]),'without',len(miss))
print('without:',miss)
