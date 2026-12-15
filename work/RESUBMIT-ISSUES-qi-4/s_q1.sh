#!/bin/bash
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
echo "== file names"; ls items claimed done held 2>/dev/null | grep -E "1137[3-9]|11380|qi-4" 
echo "== contents"; grep -lE "qubes-issues(#|/issues/|-)(1137[3-9]|11380)([^0-9]|$)" items/* claimed/* done/* held/* 2>/dev/null | head -40
echo "== sec-kind item for 11376"; for f in items/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11376.json held/SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11376.md; do echo "-- $f"; ls -la "$f" 2>&1; head -c 1500 "$f" 2>/dev/null; echo; done
echo "== RESUBMIT lanes STATUS"; for d in /srv/qubes-lab/runs/completion-20261212/RESUBMIT-*; do echo "$(basename $d): $(cat $d/STATUS 2>/dev/null | head -c 150)"; done
