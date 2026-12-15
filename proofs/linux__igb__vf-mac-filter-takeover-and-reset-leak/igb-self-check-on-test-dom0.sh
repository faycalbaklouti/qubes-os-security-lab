#!/bin/bash
# Read-only: the "Am I affected?" loop of the igb advisory, run in a dom0 that has no igb card.
echo "# host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kernel=$(uname -r)"
echo "--- is the igb driver loaded?"
ls -d /sys/bus/pci/drivers/igb 2>&1
echo "--- loop"
for pf in /sys/bus/pci/drivers/igb/*:*:*.*; do
  [ -e "$pf/sriov_numvfs" ] || continue
  echo "$(basename "$pf") sriov_numvfs=$(cat "$pf/sriov_numvfs")"
done
echo "loop done"
