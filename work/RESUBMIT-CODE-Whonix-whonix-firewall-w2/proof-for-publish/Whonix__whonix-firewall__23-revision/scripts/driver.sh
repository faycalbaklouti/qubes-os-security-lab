#!/bin/bash
## usage (dom0 of aws3-lab, root): setsid nohup bash driver.sh > driver.log 2>&1 &
## The live arms in order: PR 22 (workstation) stock, patched with the time-sync check, reverted; then PR 23 (gateway)
## stock, patched, reverted. Each step writes its own folder under /root/kit.
set -u
cd /root/kit
step() { echo "##### [$(date -u +%FT%TZ)] STEP $*"; }
step "W1 stock workstation";   bash ws-arm2.sh W1-stock
step "W2 install pr22";        mkdir -p W2-pr22; bash swap.sh test-ws /root/kit/pr22.deb 2>&1 | tee W2-pr22/install.log
step "W2 patched workstation"; bash ws-arm2.sh W2-pr22-probes
step "W2 time-sync check";     bash ws-timesync.sh W2-pr22
step "W3 install stock";       mkdir -p W3-reverted; bash swap.sh test-ws /root/kit/stock.deb 2>&1 | tee W3-reverted/install.log
step "W3 reverted workstation"; bash ws-arm2.sh W3-reverted-probes
step "G1 stock gateway";       bash gw-arm2.sh G1-stock 2
step "G2 install pr23";        mkdir -p G2-pr23; bash swap.sh test-gw /root/kit/pr23.deb 2>&1 | tee G2-pr23/install.log
step "G2 patched gateway";     bash gw-arm2.sh G2-pr23-trials 3
step "G3 install stock";       mkdir -p G3-reverted; bash swap.sh test-gw /root/kit/stock.deb 2>&1 | tee G3-reverted/install.log
step "G3 reverted gateway";    bash gw-arm2.sh G3-reverted-trials 2
step "DRIVER_DONE"
