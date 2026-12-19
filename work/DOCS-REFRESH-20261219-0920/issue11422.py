import json, os
R='/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT'
idx=json.load(open(R+'/INDEX.json'))
for it in idx['items']:
    if it['url'].endswith('qubes-issues/issues/11422'):
        d=json.load(open(os.path.join(R,it['file'])))
        print('TITLE', d.get('title')); print('CREATED', d.get('createdAt'))
        print('BODY', (d.get('body') or '')[:3500])
        cs=d.get('comments'); cs = cs.get('nodes') if isinstance(cs, dict) else cs
        for c in cs or []:
            a=c.get('author'); a=a.get('login') if isinstance(a,dict) else a
            print('--- COMMENT', c.get('createdAt'), a); print(c.get('body'))
