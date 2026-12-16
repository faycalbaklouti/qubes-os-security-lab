
import json, glob, os, re
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
team={'marmarek','ben-grande','marmarta','andrewdavidwong','unman','DemiMarie','HW42','piotrbartman','fepitre'}
out=[]
for f in sorted(glob.glob(S+'/QubesOS__qubes-issues__*.json')):
    d=json.load(open(f))
    cm=d.get('comments') or {}
    nodes=cm.get('nodes') if isinstance(cm,dict) else cm
    for c in nodes or []:
        a=(c.get('author') or {}).get('login')
        b=c.get('body') or ''
        if a in team and 15 <= len(b.split()) <= 120:
            out.append((d.get('number'), a, c.get('createdAt'), c.get('url'), b))
for n,a,t,u,b in out:
    if re.search(r'github\.com/QubesOS/[^ ]+/blob/|\.py|\.service|systemd|firewall|forward', b):
        print('=====', n, a, t, u); print(b[:900]); print()
print('total team replies', len(out))
