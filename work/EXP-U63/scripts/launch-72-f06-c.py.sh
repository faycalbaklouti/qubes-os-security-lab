#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/72-f06-c.py.log
scp -q -F vm/mux/ssh_config run/72-f06-c.py run/u63lib.py dom0:/root/u63/
timeout 1200 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/72-f06-c.py" > logs/72-f06-c.py.log 2>&1
echo "rc=$?" >> logs/72-f06-c.py.log
