
python3 - <<'PY'
import json, os
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
items={it['url']: it for it in idx['items']}
urls=json.load(open('/tmp/docs-refresh-2114-urls.json'))
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
for group, lst in urls.items():
    print('==', group)
    for u in lst:
        base=u.split('#')[0]
        it=items.get(base)
        if not it:
            print('  NOT IN SNAPSHOT (closed, merged or not ours):', base); continue
        d=json.load(open(os.path.join(R, it['file'])))
        evs=[]
        for c in N(d.get('comments')):
            t=c.get('createdAt') or ''
            a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
            if t>='2026-12-17T00:00' and a!='faycalbaklouti': evs.append((t,a,(c.get('body') or '')[:120].replace('\n',' ')))
        for rv in N(d.get('reviews')):
            t=rv.get('submittedAt') or ''
            a=rv.get('author'); a=a.get('login') if isinstance(a,dict) else a
            if t>='2026-12-17T00:00' and a!='faycalbaklouti': evs.append((t,'review:'+a,(rv.get('body') or '')[:120]))
        print('  open', base, 'updated', it.get('updatedAt'), 'state', d.get('state'), 'merged' if d.get('merged') else '', evs)
PY
