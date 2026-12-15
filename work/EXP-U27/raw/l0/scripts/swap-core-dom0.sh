#!/bin/bash
# EXP-U27: swap qubes-core-dom0 in lab u27 dom0. usage: swap-core-dom0.sh patched|stock
set -u
WHICH=$1; B=/srv/qubes-lab/runs/EXP-U27/build; D0=/srv/e2e/u27/d0
case $WHICH in
  patched) RPM=$B/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-2.u27.fc41.noarch.rpm; OPT="-Uvh" ;;
  patched3) RPM=$B/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-3.u27.fc41.noarch.rpm; OPT="-Uvh" ;;
  stock)   RPM=$B/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm; OPT="-Uvh --oldpackage" ;;
  *) echo "usage: $0 patched|patched3|stock"; exit 2 ;;
esac
LOG=/srv/qubes-lab/runs/EXP-U27/t4/swap-$WHICH-$(date -u +%Y%m%dT%H%M%SZ).log
exec > >(tee -a $LOG) 2>&1
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) swap to $WHICH: $(basename $RPM) sha256 $(sha256sum < $RPM | cut -c1-64)"
timeout 120 $D0 "cat > /root/completion-20261212/EXP-U27/$(basename $RPM)" < $RPM
F=/usr/lib/python3.13/site-packages/qubes/api/internal.py
timeout 600 $D0 "set -x; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-dom0; sha256sum $F; rpm -K /root/completion-20261212/EXP-U27/$(basename $RPM) | cut -c1-200; rpm $OPT /root/completion-20261212/EXP-U27/$(basename $RPM) 2>&1 | tail -n 4; rpm -q qubes-core-dom0; sha256sum $F; grep -c 'count only the' $F; rpm -V qubes-core-dom0 && echo RPM_V_CLEAN; systemctl restart qubesd; sleep 5; systemctl is-active qubesd; qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr '\n' ' '" < /dev/null
echo "== swap $WHICH done $(date -u +%FT%TZ)"
