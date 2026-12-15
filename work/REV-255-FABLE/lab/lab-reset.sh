#!/bin/bash
# lab-reset.sh: power the private lab off and drop its disks, so that the next run starts from the base image
set -u
LW=${LW:?}
VM=/srv/e2e/rev255f/vm
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    "$LW/lab/d0.sh" 'qvm-shutdown --all --wait --timeout 120 >/dev/null 2>&1; sync; (sleep 2; systemctl poweroff) >/dev/null 2>&1 &' || true
    for _ in $(seq 1 90); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 2; done
    kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null && { echo "QEMU still running, stopping it"; kill "$(cat "$VM/qemu.pid")"; sleep 3; }
fi
rm -f "$VM/cm.sock" "$VM/rev255f.qcow2" "$VM/pool2.qcow2" "$VM/qemu.pid" "$VM"/*.sock "$VM"/com1-boot*.log
pgrep -af 'qemu-system.*qubes-rev255f' || echo "no lab QEMU running"
ls -la "$VM"
echo LAB-RESET-DONE
