#!/bin/bash
# Removes everything the benchmark created on the host: throwaway qubes, dom0 loop devices and images.
set -u
D=/root/e2e/PERF-855-BEN
BOOT=$(cat /proc/sys/kernel/random/boot_id)
for q in e2e-p855-f1 e2e-p855-f2 e2e-p855-f3 e2e-p855-f4 e2e-p855-f5 e2e-p855-f6 e2e-p855-f7 e2e-p855-f8 e2e-p855-back e2e-p855-net; do
    qvm-check -q "$q" 2>/dev/null || continue
    for dev in $(qvm-block ls "$q" 2>/dev/null | tail -n +2 | awk '{print $1}'); do
        qvm-block detach "$q" "$dev" 2>/dev/null
    done
    qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null
    qvm-remove -f "$q"
done
for f in $D/img/*.img; do
    [ -f "$f" ] || continue
    for l in $(losetup -j "$f" | cut -d: -f1); do losetup -d "$l"; done
    rm -f "$f"
done
echo "left: $(qvm-ls --raw-list | grep -c e2e-p855) qubes, $(losetup -a | grep -c p855) loop devices"
echo "$(date -u +%FT%TZ) PERF-855-BEN NOTE END: throwaway qubes e2e-p855-* removed ($(qvm-ls --raw-list | grep -c e2e-p855) left), dom0 loop images removed, installed $(rpm -q qubes-core-dom0), rpm -V exit=$(rpm -V qubes-core-dom0 >/dev/null 2>&1; echo $?) (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
