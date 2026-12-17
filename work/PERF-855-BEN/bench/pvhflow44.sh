#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: a running qube with a required PCI device in the default virt_mode, the device unassigned
# and then detached, as qubesd's own error message asks ("You need to unassign device first").
# usage: pvhflow44.sh <label> [rpm]   (no rpm: the installed stock package; rpm installed for the check, stock restored)
set -u
D=/root/p855
LABEL=$1
RPM=${2:-}
STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
OUT=$D/results/pvhflow-$LABEL.txt
Q=e2e-p855-pvh
DEV=dom0:00_08.0
BOOT=$(cat /proc/sys/kernel/random/boot_id)
exec 9>$D/run.lock
flock -n 9 || { echo "another benchmark run holds $D/run.lock"; exit 1; }
wait_qubesd() { for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
echo "$(date -u +%FT%TZ) PVHFLOW $LABEL start (boot_id $BOOT)" >> $D/SWAP.log
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$RPM" > /dev/null || { echo "install $RPM failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) for PVHFLOW (boot_id $BOOT)" >> $D/SWAP.log
    systemctl restart qubesd; wait_qubesd
fi
{
  echo "== $LABEL: $(rpm -q qubes-core-dom0), boot_id $BOOT, $(date -u +%FT%TZ)"
  qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template "$(qubes-prefs default_template)" --label gray --property netvm= --property memory=600 --property maxmem=0 $Q
  echo "virt_mode before assign: $(qvm-prefs $Q virt_mode)"
  qvm-pci assign --required -o no-strict-reset=True $Q $DEV; echo "assign rc=$?"
  echo "virt_mode after assign: $(qvm-prefs $Q virt_mode)"
  qvm-start $Q; echo "start rc=$?"
  echo "-- attached while assigned:"; qvm-pci ls $Q
  qvm-pci unassign $Q $DEV; echo "unassign rc=$?"
  echo "virt_mode after unassign: $(qvm-prefs $Q virt_mode)"
  echo "-- attached after unassign:"; qvm-pci ls $Q
  qvm-run -p -u root $Q 'echo "devices in the qube: $(lspci -n | grep -c 8086:10d3)"'
  qvm-pci detach $Q $DEV; echo "detach rc=$?"
  for t in 0 5 10 20 30; do
    [ $t -gt 0 ] && sleep 5
    [ $t -ge 20 ] && sleep 5
    echo "-- ${t} s after detach: qubesd lists: $(qvm-pci ls $Q | grep -c 00_08.0), Xen lists: $(xl pci-list $Q 2>/dev/null | grep -c 00:08.0), in the qube: $(qvm-run -p -u root $Q 'lspci -n | grep -c 8086:10d3')"
  done
  journalctl -u qubesd --since "-3 min" | grep -i -E 'pci|detach|error' | tail -5
  qvm-shutdown --wait $Q; echo "shutdown rc=$?"
  qvm-remove -f $Q; echo "remove rc=$?"
} > "$OUT" 2>&1
cat "$OUT"
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$STOCK" > /dev/null || echo "RESTORE FAILED"
    systemctl restart qubesd; wait_qubesd
    rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
    echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) after PVHFLOW (boot_id $BOOT)" >> $D/SWAP.log
fi
echo "$(date -u +%FT%TZ) PVHFLOW $LABEL end (boot_id $BOOT)" >> $D/SWAP.log
