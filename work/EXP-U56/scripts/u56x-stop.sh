#!/bin/sh
set -u
L=u56x
F=/srv/e2e/$L/vm/mux/ssh_config
ssh -F $F dom0 'cat /proc/sys/kernel/random/boot_id; xl dmesg | grep -i -E "VMX: Supported|Paging-Write|EPT|Tertiary|HAP" | head -20; xl list | grep -c e2e-exp-u56 || true' > /srv/e2e/$L/vmx-features.txt 2>&1
scp -q -F $F dom0:/root/e2e-exp-u56-xtf/out-4.22.0-all-pvh.log /srv/e2e/$L/ 2>/dev/null
ssh -F $F dom0 'rm -rf /root/e2e-exp-u56-xtf; qvm-shutdown --all --wait --timeout 300; systemctl poweroff' 2>&1 | tail -3
systemctl --user stop dom0-mux@$L 2>/dev/null
i=0
while [ -f /srv/e2e/$L/vm/qemu.pid ] && kill -0 "$(cat /srv/e2e/$L/vm/qemu.pid)" 2>/dev/null && [ $i -lt 60 ]; do sleep 5; i=$((i+1)); done
if [ -f /srv/e2e/$L/vm/qemu.pid ] && kill -0 "$(cat /srv/e2e/$L/vm/qemu.pid)" 2>/dev/null; then
    echo "QEMU still running after 300 s, quitting via QMP"
    python3 /srv/e2e/scripts/qmp.py /srv/e2e/$L/vm/qmp.sock quit 2>&1 | tail -1
    sleep 5
fi
pgrep -f "qubes-$L" >/dev/null && echo "QEMU-STILL-RUNNING" || echo "QEMU-GONE"
echo "STOP-SCRIPT-END $(date -u +%FT%TZ)"
