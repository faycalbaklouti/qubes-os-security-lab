#!/bin/bash
date -u +%T; cat /proc/loadavg
tail -n 3 /srv/e2e/u27w/vm/com1-boot.log | cut -c1-180
grep -a -c "" /srv/e2e/u27w/vm/com1-boot.log
pgrep -af "boot-lab.sh u27w|boot-u27w" | cut -c1-120
timeout 25 python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/u27w/vm/hvc1.sock "date -u +%T; uptime; systemctl is-system-running; qvm-ls --raw-data --fields NAME,STATE 2>&1 | grep -v Halted | tr '\n' ' '" 20; echo "hvc1 rc=$?"
tail -n 6 /srv/qubes-lab/runs/EXP-U27-ver/logs/boot-lab-u27w.log | cut -c1-160
