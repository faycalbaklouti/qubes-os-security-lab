#!/bin/bash
date -u +%T
python3 /srv/e2e/scripts/qmp.py u27v cmd '{"execute":"query-status"}'
systemctl --user is-active dom0-mux@u27v
tail -n 3 /srv/e2e/u27v/vm/mux/master.log
timeout 25 /srv/e2e/u27v/d0 'date -u +%T; uptime; cat /proc/loadavg' < /dev/null; echo "d0 rc=$?"
timeout 40 python3 /srv/e2e/scripts/dom0-exec.py /srv/e2e/u27v/vm/hvc1.sock "date -u +%T; cat /proc/loadavg; ps -eo pcpu,etimes,args --sort=-pcpu | head -8 | cut -c1-120" 30; echo "hvc1 rc=$?"
tail -n 4 /srv/qubes-lab/runs/EXP-U27-ver/out/f1-s3-stock-1/L0.log | cut -c1-220
