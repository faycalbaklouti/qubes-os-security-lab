#!/bin/bash
# REV-1047-BEN-R3: restore the stock package, then start run3.sh and, after it, attach3.sh (in dom0 as root).
set -u
cd /root/r3
STOCK_RPM=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
rpm -Uvh --oldpackage --replacepkgs "$STOCK_RPM" > /dev/null && systemctl restart qubesd
echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) before attempt 2 (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> SWAP.log
rm -rf results nohup.log attach-nohup.log
setsid nohup bash -c 'bash /root/r3/run3.sh > /root/r3/nohup.log 2>&1; bash /root/r3/attach3.sh > /root/r3/attach-nohup.log 2>&1' < /dev/null > /dev/null 2>&1 &
sleep 5
rpm -q qubes-core-dom0
head -2 nohup.log
