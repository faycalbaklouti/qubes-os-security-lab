import json,sys,os
os.chdir('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT')
for it in sys.argv[1:]:
    d = json.load(open(it + '.json'))
    print('####', it, '|', d.get('title'))
    print((d.get('body') or '').replace('\r',''))
    v = d.get('comments')
    nodes = (v.get('nodes') if isinstance(v,dict) else v) or []
    for c in nodes:
        a = c.get('author'); a = a.get('login') if isinstance(a,dict) else a
        print('---- comment by', a, c.get('createdAt'))
        print((c.get('body') or '').replace('\r',''))
    print()
