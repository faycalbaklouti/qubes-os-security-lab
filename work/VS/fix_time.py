import os
os.chdir('/srv/qubes-lab/tracker')
E = [('README.md', 'GitHub API at 15:15 UTC', 'GitHub API at 14:15 UTC'),
     ('verification/maintainer-triage/README.md', '(Corrected 12 Dec at 15:15 UTC;', '(Corrected 12 Dec at 14:15 UTC;'),
     ('verification/maintainer-triage/github-issues-2026-12-12.json', '"checked_at_utc": "2026-12-12T15:15:00Z"', '"checked_at_utc": "2026-12-12T14:15:00Z"')]
for p, o, n in E:
    s = open(p).read(); assert s.count(o) == 1, (p, o); open(p, 'w').write(s.replace(o, n))
print('ok')
