#!/bin/bash
# private lab: all arms for qubes-core-admin#1026 (paranoid mode restore with a missing template)
cd /root/e2e/w2d
. ./common.sh
{
    ids
    echo "=== clean start: reinstall the signed stock package ==="
    run rpm -K $STOCK
    run rpm -Uvh --replacepkgs --oldpackage $STOCK
    run systemctl restart qubesd
    sleep 5
    run systemctl is-active qubesd qubes-qrexec-policy-daemon
    run rpm -V qubes-core-dom0
    run qvm-shutdown --wait --timeout 120 sys-whonix
    run xl info free_memory
} > $L/26-00-clean-start.log 2>&1
bash 26-setup.sh
bash 26-cases.sh stock full
flock /root/e2e/LOCK bash locked.sh 26 /root/e2e/w2d/rpms/qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch.rpm "qubes-core-dom0 4.3.53 rebuilt with the two policy rules (core-admin#1026 revision)"
bash 26-cases.sh stock-again short
echo ALL-26-DONE > $L/26-all.done
