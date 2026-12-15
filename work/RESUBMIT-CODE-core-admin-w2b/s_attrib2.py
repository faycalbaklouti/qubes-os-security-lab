import json
p = '/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ATTRIB/attribution.json'
d = json.load(open(p))
print('top keys', list(d.keys()))
found = {}
def walk(x):
    if isinstance(x, dict):
        it = x.get('item')
        if isinstance(it, str) and it.startswith('QubesOS/qubes-core-admin#') and 'steps' in x:
            found[it] = x
            return
        for v in x.values():
            walk(v)
    elif isinstance(x, list):
        for v in x:
            walk(v)
walk(d)
for n in (1014, 1015, 1016, 1017, 1018):
    x = found.get('QubesOS/qubes-core-admin#%d' % n)
    print('=' * 80)
    if not x:
        print(n, 'NOT FOUND'); continue
    print(x['item'], '|', x.get('title'), '| created', x.get('created'), '| era', x.get('era'))
    for step, rows in x['steps'].items():
        for r in rows:
            print('  %-12s %-18s share=%s msgs=%s | %s | %s' % (step, r.get('model'), r.get('share'), r.get('messages'), (r.get('session_or_lane') or '')[:70], (r.get('evidence') or r.get('basis') or '')[:330]))
        if not rows:
            print('  %-12s (none recorded)' % step)
    for u in x.get('unknown') or []:
        print('  UNKNOWN %-10s %s' % (u.get('step'), (u.get('reason') or '')[:400]))
    for k in x:
        if k not in ('steps', 'unknown', 'url', 'item', 'type', 'title', 'created', 'era'):
            print('  other key', k, '=', json.dumps(x[k])[:600])
