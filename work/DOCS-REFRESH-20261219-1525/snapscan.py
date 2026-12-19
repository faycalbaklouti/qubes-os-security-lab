import json, os
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
print('taken_at', idx.get('taken_at'), 'items', len(idx['items']))
SINCE='2026-12-19T09:13'
ME='faycalbaklouti'
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a):
    return a.get('login') if isinstance(a,dict) else a
for it in idx['items']:
    try: d=json.load(open(os.path.join(R,it['file'])))
    except Exception as e: print('ERR', it['url'], e); continue
    evs=[]
    for c in N(d.get('comments')):
        t=c.get('createdAt') or ''
        if t>=SINCE: evs.append((t,'comment',who(c.get('author')),(c.get('body') or '')[:500].replace('\n',' ')))
    for rv in N(d.get('reviews')):
        t=rv.get('submittedAt') or rv.get('createdAt') or ''
        if t>=SINCE: evs.append((t,'review:'+str(rv.get('state')),who(rv.get('author')),(rv.get('body') or '')[:500].replace('\n',' ')))
        for ic in N(rv.get('comments')):
            t2=ic.get('createdAt') or ''
            if t2>=SINCE: evs.append((t2,'inline',who(ic.get('author')),(ic.get('body') or '')[:400].replace('\n',' ')))
    for k in ('timelineItems','timeline','events'):
        for e in N(d.get(k)):
            t=e.get('createdAt') or ''
            if t>=SINCE: evs.append((t,'tl:'+str(e.get('__typename') or e.get('event')),who(e.get('actor')),json.dumps({kk:vv for kk,vv in e.items() if kk not in ('createdAt','actor','__typename')})[:300]))
    for c in N(d.get('commits')):
        cc=c.get('commit') or c
        t=cc.get('committedDate') or cc.get('authoredDate') or ''
        if t>=SINCE: evs.append((t,'commit',(cc.get('oid') or '')[:12],cc.get('messageHeadline')))
    if evs or (it.get('updatedAt') or '')>=SINCE:
        print('==', it['url'], '|', (d.get('title') or '')[:90], '| state', d.get('state'), '| draft', d.get('isDraft'), '| updated', it.get('updatedAt'), '| labels', [l.get('name') if isinstance(l,dict) else l for l in N(d.get('labels'))])
        for e in sorted(evs): print('   ', e)
