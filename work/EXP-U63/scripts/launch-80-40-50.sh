#!/bin/bash
cd /srv/e2e/u63 || exit 1
while ! grep -q "^rc=" logs/35-f02-p1-reverted.py.log 2>/dev/null; do sleep 5; done
for n in 80-f01-issue-steps.sh 40-f04.py 50-f05.py; do
  case $n in *.py) I=python3;; *) I=bash;; esac
  rm -f logs/$n.log
  scp -q -F vm/mux/ssh_config run/$n run/u63lib.py dom0:/root/u63/
  timeout 1800 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && $I /root/u63/$n < /dev/null" > logs/$n.log 2>&1
  echo "rc=$?" >> logs/$n.log
done
