#!/bin/bash
# REV-1047-BEN, R4.4 lab: session44.sh of the earlier proof without the attach/detach loop of bench44.py (that loop crashed a
# test qube in this lab); one session in dom0 (run as root). usage: session44q.sh <label> [rpm]
# usage: session44.sh <label> [rpm]   (no rpm: the installed stock package)
set -u
D=/root/r47
LABEL=$1
RPM=${2:-}
STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
LOG=$D/logs/session-$LABEL.log
exec > >(tee -a "$LOG") 2>&1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
echo "$(date -u +%FT%TZ) SESSION $LABEL start (installed $(rpm -q qubes-core-dom0); to test: ${RPM:-none}; boot_id $BOOT)" | tee -a $D/SWAP.log
wait_qubesd() { for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
if [ -n "$RPM" ]; then
    rpm -K "$STOCK" | tee -a $D/SWAP.log
    rpm -Uvh --oldpackage --replacepkgs "$RPM" || { echo "install $RPM failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
    systemctl restart qubesd; wait_qubesd
fi
echo "== installed: $(rpm -q qubes-core-dom0)"
sha256sum /usr/lib/python3*/site-packages/qubes/ext/block.py /usr/lib/python3*/site-packages/qubes/ext/pci.py /usr/lib/python3*/site-packages/qubes/vm/adminvm.py
bash $D/setup44.sh
python3 $D/bench44.py --label "$LABEL" --out "$D/results" --attach-device sys-usb:sdd --restart --only tools,api,micro,restart
bash $D/checks44.sh "$LABEL"
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$STOCK" || echo "RESTORE FAILED"
    systemctl restart qubesd; wait_qubesd
    rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
    echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> $D/SWAP.log
fi
echo "$(date -u +%FT%TZ) SESSION $LABEL end (boot_id $BOOT)" | tee -a $D/SWAP.log