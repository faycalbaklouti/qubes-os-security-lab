#!/bin/bash
cd /srv/e2e/u63 || exit 1
for n in 34-f02-fix-revert.py 35-f02-p1-reverted.py; do
  rm -f logs/$n.log
  scp -q -F vm/mux/ssh_config run/$n run/u63lib.py dom0:/root/u63/
  timeout 1800 ssh -F vm/mux/ssh_config dom0 "cd /root/u63 && python3 /root/u63/$n" > logs/$n.log 2>&1
  echo "rc=$?" >> logs/$n.log
  if [ "$n" = 34-f02-fix-revert.py ] && ! grep -q RPMV_BASELINE logs/$n.log; then echo "revert not clean, stopping" >> logs/$n.log; exit 1; fi
done
