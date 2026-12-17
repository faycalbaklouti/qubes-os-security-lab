#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/R44-LAB-EXP-U36-20261217/proof-for-publish/QubesOS__EXP-U36-live-verdict || exit 1
sec() { printf '\n===== %s\n' "$1"; }
sec "D3. A9 block (01-B2 155-200)"
sed -n 155,200p proof-raw/01/01-B2-B-u36v.log | grep -v "^WARNING" | cut -c1-200
sec "F3. item 05 descriptions in the questions"
grep -n -i "(i)\|(ii)\|(iii)\|present case\|absent case" /srv/qubes-lab/runs/completion-20261212/R44-LAB-EXP-U36-20261217/lane-tools/q05.md | cut -c1-400
sec "F4. plan rule for 05"
grep -n -i "EXP-U36-05" proof-raw/plan/NEUTRAL-TEST-PLAN.md | head -5
sec "G2. image provenance search on the lab host"
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
grep -rl --include='*.md' --include='*.txt' --include='*.log' --include='*.json' "base-r44dev-20261214" . 2>/dev/null | head -20
echo ---
for f in $(grep -rl --include='*.md' --include='*.txt' --include='*.log' "base-r44dev-20261214" . 2>/dev/null | head -12); do grep -n -i "202612061907\|Qubes-devel\|iso" "$f" 2>/dev/null | head -4 | sed "s|^|$f: |" | cut -c1-300; done

