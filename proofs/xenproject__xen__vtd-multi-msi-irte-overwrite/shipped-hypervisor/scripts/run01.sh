#!/bin/bash
# run01.sh <tag>: run dm01.py in dom0 and keep its output with the run header
set -u
TAG=${1:?tag}
L=<lab>; D0=$L/d0; OUT=$L/logs/run01-$TAG.log
exec > >(tee -a "$OUT") 2>&1
echo "=== run 01 ($TAG): two-vector MSI remapping entries requested by sys-usb's stub domain ==="
echo "L0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)"
timeout 60 $D0 'cat > /root/lab/dm01.py' < $L/dm01.py
timeout 120 $D0 'echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"; xl dmesg | grep -m1 "Xen version"; sha256sum /boot/xen-4.19.6.gz /root/lab/dm01.py; xl info | grep -E "^xen_commandline"; xl list | grep -E "sys-usb|Domain-0"; lspci -vv -s 00:11.0 | grep -E "MSI: |MSI-X: "; lspci -k -s 00:1f.2 | grep driver'
timeout 600 $D0 'python3 /root/lab/dm01.py'
echo "RUN01_DONE $(date -u +%FT%TZ)"
