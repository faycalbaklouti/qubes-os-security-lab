#!/bin/bash
cd /root/e2e/w2d
. ./common.sh
T=test_020_restore_missing_template
FIX=$W/rpms/qubes-core-dom0-4.3.53-1.pr1026.fc41.noarch.rpm
rm -f $L/26-r2.done
{
    ids
    run systemctl restart lightdm
    sleep 25
    run loginctl list-sessions --no-legend
    run rpm -V qubes-core-dom0
    run xl info free_memory
    run sha256sum $STOCK $FIX
} > $L/26-r2-00-start.log 2>&1
bash integ.sh r2-stock $T
bash 26-dispvm-setup.sh
bash 26-dispvm-cases.sh stock
{ flock 9; swap_to $FIX "rebuilt with the two policy rules"; } 9> /root/e2e/LOCK > $L/26-r2-swap-1.log 2>&1
bash 26-dispvm-cases.sh rebuilt
run qvm-shutdown --wait --timeout 180 $STORE > $L/26-r2-store-down.log 2>&1
bash integ.sh r2-rebuilt $T
{ flock 9; swap_to $STOCK "stock again"; run rpm -V qubes-core-dom0; } 9> /root/e2e/LOCK > $L/26-r2-swap-2.log 2>&1
bash integ.sh r2-stock-again $T
bash 26-dispvm-cases.sh stock-again
{
    rmqube $P-scan $P-keep $P-olddvm $STORE
    run qubes-prefs --default default_dispvm
    run qubes-prefs default_dispvm
    run rpm -q qubes-core-dom0
    run rpm -V qubes-core-dom0
    lsq
} > $L/26-r2-Z-cleanup.log 2>&1
touch $L/26-r2.done
