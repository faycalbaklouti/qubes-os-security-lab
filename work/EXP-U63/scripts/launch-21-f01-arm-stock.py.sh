#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/21-f01-arm-stock.py.log
scp -q -F vm/mux/ssh_config run/21-f01-arm-stock.py run/u63lib.py dom0:/root/u63/
timeout 2400 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/21-f01-arm-stock.py" > logs/21-f01-arm-stock.py.log 2>&1
echo "rc=$?" >> logs/21-f01-arm-stock.py.log
