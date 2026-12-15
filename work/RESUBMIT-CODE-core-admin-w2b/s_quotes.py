import json, glob, re
base = '/srv/qubes-lab/runs/completion-20261212/STYLE-CORE-ADMIN'
for f in sorted(glob.glob(base + '/data/*quote*')) + sorted(glob.glob(base + '/data/maintainer-comments*')):
    print('FILE', f)
d = json.load(open(base + '/data/verified-quotes.json'))
print(type(d).__name__, len(d))
items = d if isinstance(d, list) else list(d.items())
for it in items[:80]:
    print(json.dumps(it)[:700])
