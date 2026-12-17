
import json, os, re, sys, subprocess, collections
L = sys.argv[1]; R = sys.argv[2]
m = json.load(open(f"{L}/logs/methods.json"))
names = set()
for br in m:
    for r in m[br]:
        nm = r['args'][0].strip("'\"")
        names.add(nm)
# expand endpoints
dev = ['block','pci','usb','mic']
exp = set()
for n in names:
    if '{endpoint}' in n:
        if 'device' in n:
            for d in dev: exp.add(n.replace('{endpoint}', d))
        exp.add(n.replace('{endpoint}', '*'))
    else:
        exp.add(n)
exp |= {'qubes.FeaturesRequest','qubes.NotifyTools','qubes.NotifyUpdates','features-request','admin.vm.volume.Import','admin.vm.volume.ImportWithSize'}
# collect candidate files
files = []
for root in [R, '/srv/qubes-lab/tracker']:
    for dp, dn, fn in os.walk(root):
        if '/src/' in dp or '/.git' in dp or 'ENTRY-ADMINAPI-20261217' in dp or '/repos/' in dp or 'shipped' in dp or '/site-packages' in dp:
            continue
        for f in fn:
            if f.endswith(('.md','.json','.txt','.jsonl')):
                p = os.path.join(dp,f)
                try:
                    if os.path.getsize(p) < 3_000_000: files.append(p)
                except OSError: pass
print('files', len(files), file=sys.stderr)
hits = collections.defaultdict(list)
pats = {n: re.compile(re.escape(n).replace('\\*', '[A-Za-z]+') + r'(?![A-Za-z])') for n in exp}
for p in files:
    try: t = open(p, errors='ignore').read()
    except Exception: continue
    for n, rx in pats.items():
        if rx.search(t):
            hits[n].append(p)
json.dump({k: sorted(v) for k,v in hits.items()}, open(f"{L}/logs/evidence-hits.json",'w'), indent=1)
for n in sorted(exp):
    v = hits.get(n, [])
    lanes = sorted(set(x.replace(R+'/','').split('/')[0] if x.startswith(R) else 'tracker:'+x.replace('/srv/qubes-lab/tracker/','') for x in v))
    print(f"{n}\t{len(v)}\t{','.join(lanes[:40])}")
