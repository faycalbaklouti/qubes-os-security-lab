#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: behaviour checks of one arm (outputs compared between arms afterwards).
# usage: checks44.sh <label>
set -u
D=/root/p855
C=$D/results/checks-$1
mkdir -p "$C"
q() { "$@" > /dev/null 2>&1; }
qvm-block ls > "$C/qvm-block-ls.txt" 2>&1
qvm-pci ls > "$C/qvm-pci-ls.txt" 2>&1
qvm-usb ls > "$C/qvm-usb-ls.txt" 2>&1
qvm-pci ls sys-net sys-usb dom0 > "$C/qvm-pci-ls-attached.txt" 2>&1
# block: attach, second attach refused, detach, reattach, as the user sees them
{
  qvm-block attach e2e-p855-f4 sys-usb:sde; echo "attach rc=$?"
  qvm-block ls e2e-p855-f4
  qvm-block attach e2e-p855-f3 sys-usb:sde; echo "second attach rc=$?"
  qvm-block detach e2e-p855-f4 sys-usb:sde; echo "detach rc=$?"
  qvm-block ls e2e-p855-f4
  qvm-block attach e2e-p855-f4 sys-usb:sde; echo "reattach rc=$?"
  qvm-block ls e2e-p855-f4
  qvm-block detach e2e-p855-f4 sys-usb:sde; echo "detach rc=$?"
} > "$C/block-attach-detach.txt" 2>&1
# PCI attachments survive a qubesd restart: first and second listing after the restart
qvm-pci ls > "$C/pci-before-restart.txt" 2>&1
systemctl restart qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
qvm-pci ls > "$C/pci-after-restart-1.txt" 2>&1
qvm-pci ls > "$C/pci-after-restart-2.txt" 2>&1
cmp -s "$C/pci-before-restart.txt" "$C/pci-after-restart-1.txt" && cmp -s "$C/pci-after-restart-1.txt" "$C/pci-after-restart-2.txt" && echo "PCI listings same before and after the qubesd restart" > "$C/pci-restart.txt" || echo "PCI listings differ around the qubesd restart" > "$C/pci-restart.txt"
journalctl -u qubesd --since "-30 min" | grep -E 'Traceback|Error|error' | grep -v -E 'libvirtError: Domain not found' > "$C/journal-errors.txt" || true
echo "checks $1: $(cat $C/pci-restart.txt); journal error lines: $(wc -l < $C/journal-errors.txt)"
