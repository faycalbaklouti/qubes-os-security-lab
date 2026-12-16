#!/bin/bash
## dom0, root: setsid nohup bash driver.sh > driver.log 2>&1 &
set -u
cd /root/kit
step() { echo "##### [$(date -u +%FT%TZ)] STEP $*"; }
step "W0 stock workstation";  mkdir -p W0-stock; qvm-run --no-gui -p -u root test-ws 'bash /run/kit/ws-check.sh' < /dev/null 2>&1 | tee W0-stock/run.log
step "G1 stock gateway";      bash gw-arm2.sh G1-stock 2
step "G2 install pr23";       mkdir -p G2-pr23; bash swap.sh test-gw /root/kit/pr23.deb 2>&1 | tee G2-pr23/install.log
step "G2 patched gateway";    bash gw-arm2.sh G2-pr23-trials 3
step "W1 install pr23 in ws"; mkdir -p W1-pr23; bash swap.sh test-ws /root/kit/pr23.deb 2>&1 | tee W1-pr23/install.log
step "W1 patched workstation"; qvm-run --no-gui -p -u root test-ws 'bash /run/kit/ws-check.sh' < /dev/null 2>&1 | tee -a W1-pr23/run.log
step "G3 install master build"; mkdir -p G3-reverted; bash swap.sh test-gw /root/kit/master.deb 2>&1 | tee G3-reverted/install.log
step "G3 reverted gateway";   bash gw-arm2.sh G3-reverted-trials 2
step "DRIVER_DONE"
