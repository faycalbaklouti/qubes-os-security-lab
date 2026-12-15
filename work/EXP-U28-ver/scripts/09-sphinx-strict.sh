#!/bin/bash
# EXP-U28-ver: serial Sphinx build with warnings as errors (.readthedocs.yaml has fail_on_warning: true), base vs all six patches
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver; cd $W; . venv/bin/activate
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat qubes-doc/.travis.yml 2>/dev/null | head -30
cd sphinx
for n in base all; do
  rm -rf strict-$n
  ( cd wt-$n && git log -1 --format="$n HEAD %h %s" && python -m sphinx -T -W --keep-going -b html -d ../strict-$n/doctrees -D language=en . ../strict-$n/html > ../strict-$n.log 2>&1; echo "$n strict build exit $? ; warnings: $(grep -c -E 'WARNING|ERROR' ../strict-$n.log)"; tail -3 ../strict-$n.log )
done
echo "== rendered pages changed by the patches (text diff of the HTML, tags stripped)"
strip() { python3 - "$1" <<'PY'
import sys, re, html
t = open(sys.argv[1], encoding='utf-8').read()
m = re.search(r'<div itemprop="articleBody">(.*?)<footer', t, re.S)
t = m.group(1) if m else t
t = re.sub(r'<(script|style).*?</\1>', '', t, flags=re.S)
t = re.sub(r'</(p|div|li|pre|h[1-6]|tr|dd|dt)>', '\n', t)
t = re.sub(r'<[^>]+>', '', t)
t = html.unescape(t)
print('\n'.join(l.rstrip() for l in t.splitlines() if l.strip()))
PY
}
for pg in user/security-in-qubes/firewall user/how-to-guides/backup-emergency-restore-v4 user/how-to-guides/how-to-back-up-restore-and-migrate user/advanced-topics/rpc-policy project-security/verifying-signatures; do
  echo "---- $pg.html"
  strip strict-base/html/$pg.html > /tmp/u28v-b.txt; strip strict-all/html/$pg.html > /tmp/u28v-a.txt
  diff -U1 /tmp/u28v-b.txt /tmp/u28v-a.txt | cut -c1-600 | tail -n +3
done
rm -f /tmp/u28v-b.txt /tmp/u28v-a.txt
echo "== link target and admonition markup in the patched migration note"
grep -o -E '<div class="admonition important">.{0,900}' strict-all/html/user/how-to-guides/how-to-back-up-restore-and-migrate.html | head -2 | cut -c1-1000
echo "== highlighted line in the patched ISO sample"
grep -o -E '<span class="hll">[^\n]{0,200}' strict-all/html/project-security/verifying-signatures.html | sed -e 's/<[^>]*>//g' | head -5
echo "[[SPHINX2-END $(date -u +%FT%TZ)]]"
