#!/bin/bash
exec 2>&1
echo "=== EXP-U51 teardown-inventory $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
qvm-ls --raw-data -O name,class,state | grep -E 'e2e-exp-u51|sys-gui' ; echo "--- pools"; qvm-pool list; echo "--- assigned pci"; qvm-device pci list 2>/dev/null | grep -v -E '^\s*$' | awk '$3!=""' | head; echo "--- crypttab"; cat /etc/crypttab; echo "--- /etc/lvm/devices/system.devices lines: $(grep -c -v '^#' /etc/lvm/devices/system.devices 2>/dev/null)"; ls /root/completion-20261212/EXP-U51/logs | wc -l
