#!/bin/bash
cd /srv/e2e/u63 || exit 1
rm -f logs/86-f01-issue-steps-final-a.sh.log
scp -q -F vm/mux/ssh_config run/86-f01-issue-steps-final-a.sh run/u63lib.py dom0:/root/u63/
timeout 600 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && bash /root/u63/86-f01-issue-steps-final-a.sh" > logs/86-f01-issue-steps-final-a.sh.log 2>&1
echo "rc=$?" >> logs/86-f01-issue-steps-final-a.sh.log
