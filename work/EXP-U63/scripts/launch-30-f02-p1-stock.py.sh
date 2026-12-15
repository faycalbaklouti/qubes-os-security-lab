#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/30-f02-p1-stock.py.log
scp -q -F vm/mux/ssh_config run/30-f02-p1-stock.py run/u63lib.py dom0:/root/u63/
timeout 1800 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/30-f02-p1-stock.py" > logs/30-f02-p1-stock.py.log 2>&1
echo "rc=$?" >> logs/30-f02-p1-stock.py.log
