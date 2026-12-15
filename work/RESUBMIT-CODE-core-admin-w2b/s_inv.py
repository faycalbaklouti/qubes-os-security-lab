import json
d = json.load(open('/srv/qubes-lab/runs/completion-20261212/RESUBMIT-20261214/open-submissions.json'))
print(type(d).__name__, (list(d.keys())[:20] if isinstance(d, dict) else len(d)))
items = d if isinstance(d, list) else d.get('items') or d.get('prs') or d.get('open') or []
if isinstance(d, dict) and not items:
    for k, v in d.items():
        if isinstance(v, list):
            items = v
            print('using key', k, len(v))
            break
for it in items:
    s = json.dumps(it)
    if 'qubes-core-admin' in s and any(('/' + n) in s or ('#' + n) in s for n in ('1014', '1015', '1016', '1017', '1018')):
        u = it.get('url') or it.get('html_url') or ''
        if any(u.endswith('/' + n) for n in ('1014', '1015', '1016', '1017', '1018')) and 'qubes-core-admin/' in u:
            print(json.dumps(it, indent=1)[:3000])
            print('-----')
