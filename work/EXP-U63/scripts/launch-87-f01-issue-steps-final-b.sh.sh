#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/87-f01-issue-steps-final-b.sh.log
scp -q -F vm/mux/ssh_config run/87-f01-issue-steps-final-b.sh run/u63lib.py dom0:/root/u63/
timeout 600 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && bash /root/u63/87-f01-issue-steps-final-b.sh" > logs/87-f01-issue-steps-final-b.sh.log 2>&1
echo "rc=$?" >> logs/87-f01-issue-steps-final-b.sh.log
