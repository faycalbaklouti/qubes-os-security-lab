
import json
d=json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/fwupd__fwupd__11617.json'))
cs = d['comments'] if isinstance(d['comments'],list) else d['comments'].get('nodes',[])
for c in cs:
    if c.get('createdAt','')>='2026-12-20T22':
        print(c.get('authorAssociation'), c.get('url'), c.get('createdAt'), c.get('updatedAt'))
print('taken', json.load(open('/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT/INDEX.json')).get('taken_at'))
