#!/bin/bash
set -euo pipefail

echo "=== HOST META ==="
echo "hostname: $(hostname)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "ksm_run: $(cat /sys/kernel/mm/ksm/run)"
echo "uname: $(uname -a)"
echo "gcc: $(gcc --version | head -n 1)"
echo "python3: $(python3 --version)"
echo "gdb: $(gdb --version | head -n 1)"

echo "=== XL BINARY AND LIBS ==="
XL_BIN="$(command -v xl)"
echo "xl: $XL_BIN"
ldd "$XL_BIN"
ls -la /usr/local/lib/libxenlight* /usr/lib/libxenlight* /usr/lib/x86_64-linux-gnu/libxenlight* 2>&1 || true
ls -la /usr/local/include/libxl.h /usr/include/libxl.h 2>&1 || true
file -L /usr/local/lib/libxenlight.so /usr/lib/libxenlight.so 2>&1 || true

echo "=== XL INFO ==="
xl info

echo "=== RUN DIR & XTF HVM64 CFG ==="
ls -la /var/run/xen 2>&1 || true
cat /opt/xtf/tests/example/test-hvm64-example.cfg 2>&1 || true

echo "=== BOOT PAUSED HVM64 TEST DOMAIN ==="
cat > /tmp/xl030-hvm.cfg <<'EOF'
name = "xl030-hvm"
type = "hvm"
memory = 128
vcpus = 1
kernel = "/opt/xtf/tests/example/test-hvm64-example"
device_model_version = "qemu-xen"
EOF

xl create -p /tmp/xl030-hvm.cfg
DOMID="$(xl domid xl030-hvm)"
echo "created domid=$DOMID"
ls -la /var/run/xen/
xenstore-ls "/local/domain/$DOMID" | head -n 40
xenstore-ls "/libxl/$DOMID" | head -n 40
ps -ef | grep -E "qemu|xl030" | grep -v grep || true

echo "=== NORMAL-USE xl -vvv list -l ==="
xl -vvv list -l "$DOMID" 2>&1 | head -n 80

xl destroy "$DOMID"
rm -f /tmp/xl030-hvm.cfg
echo "=== PROBE DONE ==="
