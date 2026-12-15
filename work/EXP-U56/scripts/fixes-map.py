
import subprocess, re, json, sys
G = lambda *a: subprocess.run(['git','-C','/srv/lanes/EXP-U56/src/xen',*a], capture_output=True, text=True).stdout
base = G('merge-base','RELEASE-4.19.6','RELEASE-4.22.0').strip()
subj419 = set(G('log','--format=%s','57338346f2..RELEASE-4.19.6').splitlines())
def anc(a,b):
    return subprocess.run(['git','-C','/srv/lanes/EXP-U56/src/xen','merge-base','--is-ancestor',a,b]).returncode==0
def resolve(s):
    r = G('rev-parse','--verify','-q',s+'^{commit}').strip()
    return r or None
out = []
for ref, rng in (('stable-4.22','RELEASE-4.22.0..origin/stable-4.22'), ('staging','RELEASE-4.22.0..origin/staging')):
    for c in G('rev-list','--no-merges',rng).split():
        body = G('log','-1','--format=%B',c)
        subj = body.splitlines()[0]
        fixes = re.findall(r'^Fixes:\s*([0-9a-f]{7,40})\s*(\(.*\))?', body, re.M)
        xsa = sorted(set(re.findall(r'XSA-\d+', body)))
        master = re.search(r'master commit:\s*([0-9a-f]{40})', body)
        for sha, title in fixes:
            r = resolve(sha)
            if not r:
                out.append((ref, c[:10], subj, sha, 'unresolved', title, ' '.join(xsa))); continue
            in422 = anc(r,'RELEASE-4.22.0')
            inbase = anc(r, base)
            tsubj = G('log','-1','--format=%s',r).strip()
            in419 = inbase or (tsubj in subj419)
            if in422 and not in419:
                where = 'NEW-in-4.20..4.22'
            elif in422 and in419:
                where = 'old (also 4.19.6)'
            else:
                where = 'after-4.22.0'
            out.append((ref, c[:10], subj, sha, where, tsubj, ' '.join(xsa)))
seen=set()
for row in out:
    key=(row[0],row[2],row[3])
    if key in seen: continue
    seen.add(key)
    if row[4]=='NEW-in-4.20..4.22':
        print('\t'.join(row))
print('----- counts')
from collections import Counter
print(Counter((r[0],r[4]) for r in out))

