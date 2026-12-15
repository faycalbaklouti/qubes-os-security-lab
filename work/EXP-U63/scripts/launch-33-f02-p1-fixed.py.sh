#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/33-f02-p1-fixed.py.log
scp -q -F vm/mux/ssh_config run/33-f02-p1-fixed.py run/u63lib.py dom0:/root/u63/
timeout 1800 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/33-f02-p1-fixed.py" > logs/33-f02-p1-fixed.py.log 2>&1
echo "rc=$?" >> logs/33-f02-p1-fixed.py.log
