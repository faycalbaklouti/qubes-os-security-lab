
import json, os, glob
S='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(S+'/INDEX.json'))
print('taken_at', idx.get('taken_at'))
items = idx.get('items') or idx.get('entries') or idx
want_issues = [11373,11374,11375,11376,11377,11378,11379,11380]
names = ['QubesOS__qubes-issues__%d.json'%n for n in want_issues] + [
 'QubesOS__qubes-core-admin__1016.json','QubesOS__qubes-core-admin-linux__253.json','QubesOS__qubes-core-qubesdb__89.json',
 'QubesOS__qubes-core-admin__1017.json','QubesOS__qubes-core-agent-linux__710.json','QubesOS__qubes-core-agent-linux__711.json',
 'QubesOS__qubes-core-qrexec__261.json','QubesOS__qubes-core-qrexec__262.json','QubesOS__qubes-app-linux-usb-proxy__65.json',
 'QubesOS__qubes-video-companion__48.json','QubesOS__qubes-video-companion__49.json']
for n in names:
    p=os.path.join(S,n)
    if not os.path.exists(p):
        print('MISSING', n); continue
    d=json.load(open(p))
    keys=list(d.keys())
    title=d.get('title'); state=d.get('state'); upd=d.get('updatedAt') or d.get('updated_at')
    labels=[ (l.get('name') if isinstance(l,dict) else l) for l in (d.get('labels') or [])]
    if isinstance(d.get('labels'),dict): labels=[x.get('name') for x in d['labels'].get('nodes',[])]
    print('==',n,'|',state,'|',upd,'|',title)
    print('   labels:',labels)
    cs=d.get('comments') or []
    if isinstance(cs,dict): cs=cs.get('nodes',[])
    for c in cs:
        a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
        print('   comment', a, c.get('createdAt'), (c.get('body') or '')[:160].replace('\n',' '))
    rv=d.get('reviews') or []
    if isinstance(rv,dict): rv=rv.get('nodes',[])
    for r in rv:
        a=r.get('author'); a=a.get('login') if isinstance(a,dict) else a
        print('   review', a, r.get('state'), r.get('submittedAt'), (r.get('body') or '')[:120].replace('\n',' '))
    if 'headRefOid' in d or 'commits' in d:
        print('   head', d.get('headRefOid'), 'isDraft', d.get('isDraft'), 'merged', d.get('merged') or d.get('mergedAt'))
    li=d.get('linked') or d.get('linkedItems') or d.get('timelineItems') or d.get('closingIssuesReferences')
    if li: print('   linked:', json.dumps(li)[:400])
print('KEYS of last:', keys)
