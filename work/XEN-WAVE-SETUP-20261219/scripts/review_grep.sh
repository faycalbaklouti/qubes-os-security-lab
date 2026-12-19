cd /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219
python3 - <<'PY'
import csv
pats=set()
for t in ('r43','r44'):
    for r in csv.DictReader(open(f'meta/{t}/build/built-files.tsv'),delimiter='\t'):
        p=r['path']
        if p.startswith('xen/') and not p.startswith('xen/tools/'): pats.add(p[4:])
    for r in csv.DictReader(open(f'meta/{t}/tools/cus.tsv'),delimiter='\t'):
        pats.add(r['cu'])
for extra in ('tools/console/client/main.c',):
    pats.add(extra)
pats={p for p in pats if '/' in p}
open('meta/review-patterns.txt','w').write('\n'.join(sorted(pats))+'\n')
print(len(pats))
PY
cd /srv/qubes-lab/runs/completion-20261212
find . -maxdepth 3 \( -name '*.md' -o -name '*.json' -o -name '*.tsv' -o -name '*.txt' \) -size -2M -not -path './XEN-WAVE-SETUP-20261219/*' -not -path './GITHUB-SNAPSHOT/*' -not -path './JUDGE-QUEUE/*' -not -path './XF*' > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/meta/review-files.txt
wc -l < /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/meta/review-files.txt
xargs -a /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/meta/review-files.txt -d '\n' grep -noF -f /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/meta/review-patterns.txt 2>/dev/null > /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/meta/review-hits.txt
wc -l < /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/meta/review-hits.txt
echo REVIEW_GREP_DONE
