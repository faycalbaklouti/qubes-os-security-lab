
import os, re, json, subprocess, glob, sys
BT = chr(96)
R='/srv/qubes-lab/runs/completion-20261212'
TRK='/srv/qubes-lab/tracker'
out_path = sys.argv[1]
ls = subprocess.run(['git','-C',TRK,'ls-tree','-r','--name-only','origin/main','proofs/'],capture_output=True,text=True).stdout.splitlines()
tracker = {}
for p in ls:
    parts = p.split('/',2)
    if len(parts)==3:
        tracker.setdefault(parts[1], set()).add(parts[2])
LINK = re.compile(r'\]\(([^)\s]+)\)')
GATE_BT = re.compile(BT + r'((?:logs|traces|screenshots|raw|captures|video)/[^' + BT + r'\s]+)' + BT)
ANY_BT = re.compile(BT + r'([^' + BT + r'\s]+)' + BT)
EXT = r'(?:log|png|txt|webm|cast|pcap|pcapng|json|sh|py|patch|diff|out|xml|html|csv|md|jsonl|tsv|conf|svg|webp|jpg|mp4|tar|gz|err|trace|dump|bin|c|h|spec|yaml|yml|ndjson)'
def gate_refs(text):
    refs=set()
    for m in LINK.finditer(text):
        t = m.group(1).split('#',1)[0]
        if t and not re.match(r'[a-z][a-z0-9+.-]*:', t) and not t.startswith(('/','../')):
            refs.add(t)
    for m in GATE_BT.finditer(text):
        refs.add(m.group(1).rstrip('.,;:'))
    return refs
def broad_refs(text):
    refs=set()
    for m in ANY_BT.finditer(text):
        t = m.group(1).rstrip('.,;:')
        if re.fullmatch(r'[A-Za-z0-9_.+/-]+\.' + EXT, t) and not t.startswith(('/','../')) and '://' not in t:
            refs.add(t)
    return refs | gate_refs(text)
def missing(refs, have):
    out=[]
    for r in refs:
        n=os.path.normpath(r)
        if n in have or any(h.startswith(n.rstrip('/')+'/') for h in have):
            continue
        out.append(r)
    return sorted(out)
res=[]
for f in sorted(glob.glob(R+'/*/proof-for-publish/*/')):
    f=f.rstrip('/')
    lane=f.split('/')[-3]; name=f.split('/')[-1]
    files=[]
    for root,dirs,fs in os.walk(f):
        for fn in fs:
            files.append(os.path.relpath(os.path.join(root,fn),f))
    fset=set(files)
    haslp=any(x.endswith(('.log','.png')) for x in files)
    rp=os.path.join(f,'README.md')
    text=open(rp,errors='replace').read() if os.path.isfile(rp) else ''
    names_lp=sorted(set(re.findall(r'[A-Za-z0-9_./+-]*\.(?:log|png)\b', text)))
    g=gate_refs(text); b=broad_refs(text)
    tset=tracker.get(name)
    d=dict(lane=lane,name=name,nfiles=len(files),haslp=haslp,readme=bool(text),names_lp=names_lp,
           gate_missing_lab=missing(g,fset),broad_missing_lab=missing(b,fset),published=tset is not None)
    if tset is not None:
        d['trk_nfiles']=len(tset); d['trk_haslp']=any(x.endswith(('.log','.png')) for x in tset)
        d['gate_missing_trk']=missing(g,tset); d['broad_missing_trk']=missing(b,tset)
    res.append(d)
json.dump(res,open(out_path,'w'),indent=1)
A=[d for d in res if not d['haslp'] and d['names_lp']]
print('folders',len(res),'no log/png',sum(1 for d in res if not d['haslp']),'A(no lp, names lp)',len(A))
pub=[d for d in A if d['published']]
print('A published',len(pub),'trk has lp',sum(1 for d in pub if d['trk_haslp']),'trk no lp',sum(1 for d in pub if not d['trk_haslp']))
print('A unpublished',len(A)-len(pub))
for d in pub:
    if not d['trk_haslp']: print('NOLP-PUB',d['lane'],d['name'])
for d in A:
    if not d['published']: print('UNPUB',d['lane'],d['name'],len(d['gate_missing_lab']),len(d['broad_missing_lab']))
