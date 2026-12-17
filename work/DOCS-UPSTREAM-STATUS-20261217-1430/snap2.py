
import json, sys
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
def nodes(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a):
    return a.get('login') if isinstance(a, dict) else a
names=['alex-schose__qubes-mcp__2','alex-schose__qubes-mcp__3','alex-schose__qubes-mcp__4','slchris__qubes-salt-config__98','slchris__qubes-air__123','QubesOS__qubes-issues__11420','QubesOS__qubes-mgmt-salt__50','QubesOS__qubes-core-admin__1029','QubesOS__qubes-linux-kernel__1438']
for n in names:
    d=json.load(open(f'{S}/{n}.json'))
    print('=====', n, '| keys', list(d.keys()))
    for k in ('title','state','createdAt','updatedAt','closedAt','mergedAt','isDraft','reviewDecision'):
        if k in d: print(' ', k, '=', json.dumps(d[k])[:200])
    print('  labels', [l.get('name') for l in nodes(d.get('labels'))])
    for c in nodes(d.get('comments')):
        ca=c.get('createdAt') or ''
        if ca >= '2026-12-16T20:00':
            print('  COMMENT', ca, who(c.get('author')), json.dumps((c.get('body') or '')[:900]))
    for r in nodes(d.get('reviews')):
        ca=r.get('submittedAt') or r.get('createdAt') or ''
        if ca >= '2026-12-16T12:00':
            print('  REVIEW', ca, who(r.get('author')), r.get('state'), json.dumps((r.get('body') or '')[:700]))
            for ic in nodes(r.get('comments'))[:8]:
                print('     INLINE', ic.get('createdAt'), who(ic.get('author')), ic.get('path'), json.dumps((ic.get('body') or '')[:600]))
    tl = nodes(d.get('timelineItems'))
    for e in tl:
        ca = e.get('createdAt') or ''
        if ca >= '2026-12-16T20:00' or not ca:
            print('   EV', json.dumps(e)[:350])
