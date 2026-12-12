#!/bin/bash
# usage: runadmin.sh <pr> <case>  -> stock run, patched run, restore stock (holds .lock and /root/e2e/LOCK)
cd /root/completion-20261212/L4
N=$1 C=$2
STOCK=rpms/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
exec 8>/root/e2e/LOCK; flock 8
echo "=== runadmin pr$N case $C $(date -u +%FT%TZ)"
./admin-swap.sh $STOCK
./sadmin.sh stock-pr$N $C
./admin-swap.sh rpms/rpm-admin-pr$N/qubes-core-dom0-*.rpm
cat rpms/rpm-admin-pr$N/SOURCE_COMMIT
./sadmin.sh pr$N $C
echo "=== restore stock"
./admin-swap.sh $STOCK
echo "=== runadmin done $(date -u +%FT%TZ)"
