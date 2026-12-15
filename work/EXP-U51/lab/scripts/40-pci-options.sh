#!/bin/bash
exec 2>&1
echo "=== EXP-U51 40-pci-options $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
T=e2e-exp-u51-pcitest
DEV=dom0:00_05.0
qvm-check -q $T 2>/dev/null || qvm-create -t fedora-44-xfce -l red $T
qvm-prefs $T virt_mode hvm; qvm-prefs $T netvm ''; qvm-prefs $T memory 600; qvm-prefs $T maxmem 0; qvm-prefs $T qrexec_timeout 600
echo "### device under test (spare e1000e, also assigned to sys-net by the base image)"; qvm-pci | grep 00_05.0; lspci -nn -s 00:05.0
echo "### rpm and template"; rpm -q qubes-core-dom0 qubes-core-admin-client libvirt-daemon-driver-libxl; sha256sum /usr/share/qubes/templates/libvirt/devices/pci.xml
render() { python3 /root/completion-20261212/EXP-U51/scripts/render_pci_xml.py $T; }
for OPTS in "" "-o permissive=true" "-o no-strict-reset=true" "-o permissive=True" "-o permissive=false" "-o permissive=False" "-o no-strict-reset=false" "-o no_strict_reset=True" "-o permissive=0"; do
  echo "--- qvm-pci attach --persistent $T $DEV $OPTS"
  qvm-pci attach --persistent $T $DEV $OPTS; echo "rc=$?"
  qvm-device pci list $T
  echo "stored assignment:"; grep -A3 "00_05.0\|ident=\"00_05.0\"" /var/lib/qubes/qubes.xml | grep -B1 -A3 -E "option|00_05" | head -8
  echo "rendered by qubesd's template:"; render
  qvm-device pci unassign $T $DEV; echo "unassign rc=$?"
done
qvm-device pci list $T

