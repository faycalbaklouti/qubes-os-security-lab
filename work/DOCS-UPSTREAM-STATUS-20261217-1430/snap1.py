
import json, sys
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
names=['alex-schose__qubes-mcp__2','alex-schose__qubes-mcp__3','alex-schose__qubes-mcp__4','slchris__qubes-salt-config__98','slchris__qubes-air__123','QubesOS__qubes-issues__11420','QubesOS__qubes-mgmt-salt__50','QubesOS__qubes-core-admin__1029','QubesOS__qubes-linux-kernel__1438']
for n in names:
    d=json.load(open(f'{S}/{n}.json'))
    print('=====', n)
    keys=list(d.keys()); print('keys', keys)
    for k in ('title','state','createdAt','updatedAt','closedAt','mergedAt','author','isDraft','url','reviewDecision'):
        if k in d: print(k, '=', json.dumps(d[k])[:200])
    labs=d.get('labels'); print('labels', json.dumps(labs)[:400])
    for c in (d.get('comments') or []):
        ca=c.get('createdAt') or c.get('created_at') or ''
        if ca >= '2026-12-16T20:00':
            a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
            print('  COMMENT', ca, a, json.dumps((c.get('body') or '')[:700]))
    for r in (d.get('reviews') or []):
        ca=r.get('submittedAt') or r.get('createdAt') or ''
        if ca >= '2026-12-16T20:00':
            a=r.get('author'); a=a.get('login') if isinstance(a,dict) else a
            print('  REVIEW', ca, a, r.get('state'), json.dumps((r.get('body') or '')[:600]))
            for ic in (r.get('comments') or r.get('inline_comments') or [])[:6]:
                ia=ic.get('author'); ia=ia.get('login') if isinstance(ia,dict) else ia
                print('     INLINE', ic.get('createdAt') or ic.get('created_at'), ia, ic.get('path'), json.dumps((ic.get('body') or '')[:500]))
    for k in ('timeline','events','timelineItems'):
        if k in d:
            ev=d[k]; print(' ', k, len(ev))
            for e in ev[-15:]:
                print('   EV', json.dumps(e)[:300])
