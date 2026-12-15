#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/23-f01-arm-fixed.py.log
scp -q -F vm/mux/ssh_config run/23-f01-arm-fixed.py run/u63lib.py dom0:/root/u63/
timeout 2400 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/23-f01-arm-fixed.py" > logs/23-f01-arm-fixed.py.log 2>&1
echo "rc=$?" >> logs/23-f01-arm-fixed.py.log
