#!/bin/bash
# private lab: the revision's new integration test with the stock policy, with the
# rebuilt package, and with the stock package again; with the rebuilt package
# also the existing paranoid mode restore test, as the regression check
cd /root/e2e/w2d
. ./common.sh
T=test_020_restore_missing_template
rm -f $L/26-integ.done
{
    ids
    echo "=== clean start: reinstall the signed stock package ==="
    run rpm -K $STOCK
    run rpm -Uvh --replacepkgs --oldpackage $STOCK
    run systemctl restart qubesd
    sleep 5
    run systemctl is-active qubesd qubes-qrexec-policy-daemon
    run rpm -V qubes-core-dom0
    run qvm-shutdown --wait --timeout 180 sys-whonix
    run timeout 300 qvm-run -p --no-gui --dispvm=default-mgmt-dvm 'command -v qvm-backup-restore xterm scrypt; rpm -q qubes-core-admin-client'
    run xl info free_memory
} > $L/26-integ-00-clean-start.log 2>&1
bash integ.sh stock $T
swap_to $W/rpms/qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch.rpm "rebuilt with the two policy rules" > $L/26-integ-swap-1.log 2>&1
bash integ.sh patched $T test_000_basic_backup
swap_to $STOCK "stock again" > $L/26-integ-swap-2.log 2>&1
rpm -V qubes-core-dom0 >> $L/26-integ-swap-2.log 2>&1
bash integ.sh stock-again $T
echo ALL-INTEG-DONE > $L/26-integ.done
