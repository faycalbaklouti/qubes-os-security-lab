import json, os
os.chdir('/srv/qubes-lab/tracker')
L = '/srv/qubes-lab/runs/completion-20261212/VS'
p = 'verification/maintainer-triage/github-issues-2026-12-12.json'
d = json.load(open(p))
have = {i['number'] for i in d['issues']}
for it in json.load(open(f'{L}/new_issues.json')):
    if it['number'] not in have: d['issues'].append(it)
d['issue_count'] = len(d['issues'])
d['checked_at_utc'] = '2026-12-12T15:15:00Z'
open(p, 'w').write(json.dumps(d, indent=2, ensure_ascii=False) + '\n')
c = 'verification/maintainer-triage/check_index.py'
s = open(c).read()
old = '*range(11371, 11398)}'
assert s.count(old) == 1
open(c, 'w').write(s.replace(old, '*range(11371, 11401)}'))
print('index ok', d['issue_count'])
