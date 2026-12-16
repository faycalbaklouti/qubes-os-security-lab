#!/bin/bash
# Interleaved shipped-package arms with the final tree's backport: stock, patched, stock.
cd /root/e2e/PERF-855-BEN
flock -w 900 /root/e2e/LOCK bash -c '
  bash session.sh stock-c
  bash session.sh patched-final /root/e2e/PERF-855-BEN/qubes-core-dom0-4.3.53-1.p855b.fc41.noarch.rpm
  bash session.sh stock-d
'
echo ARMS2_DONE
