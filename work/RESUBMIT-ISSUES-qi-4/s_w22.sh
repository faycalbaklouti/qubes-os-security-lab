#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-agent-linux-w2b
ls -la --time-style=+%m-%dT%H:%M $W/ $W/proof-for-publish/*/ 2>&1 | head -40
for f in $W/proof-for-publish/*711*/README.md; do echo "== $f"; cat "$f"; done
echo "== 710 items"; ls /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/ | grep -E '710|1017|261|262|usb-proxy|video-companion|253|qubesdb' | head
