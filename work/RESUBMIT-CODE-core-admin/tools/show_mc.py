
import json
d = json.load(open('/srv/lanes/RESUBMIT-CODE-core-admin/work/tools/mc.json'))
print(type(d), (list(d.keys())[:20] if isinstance(d, dict) else len(d)))
def show(pr, lst):
    for c in lst:
        print('  -', c.get('who'), c.get('at'), c.get('kind'), c.get('path'))
        print('    ', (c.get('body') or '')[:1500].replace('\n', '\n     '))
if isinstance(d, dict):
    for k, v in d.items():
        if 'core-admin' in k and ('999' in k or '1006' in k or '1005' in k or '1008' in k or '1016' in k):
            print('==', k)
            show(k, v if isinstance(v, list) else v.get('comments', []))
