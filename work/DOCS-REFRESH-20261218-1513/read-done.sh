#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
SINCE=2026-12-18T09:12:00Z
for f in $(find $R/JUDGE-QUEUE/done -newermt "$SINCE" -type f | sort); do echo "=================== $f"; head -c 2500 "$f"; echo; done
echo
echo "########## STATUS"
for f in $(find $R -maxdepth 2 -name STATUS -newermt "$SINCE" | sort); do echo "== $f"; head -c 900 "$f"; echo; done
