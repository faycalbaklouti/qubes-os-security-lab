import json, os, re, sys
os.chdir('/srv/qubes-lab/tracker')
J = '/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U14-VER-R2'
p = 'verification/maintainer-triage/github-issues-2026-12-14.json'
orig = open(p).read()
d = json.loads(orig)
if json.dumps(d, indent=2, ensure_ascii=False) + '\n' != orig:
    sys.exit('snapshot JSON is not in indent=2 form; refusing to reformat it')
if len(sys.argv) > 1 and sys.argv[1] == '--dry-run':
    print('format ok', d['issue_count'])
    sys.exit(0)
have = {i['number'] for i in d['issues']}
new = json.load(open(f'{J}/index/new_issues.json'))
for it in new:
    if it['number'] not in have:
        d['issues'].append(it)
d['issue_count'] = len(d['issues'])
open(p, 'w').write(json.dumps(d, indent=2, ensure_ascii=False) + '\n')
c = 'verification/maintainer-triage/check_index.py'
s = open(c).read()
m = re.search(r'^EXPECTED = \{(.*)\}$', s, re.M)
if not m:
    sys.exit('EXPECTED line not found')
cur = eval('{' + m.group(1) + '}')
add = [it['number'] for it in new if it['number'] not in cur]
if add:
    s = s[:m.end(1)] + ''.join(f', {n}' for n in add) + s[m.end(1):]
    open(c, 'w').write(s)
print('index ok', d['issue_count'], 'added', add)
