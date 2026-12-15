#!/bin/bash
# Standalone three-arm run of the rerun kit on this system (stock, fixed, stock again).
L=/root/adv20/logs/kit
mkdir -p $L
exec > $L/progress 2>&1
for q in air-relay air-vault air-drop; do qvm-shutdown --wait --timeout 90 $q; done
cd /root/adv20/run
bash repro-setup.sh > $L/0-setup.txt 2>&1; echo "setup exit $? $(date -u +%T)"
bash repro-run.sh > $L/1-stock.txt 2>&1; echo "stock run exit $? $(date -u +%T)"
bash swap-rpm.sh fixed > $L/2-install-fixed.txt 2>&1; echo "swap fixed exit $?"
bash repro-run.sh > $L/2-fixed.txt 2>&1; echo "fixed run exit $? $(date -u +%T)"
bash swap-rpm.sh official > $L/3-install-official.txt 2>&1; echo "swap official exit $?"
bash repro-run.sh > $L/3-official-again.txt 2>&1; echo "official run exit $? $(date -u +%T)"
bash repro-cleanup.sh > $L/4-cleanup.txt 2>&1; echo "cleanup exit $? $(date -u +%T)"
echo KIT_DONE
