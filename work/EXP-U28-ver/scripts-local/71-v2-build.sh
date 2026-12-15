#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U28-ver; cd $W; . venv/bin/activate
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
python3 scripts/70-v2-patches.py || exit 1
cd sphinx
for n in v2-restore-old-templates v2-firewall-settings-note v2-verify-iso-validity; do
  rm -rf strict-$n
  ( cd wt-$n && python -m sphinx -T -W --keep-going -b html -d ../strict-$n/doctrees -D language=en . ../strict-$n/html > ../strict-$n.log 2>&1; echo "$n strict build exit $? ; warnings: $(grep -c -E 'WARNING|ERROR' ../strict-$n.log)" )
done
python3 - <<'PY'
import re, html
def txt(p, pat):
    t = open(p, encoding='utf-8').read()
    m = re.search(pat, t, re.S)
    return re.sub(r'\s+', ' ', m.group(0))[:1300] if m else 'NOT FOUND'
print('== restore note markup:'); print(txt('strict-v2-restore-old-templates/html/user/how-to-guides/how-to-back-up-restore-and-migrate.html', r'<div class="admonition important">.*?</div>'))
print('== firewall note text:'); print(html.unescape(re.sub(r'<[^>]+>', '', txt('strict-v2-firewall-settings-note/html/user/security-in-qubes/firewall.html', r'<div class="admonition note">\s*<p class="admonition-title">Note</p>\s*<p>This tab.*?</div>'))))
print('== signatures paragraph:'); print(html.unescape(re.sub(r'<[^>]+>', '', txt('strict-v2-verify-iso-validity/html/project-security/verifying-signatures.html', r'<p>If that line ends with.*?</p>'))))
PY
echo "== other uses of qubes.ConnectTCP in the docs:"
grep -rn "ConnectTCP" ../qubes-doc --include=*.rst | grep -v "user/security-in-qubes/firewall.rst" | cut -c1-220
echo "== ls patches-v2"; ls -la ../patches-v2/
echo "[[V2-END $(date -u +%FT%TZ)]]"
