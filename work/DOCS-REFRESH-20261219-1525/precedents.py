import json, os
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
want={'QubesOS/qubes-core-agent-windows/pull/21':'omeg','QubesOS/qubes-issues/issues/11364':'omeg','QubesOS/qubes-gui-daemon/pull/198':'DemiMarie','QubesOS/qubes-issues/issues/11368':'DemiMarie'}
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a): return a.get('login') if isinstance(a,dict) else a
seen=set()
for it in idx['items']:
    u=it['url'].replace('https://github.com/','')
    if u not in want: continue
    seen.add(u)
    d=json.load(open(os.path.join(R,it['file'])))
    print('==', u, d.get('state'), 'draft', d.get('isDraft'), 'author', who(d.get('author')))
    for c in N(d.get('comments')):
        if who(c.get('author'))==want[u]: print('  comment', c.get('createdAt'), (c.get('body') or '')[:220].replace('\n',' '))
    for r in N(d.get('reviews')):
        if who(r.get('author'))==want[u]: print('  review', r.get('submittedAt'), r.get('state'), (r.get('body') or '')[:220].replace('\n',' '))
        for ic in N(r.get('comments')):
            if who(ic.get('author'))==want[u]: print('    inline', ic.get('createdAt'), (ic.get('body') or '')[:220].replace('\n',' '))
print('not in snapshot:', sorted(set(want)-seen))
