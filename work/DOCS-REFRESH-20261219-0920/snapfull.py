import json, os, sys
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
SINCE='2026-12-19T03:17'
want=sys.argv[1:]
def N(x):
    if isinstance(x, dict): return x.get('nodes') or []
    return x or []
def who(a):
    return a.get('login') if isinstance(a,dict) else a
for it in idx['items']:
    if not any(it['url'].endswith(w) for w in want): continue
    d=json.load(open(os.path.join(R,it['file'])))
    print('=====', it['url'], '|', d.get('title'), '| state', d.get('state'), '| draft', d.get('isDraft'), '| reviewDecision', d.get('reviewDecision'), '| labels', [l.get('name') for l in N(d.get('labels'))])
    for c in N(d.get('comments')):
        if (c.get('createdAt') or '')>=SINCE:
            print('--- comment', c.get('createdAt'), who(c.get('author')), '\n', c.get('body'))
    for rv in N(d.get('reviews')):
        if (rv.get('submittedAt') or rv.get('createdAt') or '')>=SINCE:
            print('--- review', rv.get('submittedAt'), who(rv.get('author')), rv.get('state'), '\n', rv.get('body'))
            for ic in N(rv.get('comments')):
                print('    inline', ic.get('createdAt'), who(ic.get('author')), ic.get('path'), ic.get('line') or ic.get('originalLine'), '\n    ', ic.get('body'))
    cm=N(d.get('commits'))
    if cm: print('--- commits', len(cm), [ (x.get('commit') or x).get('oid','')[:10] + ' ' + (x.get('commit') or x).get('messageHeadline','') for x in cm][-8:])
