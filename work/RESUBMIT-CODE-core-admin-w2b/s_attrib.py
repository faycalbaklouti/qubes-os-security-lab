import json, sys
p = '/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'
d = json.load(open(p))
print(type(d).__name__, len(d))
items = d if isinstance(d, list) else d.get('items') or d.get('prs') or list(d.values())
def walk(x):
    if isinstance(x, dict):
        s = json.dumps(x)
        if 'qubes-core-admin' in s and any(('#%d' % n) in s or ('/pull/%d' % n) in s or ('"number": %d' % n) in s for n in (1014, 1015, 1016, 1017, 1018)):
            if not any(isinstance(v, (dict, list)) and 'qubes-core-admin' in json.dumps(v) and len(json.dumps(v)) > 0.8 * len(s) for v in x.values()):
                print(json.dumps(x, indent=1)[:3500]); print('-----')
                return
        for v in x.values():
            walk(v)
    elif isinstance(x, list):
        for v in x:
            walk(v)
walk(d)
