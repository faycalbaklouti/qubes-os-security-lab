#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/12-f01-B.py.log
scp -q -F vm/mux/ssh_config run/12-f01-B.py run/u63lib.py dom0:/root/u63/
timeout 1500 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/12-f01-B.py" > logs/12-f01-B.py.log 2>&1
echo "rc=$?" >> logs/12-f01-B.py.log
