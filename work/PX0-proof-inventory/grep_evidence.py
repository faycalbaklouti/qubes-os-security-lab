import json,os,re,subprocess,sys
prs=json.load(open('/srv/qubes-lab/runs/completion-20261212/PX0-proof-inventory/prs-min.json'))
roots=['/srv/qubes-lab/tracker/traces','/srv/qubes-lab/tracker/docs','/srv/qubes-lab/tracker/verification','/srv/qubes-lab/tracker/evidence','/srv/qubes-lab/runs/completion-20261212','/srv/qubes-lab/runs/master-completion-20261211']
files=[]
for r in roots:
    for dp,dn,fn in os.walk(r):
        if 'PX0-proof-inventory' in dp or '/.git' in dp or 'node_modules' in dp: continue
        # skip huge repos/worktrees
        dn[:]=[x for x in dn if x not in ('.git','repos','src','build','worktree','wt','node_modules','_build','target','.opam')]
        for f in fn:
            if f.endswith(('.txt','.md','.json','.log','.cast','.out','.yml','.yaml','.csv')):
                p=os.path.join(dp,f)
                try:
                    if os.path.getsize(p)<20_000_000: files.append(p)
                except: pass
print('files',len(files),file=sys.stderr)
pats={}
for p in prs:
    short=p['repo'].split('/')[1]
    n=p['number']
    pats[p['pr']]=(re.compile(r'(%s(#|/pull/|\s+PR\s*#?|\s+#)%d\b)'%(re.escape(short),n)), p['head_sha'][:8])
res={k:{'refs':{},'sha':[]} for k in pats}
for f in files:
    try: t=open(f,errors='replace').read()
    except: continue
    for k,(rx,sha) in pats.items():
        c=len(rx.findall(t))
        if c: res[k]['refs'][f]=c
        if sha in t: res[k]['sha'].append(f)
json.dump(res,open('/srv/qubes-lab/runs/completion-20261212/PX0-proof-inventory/evidence-grep.json','w'),indent=1)
