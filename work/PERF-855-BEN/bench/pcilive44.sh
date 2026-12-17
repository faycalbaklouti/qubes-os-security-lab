#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: live PCI attach and detach through qubesd, and what qvm-pci ls reports after each.
# usage: pcilive44.sh <label> [rpm]   (rpm installed for the check, stock restored afterwards)
set -u
D=/root/p855
LABEL=$1
RPM=${2:-}
STOCK=/var/lib/qubes/updates/rpm/qubes-core-dom0-4.4.1-1.99.fc41.noarch.rpm
OUT=$D/results/pcilive-$LABEL.txt
Q=e2e-p855-hvm
DEV=dom0:00_08.0
BOOT=$(cat /proc/sys/kernel/random/boot_id)
wait_qubesd() { for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
echo "$(date -u +%FT%TZ) PCILIVE $LABEL start (boot_id $BOOT)" >> $D/SWAP.log
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$RPM" > /dev/null || { echo "install $RPM failed"; exit 1; }
    echo "$(date -u +%FT%TZ) SWAP installed $(rpm -q qubes-core-dom0) for PCILIVE (boot_id $BOOT)" >> $D/SWAP.log
    systemctl restart qubesd; wait_qubesd
fi
{
  echo "== $LABEL: $(rpm -q qubes-core-dom0), boot_id $BOOT, $(date -u +%FT%TZ)"
  qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template "$(qubes-prefs default_template)" --label gray --property netvm= --property virt_mode=hvm --property memory=600 --property maxmem=0 $Q
  qvm-start --skip-if-running $Q; echo "start rc=$?"
  echo "-- before attach:"; qvm-pci ls | grep -E '00_08.0'
  qvm-pci attach -o no-strict-reset=True $Q $DEV; echo "attach rc=$?"
  echo "-- after attach:"; qvm-pci ls | grep -E '00_08.0'; qvm-pci ls $Q
  sleep 2; qvm-run -p -u root $Q 'lspci -n | grep -c 8086:10d3 || true'
  qvm-pci detach $Q $DEV; echo "detach rc=$?"
  echo "-- after detach:"; qvm-pci ls | grep -E '00_08.0'; qvm-pci ls $Q
  qvm-pci attach -o no-strict-reset=True $Q $DEV; echo "reattach rc=$?"
  echo "-- after reattach:"; qvm-pci ls | grep -E '00_08.0'
  qvm-shutdown --wait $Q; echo "shutdown rc=$?"
  echo "-- after shutdown:"; qvm-pci ls | grep -E '00_08.0'
  qvm-remove -f $Q; echo "remove rc=$?"
} > "$OUT" 2>&1
cat "$OUT"
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$STOCK" > /dev/null || echo "RESTORE FAILED"
    systemctl restart qubesd; wait_qubesd
    rpm -V qubes-core-dom0; echo "rpm -V exit=$?"
    echo "$(date -u +%FT%TZ) SWAP restored $(rpm -q qubes-core-dom0) after PCILIVE (boot_id $BOOT)" >> $D/SWAP.log
fi
echo "$(date -u +%FT%TZ) PCILIVE $LABEL end (boot_id $BOOT)" >> $D/SWAP.log
