#!/bin/bash
set -euo pipefail
S=/srv/lanes/EXP-U50-01-FABLE/work/proof-stage/QubesOS__qubes-issues__6768-prompt-under-qube-popup
F=/srv/lanes/EXP-U50-01-FABLE/work/r9/fetched
rm -rf "$F"; mkdir -p "$F"
ssh -o ConnectTimeout=20 e2e1-lab2-dom0 'tar -C /root/e2e/EXP-U50-01-FABLE/r9 -czf - runs run.log locked.log' | tar -C "$F" -xzf -
rm -rf "$S/xfce/run-2"; mkdir -p "$S/xfce/run-2"
cp "$F/run.log" "$S/xfce/run-2/run.log"
(cd "$F" && find runs -type f \( -name check.json -o -name check.out -o -name policy.log -o -name target-incoming.txt -o -name qube.log -o -name screen-at-key.png \) | while read -r f; do
    mkdir -p "$S/xfce/run-2/$(dirname "$f")"; cp "$f" "$S/xfce/run-2/$f"; done)
python3 /srv/lanes/EXP-U50-01-FABLE/work/r9/summarize.py "$F/runs" > "$S/xfce/run-2/trials.txt"
cat "$S/xfce/run-2/trials.txt"
echo "--- scan"
grep -rn -i -E 'perf[0-9]bm|aws[0-9]?|e2e1|e2e-|lab[0-9]|EXP-|U50|U65|/root/e2e|/srv/|ip-172|fable|opus|gemini' "$S/xfce/run-2" "$S/xfce/run-1-bare-metal" "$S/kde" --include='*.txt' --include='*.log' --include='*.out' --include='*.json' | head -5 || true
echo "--- size"; du -sh "$S"; find "$S" -type f | wc -l
