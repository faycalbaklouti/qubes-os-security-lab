#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
echo '=== OPS-POST-APPLY/README.md'
cat $R/OPS-POST-APPLY/README.md
echo '=== example new-pr item (Fable lane)'
cat $R/JUDGE-QUEUE/items/EXP-U38-FABLE-PATCH-qubes-manager-escape-rich-text-pr.json
echo
echo '=== example new-issue items'
for f in $R/JUDGE-QUEUE/items/EXP-U49-ver-zpool-import-qube-volumes.json $R/JUDGE-QUEUE/items/EXP-U52-ver-qubes-air-sshproxy-bypass.json; do echo "--- $f"; cat $f; echo; done
echo '=== items with both issue + pr from one lane (grep sec:low new-issue)'
grep -l 'new-issue' $R/JUDGE-QUEUE/items/*.json $R/JUDGE-QUEUE/done/* 2>/dev/null | xargs grep -l 'qubes-issues' 2>/dev/null | tail -5
