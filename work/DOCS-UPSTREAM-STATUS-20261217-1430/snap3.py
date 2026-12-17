
import json
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(f'{S}/INDEX.json'))
items=idx['items'] if isinstance(idx,dict) and 'items' in idx else idx
def nodes(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a): return a.get('login') if isinstance(a, dict) else a
CUT='2026-12-17T02:36'
for it in sorted(items, key=lambda i: i.get('updatedAt','')):
    if it.get('updatedAt','') < CUT: continue
    f=it.get('file')
    try: d=json.load(open(f'{S}/{f}'))
    except Exception as e:
        print('MISSING', it.get('url'), e); continue
    news=[]
    for c in nodes(d.get('comments')):
        if (c.get('createdAt') or '')>=CUT and who(c.get('author'))!='faycalbaklouti':
            news.append(('C', c['createdAt'], who(c.get('author')), (c.get('body') or '')[:300].replace('\n',' ')))
    for r in nodes(d.get('reviews')):
        t=r.get('submittedAt') or r.get('createdAt') or ''
        if t>=CUT and who(r.get('author'))!='faycalbaklouti':
            body=(r.get('body') or '') + ' | ' + ' | '.join((ic.get('body') or '')[:200] for ic in nodes(r.get('comments'))[:3])
            news.append(('R', t, who(r.get('author')), r.get('state'), body[:400].replace('\n',' ')))
    for e in nodes(d.get('timelineItems')):
        t=e.get('createdAt') or ''
        if t>=CUT:
            news.append(('E', t, json.dumps(e)[:200]))
    print('=====', it.get('url'), '|', d.get('state'), '| upd', d.get('updatedAt'), '|', [l.get('name') for l in nodes(d.get('labels'))][:8])
    for n in news: print('   ', n)
