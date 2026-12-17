#!/bin/bash
# PERF-855-BEN, R4.4 lab p855: benchmark scene in dom0 (run as root). Idempotent.
# Running qubes: the system qubes (and the preloaded disposable) and four throwaway frontends; sys-usb exposes the 50 USB storage
# devices hot-plugged from the host (usb-devices.py add); three of them are attached to frontends.
set -u
D=/root/p855
mkdir -p "$D/logs"
TPL=$(qubes-prefs default_template)
FRONTS="e2e-p855-f1 e2e-p855-f2 e2e-p855-f3 e2e-p855-f4"
echo "== setup start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for q in $FRONTS; do
    qvm-check -q "$q" 2>/dev/null || qvm-create --class AppVM --template "$TPL" --label gray --property netvm= "$q" || { echo "create $q failed"; exit 1; }
done
for q in $FRONTS; do
    qvm-start --skip-if-running "$q" || { echo "start $q failed"; exit 1; }
done
for i in $(seq 1 120); do
    n=$(qvm-block ls sys-usb 2>/dev/null | grep -c '^sys-usb:sd')
    [ "$n" -ge 50 ] && break
    sleep 2
done
echo "sys-usb block devices: $n"
# attach sda, sdb, sdc of sys-usb to f1..f3
i=0
for dev in sda sdb sdc; do
    i=$((i+1))
    qvm-block ls "e2e-p855-f$i" 2>/dev/null | grep -q "sys-usb:$dev" || qvm-block attach "e2e-p855-f$i" "sys-usb:$dev" || echo "attach sys-usb:$dev -> f$i failed"
done
echo "== scale:"
echo "qubes defined: $(qvm-ls --raw-list | wc -l)  running: $(qvm-ls --running --raw-list | wc -l) ($(qvm-ls --running --raw-list | tr '\n' ' '))"
echo "block devices listed: $(qvm-block ls | tail -n +2 | wc -l)  usb devices: $(qvm-usb ls | tail -n +2 | wc -l)  pci devices: $(qvm-pci ls | tail -n +2 | wc -l)"
qvm-block ls | grep -E 'e2e-p855' || true
echo "== setup end $(date -u +%FT%TZ)"
