#!/bin/bash
set -u
echo "dom0_hostname=$(hostname)"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
echo "=== uname ==="
uname -a
echo "=== xl info ==="
xl info
echo "=== xenconsoled.service ==="
systemctl show xenconsoled.service -p Id,ActiveState,SubState,Type,Restart,ExecStart,MainPID --no-pager
cat /etc/default/xencommons /etc/sysconfig/xencommons 2>/dev/null || true
cat /lib/systemd/system/xenconsoled.service /usr/lib/systemd/system/xenconsoled.service 2>/dev/null || true
echo "=== xenstored.service ==="
systemctl show xenstored.service -p Id,ActiveState,SubState,ExecStart,MainPID --no-pager
ps -ef | grep -E "xenconsoled|xenstored" | grep -v grep || true
echo "=== tools ==="
for b in gcc strace gdb perf python3 virsh libvirtd socat; do
    command -v "$b" || echo "MISSING: $b"
done
ls -la /usr/include/libxl.h /usr/lib/libxenlight* /usr/lib/x86_64-linux-gnu/libxenlight* 2>&1 || true
ldd /usr/sbin/xl | grep -E "xenlight|xenstore|pthread" || true
