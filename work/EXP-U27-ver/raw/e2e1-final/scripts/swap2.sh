#!/bin/bash
# EXP-U27-ver: install the patched or the stock qubes-core-dom0 package in the lab's dom0. usage: swap.sh patched|stock
set -u
WHICH=$1; W=/srv/e2e/runs/EXP-U27-ver; B=$W/build; D0=/srv/e2e/lab-u27v/d0
case $WHICH in
  patched) RPM=$B/rpmbuild/RPMS/noarch/qubes-core-dom0-4.3.53-2.u27v.fc41.noarch.rpm; OPT="-Uvh" ;;
  stock)   RPM=$B/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm; OPT="-Uvh --oldpackage" ;;
  final)   RPM=$B/final/qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm; OPT="-Uvh" ;;
  *) echo "usage: $0 patched|stock|final"; exit 2 ;;
esac
N=$(basename $RPM); F=/usr/lib/python3.13/site-packages/qubes/api/internal.py
echo "== $(date -u +%FT%TZ) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id): swap to $WHICH: $N sha256 $(sha256sum < $RPM | cut -c1-64)"
timeout 120 $D0 "mkdir -p /root/completion-20261212/EXP-U27-ver/rpm && cat > /root/completion-20261212/EXP-U27-ver/rpm/$N" < $RPM
timeout 600 $D0 "cat /proc/sys/kernel/random/boot_id; echo before: \$(rpm -q qubes-core-dom0) \$(sha256sum < $F | cut -c1-64); sha256sum /root/completion-20261212/EXP-U27-ver/rpm/$N; rpm -K /root/completion-20261212/EXP-U27-ver/rpm/$N; rpm $OPT /root/completion-20261212/EXP-U27-ver/rpm/$N 2>&1 | tail -n 3; echo after: \$(rpm -q qubes-core-dom0) \$(sha256sum < $F | cut -c1-64); echo \"lines of the fix in internal.py: \$(grep -c 'saving also re-arms the timer' $F) / isinstance form: \$(grep -c 'if any(rule.expire for rule in vm.firewall.rules)' $F)\"; echo \"rpm -V (without __pycache__ and /var/run/qubes): [\$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr '\n' ' ')]\"; systemctl is-active qubesd" < /dev/null
echo "== swap $WHICH done $(date -u +%FT%TZ)"
