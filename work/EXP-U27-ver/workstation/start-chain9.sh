#!/bin/bash
# EXP-U27-ver: start the revert-arm chain on e2e1
chmod 755 /srv/e2e/runs/EXP-U27-ver/scripts/chain9.sh
(setsid nohup bash /srv/e2e/runs/EXP-U27-ver/scripts/chain9.sh > /dev/null 2>&1 < /dev/null &)
sleep 1; tail -n 3 /srv/e2e/runs/EXP-U27-ver/logs/chain.log | cut -c1-110; date -u +%T; grep -E '^-- ' /srv/e2e/runs/EXP-U27-ver/logs/f2-seq.log | tail -n 2 | cut -c1-140
