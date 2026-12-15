#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R/CLOSE-11414 || exit 1
sha256sum NOTES.md PLAN.md CONSTRAINTS.md SUMMARY.md responses-round-9.md comment-11414.md comment-1033.md tracker-note.md tracker-note.patch | sed 's/^/remote /'
echo "--- STATUS on the lab host"; head -n 1 STATUS 2>/dev/null || echo "(none)"
echo "--- queue item state at $(date -u +%FT%TZ)"
ls -d $R/JUDGE-QUEUE/items/CLOSE-11414.json $R/JUDGE-QUEUE/claimed/CLOSE-11414 $R/JUDGE-QUEUE/done/CLOSE-11414.md $R/JUDGE-QUEUE/held/CLOSE-11414.md 2>/dev/null
