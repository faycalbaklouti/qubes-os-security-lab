#!/bin/bash
# EXP-U27-ver: start the last-run chain on e2e1
chmod 755 /srv/e2e/runs/EXP-U27-ver/f1-run3.sh /srv/e2e/runs/EXP-U27-ver/scripts/swap2.sh /srv/e2e/runs/EXP-U27-ver/scripts/chain8.sh /srv/e2e/runs/EXP-U27-ver/tools6/*
(setsid nohup bash /srv/e2e/runs/EXP-U27-ver/scripts/chain8.sh > /dev/null 2>&1 < /dev/null &)
sleep 1; tail -n 2 /srv/e2e/runs/EXP-U27-ver/logs/chain.log | cut -c1-110; date -u +%T; grep -E '^-- ' /srv/e2e/runs/EXP-U27-ver/logs/f2-seq.log | tail -n 2 | cut -c1-140
