import json, os
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
print('taken_at', idx.get('taken_at'), 'items', len(idx['items']))
SINCE='2026-12-18T21:14'
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a):
    return a.get('login') if isinstance(a,dict) else a
bots={'faycalbaklouti','qubesos-bot','github-actions','codecov','coderabbitai'}
for it in idx['items']:
    try: d=json.load(open(os.path.join(R,it['file'])))
    except Exception as e: print('ERR', it['url'], e); continue
    evs=[]
    for c in N(d.get('comments')):
        t=c.get('createdAt') or ''
        a=who(c.get('author'))
        if t>=SINCE and a not in bots and not (a or '').endswith('[bot]'): evs.append((t,'comment',a,(c.get('body') or '')[:300].replace('\n',' ')))
    for rv in N(d.get('reviews')):
        t=rv.get('submittedAt') or rv.get('createdAt') or ''
        a=who(rv.get('author'))
        if t>=SINCE and a not in bots: 
            evs.append((t,'review:'+str(rv.get('state')),a,(rv.get('body') or '')[:300].replace('\n',' ')))
        for ic in N(rv.get('comments')):
            t2=ic.get('createdAt') or ''
            a2=who(ic.get('author'))
            if t2>=SINCE and a2 not in bots: evs.append((t2,'inline',a2,(ic.get('body') or '')[:300].replace('\n',' ')))
    if evs or (it.get('updatedAt') or '')>=SINCE:
        print('==', it['url'], 'updated', it.get('updatedAt'), 'labels', [l.get('name') if isinstance(l,dict) else l for l in N(d.get('labels'))])
        for e in sorted(evs): print('   ', e)
