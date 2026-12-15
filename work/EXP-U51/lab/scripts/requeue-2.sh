#!/bin/bash
exec 2>&1
echo "=== EXP-U51 requeue-2 $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
systemctl stop u51-12-custom-persist.service u51-100-kernels.service 2>&1; qvm-kill e2e-exp-u51-cp 2>/dev/null; sleep 5; qvm-remove -f e2e-exp-u51-cp 2>&1 | tail -1; qvm-ls --raw-data -O name | grep -c e2e-exp-u51-cp; mv /root/completion-20261212/EXP-U51/logs/12-custom-persist.log /root/completion-20261212/EXP-U51/logs/12-custom-persist-attempt1.log 2>/dev/null; rm -f /root/completion-20261212/EXP-U51/logs/100-kernels.log; ls /root/completion-20261212/EXP-U51/logs | grep -E "^(12|100|82)"
