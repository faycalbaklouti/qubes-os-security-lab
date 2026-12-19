import re, json, sys
T='/srv/lanes/DOCS-REFRESH-20261219-1525/tracker'
pages=['README.md','advisories/UPSTREAM-STATUS.md','advisories/WORKAROUNDS.md','docs/uncovered-territories-coverage-2026-12-12.md','advisories/README.md','advisories/04-community-projects/README.md','advisories/01-in-qubes-threat-model-qsb/README.md','advisories/02-outside-threat-model-worth-fixing/README.md']
URL=r'https://github.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/(?:issues|pull)/\d+'
urls={}
for p in pages:
    try: txt=open(T+'/'+p).read()
    except FileNotFoundError: print('MISSING', p); continue
    for u in re.findall(URL, txt):
        urls.setdefault(u.rstrip('/'), set()).add(p.split('/')[-1] if p.count('/')<2 else p)
sub=set()
for l in open(T+'/docs/submissions.md'):
    m=re.match(r'\| \[[^\]]+\]\((https://github.com/[^)]+)\) \|', l)
    if m: sub.add(m.group(1).rstrip('/'))
ours=[u for u in urls if u in sub]
oth=sorted(u for u in urls if u not in sub)
print('linked', len(urls), 'ours', len(ours), 'others', len(oth))
json.dump(oth, open('/srv/lanes/DOCS-REFRESH-20261219-1525/other-urls.json','w'))
for u in oth: print('OTHER', u.replace('https://github.com/',''), sorted(urls[u]))
