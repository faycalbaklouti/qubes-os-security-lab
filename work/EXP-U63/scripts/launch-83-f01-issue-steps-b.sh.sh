#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/83-f01-issue-steps-b.sh.log
scp -q -F vm/mux/ssh_config run/83-f01-issue-steps-b.sh run/u63lib.py dom0:/root/u63/
timeout 600 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && bash /root/u63/83-f01-issue-steps-b.sh" > logs/83-f01-issue-steps-b.sh.log 2>&1
echo "rc=$?" >> logs/83-f01-issue-steps-b.sh.log
