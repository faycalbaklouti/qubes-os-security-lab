#!/bin/bash
# copy perf2bm L2 logs, screenshots and screen recordings to the AWS lane dir (raw/)
timeout 1800 ssh -o BatchMode=yes perf2bm 'cd /root/e2e/L2 && tar -cf - logs shots' | timeout 1800 ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws 'mkdir -p /srv/qubes-lab/runs/completion-20261212/L2-e2e-gui/raw && cd /srv/qubes-lab/runs/completion-20261212/L2-e2e-gui/raw && tar -xf - && du -sh .'
