#!/bin/bash
set -euo pipefail

# Mock Qubes init functions & qubesdb-read in container
mkdir -p /usr/lib/qubes/init /var/run/lightdm/root /run/qubes-service /etc/X11
touch /run/qubes-service/guivm-vnc
cat > /usr/lib/qubes/init/functions << 'FEOF'
qsvc() { [ -e "/run/qubes-service/$1" ]; }
FEOF
cat > /usr/bin/qubesdb-read << 'QEOF'
#!/bin/sh
exit 1
QEOF
chmod +x /usr/bin/qubesdb-read

# Start Xvfb :0 with auth cookie at /var/run/lightdm/root/:0
mcookie_val="0123456789abcdef0123456789abcdef"
xauth -f /var/run/lightdm/root/:0 add :0 . "$mcookie_val"
Xvfb :0 -auth /var/run/lightdm/root/:0 -screen 0 1024x768x24 >/dev/null 2>&1 &
XPID=$!
trap "kill $XPID 2>/dev/null || true; pkill -x x11vnc 2>/dev/null || true" EXIT
sleep 1

echo "CustomAdminXorgConf" > /etc/X11/xorg.conf
cp /repos/qubes-gui-agent-linux/appvm-scripts/etc/X11/xorg-qubes-x11vnc.conf.template /etc/X11/xorg-qubes-x11vnc.conf.template

echo "=== [PRE-FIX] Stock qubes-run-x11vnc ==="
cp /repos/qubes-gui-agent-linux/appvm-scripts/usrbin/qubes-run-x11vnc /usr/bin/qubes-run-x11vnc
chmod +x /usr/bin/qubes-run-x11vnc
# stub sysfs gntalloc write inside container
sed -i "s|> /sys/module/xen_gntalloc/parameters/limit|> /tmp/gntalloc_limit|" /usr/bin/qubes-run-x11vnc

/usr/bin/qubes-run-x11vnc pre
/usr/bin/qubes-run-x11vnc
sleep 1.5
ss -tlnp | grep 5900 || true

# Check RFB handshake on non-loopback container IP!
NON_LO_IP=$(ip -4 -o addr show scope global | awk "{print \$4}" | cut -d/ -f1 | head -n1)
NON_LO_IP=${NON_LO_IP:-127.0.0.2}
python3 - "$NON_LO_IP" << 'PY'
import socket, sys
ip = sys.argv[1]
s = socket.create_connection((ip, 5900), timeout=3)
banner = s.recv(12)
s.sendall(b"RFB 003.008\n")
sec = s.recv(16)
print(f"[PRE-FIX] Connected to {ip}:5900! banner={banner!r} security_types={list(sec)} (1 == SecurityType None / NO AUTH!)")
s.close()
PY

# Simulate unclean lightdm restart (pre runs again, then post)
/usr/bin/qubes-run-x11vnc pre
/usr/bin/qubes-run-x11vnc post
echo "[PRE-FIX] Restored /etc/X11/xorg.conf first line: $(head -n1 /etc/X11/xorg.conf)"
echo "[PRE-FIX] Orphaned x11vnc processes still running after post: $(pgrep -c x11vnc || true)"
pkill -9 x11vnc 2>/dev/null || true
sleep 0.5
