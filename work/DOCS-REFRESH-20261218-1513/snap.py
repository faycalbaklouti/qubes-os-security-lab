import json, os, sys
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(c):
    a=c.get('author')
    return a.get('login') if isinstance(a, dict) else a
idx=json.load(open(R+'/INDEX.json'))
items=idx['items']
SINCE=sys.argv[1] if len(sys.argv)>1 else '2026-12-18T10:00'
sel=[it for it in items if (it.get('updatedAt') or '') >= SINCE]
print('taken_at', idx.get('taken_at'), 'n', len(items), 'updated since', SINCE, len(sel))
for it in sorted(sel, key=lambda x: x.get('updatedAt')):
    f=os.path.join(R, it['file'])
    d=json.load(open(f))
    labels=[l.get('name') for l in N(d.get('labels'))]
    print('\n##', it['url'], '|', d.get('state'), '| draft:', d.get('isDraft'), '| upd', it.get('updatedAt'))
    print('   title:', d.get('title'))
    print('   labels:', labels)
    evs=[]
    for c in N(d.get('comments')):
        t=c.get('createdAt') or ''
        if t>=SINCE: evs.append((t,'comment',who(c),(c.get('body') or '')[:500].replace('\n',' ')))
    for rv in N(d.get('reviews')):
        t=rv.get('submittedAt') or rv.get('createdAt') or ''
        if t>=SINCE: evs.append((t,'review:'+str(rv.get('state')),who(rv),(rv.get('body') or '')[:300].replace('\n',' ')))
        for ic in N(rv.get('comments')):
            t2=ic.get('createdAt') or ''
            if t2>=SINCE: evs.append((t2,'inline',who(ic),(ic.get('body') or '')[:300].replace('\n',' ')))
    for e in sorted(evs): print('   ', e[0], e[1], e[2], '::', e[3])
