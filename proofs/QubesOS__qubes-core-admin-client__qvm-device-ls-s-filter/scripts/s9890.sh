#!/bin/bash
# qubes-issues#9890 listing commands (lane IF1); run before and after, then diff
echo "### host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) (nested Qubes OS 4.3.2 lab if1 on lab host, KSM on at L0)"
rpm -q qubes-core-admin-client python3-qubesadmin
for c in "qvm-pci ls -s work" "qvm-pci ls -s sys-net" "qvm-pci ls -s e2e-if1-pci" "qvm-pci ls -s dom0" "qvm-pci ls -s" "qvm-pci ls" "qvm-pci ls work" "qvm-block ls -s work" "qvm-block ls -s e2e-if1-blk" "qvm-block ls -s dom0" "qvm-block ls -s" "qvm-block ls" "qvm-usb ls -s work"; do
  echo "\$ $c"; $c 2>&1 | sed 's/ *$//'; echo "[exit status ${PIPESTATUS[0]}]"
done
