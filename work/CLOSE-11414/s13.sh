#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) now=$(date -u +%FT%TZ)"
cd /srv/qubes-lab/tracker || exit 1
P=proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm
echo "===== tracker HEAD"; git log -1 --format='%h %cI %s' | cut -c1-160
echo "===== log of the proof folder"; git log --format='%h %cI %an %s' -- $P | cut -c1-200
echo "===== log of the page"; git log --format='%h %cI %s' -- $P/README.md | cut -c1-200
echo "===== page sha256 at HEAD"; sha256sum $P/README.md; git status --short -- $P proofs/README.md | head
echo "===== proof folder files"; ls -la --time-style=long-iso $P | cut -c1-140
echo "===== lane dirs about tracker pages or style rework"; ls $R | grep -i -E "TRACKER|PROOF-RE|RESTYLE|STYLE|REWORK|RECHECK|README|ADVISOR|MODELS|ATTRIB" | tr '\n' ' '
echo
echo "===== lanes or queue items that mention this proof folder"; grep -r -l "backup-restore-default-dispvm" $R/JUDGE-QUEUE/items $R/JUDGE-QUEUE/claimed $R/JUDGE-QUEUE/held $R/JUDGE-QUEUE/done 2>/dev/null | head -20
for d in $R/*/; do n=$(basename $d); [ -f "$d/prompt.md" ] || [ -f "$d/BRIEF.md" ] || [ -f "$d/SUMMARY.md" ] || continue; if grep -q -s "backup-restore-default-dispvm" "$d"/prompt.md "$d"/BRIEF.md "$d"/SUMMARY.md "$d"/STATUS 2>/dev/null; then echo "$n: STATUS=$(head -c 80 $d/STATUS 2>/dev/null | tr '\n' ' ')"; fi; done 2>/dev/null | head -30
echo "===== our remote lane dir"; ls -la --time-style=long-iso $R/CLOSE-11414/ 2>&1 | cut -c1-140 | head -60
echo "===== queue item"; ls -la --time-style=long-iso $R/JUDGE-QUEUE/items/CLOSE-11414.json $R/JUDGE-QUEUE/*/CLOSE-11414* 2>&1 | cut -c1-200
