import json,sys,os,re
os.chdir('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT')
for it in sys.argv[1:]:
    d = json.load(open(it + '.json'))
    b = (d.get('body') or '').replace('\r','')
    vis = re.sub(r'<details>.*?</details>', '[fold]', b, flags=re.S)
    print('####', it, '|', d.get('title'), '|', d.get('state'), '| updated', d.get('updatedAt'))
    print(vis.strip())
    print()
