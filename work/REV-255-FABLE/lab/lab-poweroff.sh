#!/bin/bash
# lab-poweroff.sh: power the private lab's dom0 off and wait for QEMU to exit; its disks stay for a rerun
# (LW = work dir on the KVM host)
set -u
LW=${LW:?}
VM=/srv/e2e/rev255f/vm
echo "kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    "$LW/lab/d0.sh" 'rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"; qvm-ls --running --raw-list | tr "\n" " "; echo' || true
    "$LW/lab/d0.sh" 'qvm-shutdown --all --wait --timeout 120 >/dev/null 2>&1; sync; (sleep 2; systemctl poweroff) >/dev/null 2>&1 &' || true
    for _ in $(seq 1 90); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 2; done
    kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null && { echo "QEMU still running, stopping it"; kill "$(cat "$VM/qemu.pid")"; sleep 3; }
fi
rm -f "$VM/cm.sock"
pgrep -af 'qemu-system.*qubes-rev255f' | cut -c1-80 || echo "no lab QEMU running"
pgrep -af 'serial-proxy.py /srv/e2e/rev255f' | cut -c1-80 || echo "no serial proxy left"
ls -la "$VM"
echo LAB-POWEROFF-DONE
