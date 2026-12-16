#!/bin/bash
# Benchmark environment for QubesOS/qubes-core-admin#855 on a bare-metal Qubes OS 4.3 host.
# Creates throwaway qubes and loop-backed block devices, attaches some of them, and records the scale.
# Run in dom0 as root. Idempotent: re-running reuses what exists.
set -u
D=/root/e2e/PERF-855-BEN
mkdir -p "$D/logs" "$D/img"
TPL=$(qubes-prefs default_template)
BACK=e2e-p855-back
FRONTS="e2e-p855-f1 e2e-p855-f2 e2e-p855-f3 e2e-p855-f4 e2e-p855-f5 e2e-p855-f6 e2e-p855-f7 e2e-p855-f8"
N_BACK_LOOPS=6     # loop devices exposed by the backend qube (like a sys-usb with 6 block devices)
N_DOM0_LOOPS=2     # loop devices exposed by dom0

echo "== setup start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
for q in $BACK $FRONTS; do
    if ! qvm-check -q "$q" 2>/dev/null; then
        qvm-create --class AppVM --template "$TPL" --label gray --property netvm= "$q" || { echo "create $q failed"; exit 1; }
    fi
done
for q in $BACK $FRONTS; do
    qvm-start --skip-if-running "$q" || { echo "start $q failed"; exit 1; }
done

# backend qube: loop devices over files in /rw (survive restarts of the qube within this run)
qvm-run -u root -p "$BACK" "mkdir -p /rw/p855; for i in \$(seq 1 $N_BACK_LOOPS); do f=/rw/p855/disk\$i.img; [ -f \$f ] || truncate -s 32M \$f; losetup -j \$f | grep -q . || losetup -f \$f; done; losetup -a" \
    > "$D/logs/setup-backend-losetup.log" 2>&1
cat "$D/logs/setup-backend-losetup.log"

# dom0 loop devices
for i in $(seq 1 $N_DOM0_LOOPS); do
    f=$D/img/dom0disk$i.img
    [ -f "$f" ] || truncate -s 32M "$f"
    losetup -j "$f" | grep -q . || losetup -f "$f"
done
losetup -a | grep p855 || true

sleep 3   # let QubesDB pick the devices up
echo "== block devices exposed now:"
qvm-block ls

# attach: backend loop1..3 -> f1..f3 ; dom0 loop (first p855 one) -> f4
i=0
for q in e2e-p855-f1 e2e-p855-f2 e2e-p855-f3; do
    i=$((i+1))
    dev=$(qvm-run -u root -p "$BACK" "losetup -j /rw/p855/disk$i.img | cut -d: -f1 | xargs basename")
    if ! qvm-block ls "$q" 2>/dev/null | grep -q "$BACK:$dev"; then
        qvm-block attach "$q" "$BACK:$dev" || echo "attach $BACK:$dev -> $q failed"
    fi
done
d0=$(losetup -j "$D/img/dom0disk1.img" | cut -d: -f1 | xargs basename)
if ! qvm-block ls e2e-p855-f4 2>/dev/null | grep -q "dom0:$d0"; then
    qvm-block attach e2e-p855-f4 "dom0:$d0" || echo "attach dom0:$d0 -> f4 failed"
fi

echo "== scale:"
echo "qubes defined: $(qvm-ls --raw-list | wc -l)  running: $(qvm-ls --running --raw-list | wc -l)"
echo "block devices listed: $(qvm-block ls | tail -n +2 | wc -l)"
qvm-block ls
echo "pci devices: $(qvm-pci ls | tail -n +2 | wc -l)"
echo "== setup end $(date -u +%FT%TZ)"
