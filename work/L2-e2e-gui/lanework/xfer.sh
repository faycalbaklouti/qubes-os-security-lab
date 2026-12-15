#!/bin/bash
# xfer.sh <subdir-under-lane> [dest-subdir]  : copies lane files AWS -> perf2bm /root/e2e/L2/<dest>
src=$1; dst=${2:-$1}
timeout 900 ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws "cd /srv/qubes-lab/runs/completion-20261212/L2-e2e-gui && tar --exclude='*debuginfo*' --exclude='*debugsource*' -cf - $src" | timeout 900 ssh -o BatchMode=yes perf2bm "mkdir -p /root/e2e/L2 && tar -C /root/e2e/L2 -xf - && ls /root/e2e/L2/$src | head -50"
