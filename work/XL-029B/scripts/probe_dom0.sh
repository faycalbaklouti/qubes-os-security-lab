#!/bin/bash
set -euo pipefail

echo "dom0_hostname=$(hostname)"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
echo "=== uname ==="
uname -a
echo "=== gcc ==="
gcc --version | head -n 1
echo "=== gdb ==="
gdb --version | head -n 1 || true
echo "=== xl info ==="
xl info
echo "=== ldd xl ==="
ldd "$(command -v xl)"
echo "=== libxenlight & headers ==="
ls -la /usr/lib/libxenlight* /usr/lib/libxenctrl* /usr/lib/libxenevtchn* /usr/lib/libxenstore* 2>&1 || true
ls -la /usr/include/libxl* /usr/include/xenevtchn* /usr/include/xenstore* /usr/include/xenctrl* 2>&1 || true
echo "=== boot & kernel ==="
ls -la /boot/
echo "=== xen daemons ==="
ps aux | grep -E "xenstored|xenconsoled" | grep -v grep || true
echo "=== /opt/xtf ==="
ls -la /opt/xtf/include/xtf/ /opt/xtf/tests/example/ 2>&1 || true
echo "=== XTF normal-use baseline ==="
/opt/xtf/xtf-runner --results-mode=logfile test-pv64-example
/opt/xtf/xtf-runner --results-mode=logfile test-hvm64-example
