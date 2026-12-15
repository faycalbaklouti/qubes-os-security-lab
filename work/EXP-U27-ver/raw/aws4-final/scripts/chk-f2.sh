#!/bin/bash
timeout 50 /srv/e2e/u27w/d0 'date -u +%T; cat /root/completion-20261212/EXP-U27-ver/runs/f2-stock-none/events.log | cut -c1-150; xl list | cut -c1-70; ps -eo etimes,args | grep -E "qvm-(run|start|shutdown)" | grep -v grep | cut -c1-120 | head -5' < /dev/null; echo "rc=$?"
