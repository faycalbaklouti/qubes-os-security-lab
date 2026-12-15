#!/bin/bash
D=/root/e2e/RESUBMIT-CODE-core-agent-windows
W() { bash $D/wrun.sh "$@" | grep -v -E '^(Microsoft Windows|\(c\) Microsoft|C:\\Windows\\System32>|<Objs|$)'; }
echo "=== pr20 arms $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash $D/push-builds.sh | grep pr20r3
W SYSTEM $D/ps/swap.ps1 stock
bash $D/run-pr20.sh stock3 > /dev/null 2>&1; echo "stock3 done $(date -u +%T)"
W SYSTEM $D/ps/swap.ps1 pr20r3-Release
bash $D/run-pr20.sh patched3 > /dev/null 2>&1; echo "patched3 done $(date -u +%T)"
W SYSTEM $D/ps/swap.ps1 stock
bash $D/run-pr20.sh stock3-again > /dev/null 2>&1; echo "stock3-again done $(date -u +%T)"
echo PR20_ARMS_DONE
