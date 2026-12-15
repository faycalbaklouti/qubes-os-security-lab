#!/bin/bash
exec 2>&1
echo "=== EXP-U51 110-ffox-clone $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
qvm-clone debian-13-xfce e2e-exp-u51-ffox && qvm-prefs e2e-exp-u51-ffox qrexec_timeout 600 && qvm-prefs e2e-exp-u51-ffox memory 1500 && qvm-prefs e2e-exp-u51-ffox maxmem 0 && qvm-ls --raw-data -O name,class e2e-exp-u51-ffox
