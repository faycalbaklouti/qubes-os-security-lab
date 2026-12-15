#!/bin/bash
set -euo pipefail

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

mcookie_val="0123456789abcdef0123456789abcdef"
xauth -f /var/run/lightdm/root/:0 add :0 . "$mcookie_val"
Xvfb :0 -auth /var/run/lightdm/root/:0 -screen 0 1024x768x24 >/dev/null 2>&1 &
XPID=$!
trap "kill $XPID 2>/dev/null || true; pkill -x x11vnc 2>/dev/null || true" EXIT
sleep 1

echo "CustomAdminXorgConf" > /etc/X11/xorg.conf
cp /repos/qubes-gui-agent-linux/appvm-scripts/etc/X11/xorg-qubes-x11vnc.conf.template /etc/X11/xorg-qubes-x11vnc.conf.template

echo "=== [POST-FIX] Patched qubes-run-x11vnc ==="
cp /work/repo-f05/appvm-scripts/usrbin/qubes-run-x11vnc /usr/bin/qubes-run-x11vnc
chmod +x /usr/bin/qubes-run-x11vnc
sed -i "s|> /sys/module/xen_gntalloc/parameters/limit|> /tmp/gntalloc_limit|" /usr/bin/qubes-run-x11vnc

/usr/bin/qubes-run-x11vnc pre
/usr/bin/qubes-run-x11vnc >/tmp/x11vnc.log 2>&1
sleep 1.5
ss -tlnp | grep 5900 || true

NON_LO_IP=$(ip -4 -o addr show scope global | awk "{print \$4}" | cut -d/ -f1 | head -n1)
NON_LO_IP=${NON_LO_IP:-127.0.0.2}
python3 - "$NON_LO_IP" << 'PY'
import socket, sys
ip = sys.argv[1]
# 1. Non-loopback interface MUST be refused!
try:
    s = socket.create_connection((ip, 5900), timeout=2)
    s.close()
    print(f"[POST-FIX] ERROR: {ip}:5900 still reachable!")
    sys.exit(1)
except ConnectionRefusedError:
    print(f"[POST-FIX] External {ip}:5900 REFUSED (ConnectionRefusedError) as expected!")

# 2. Loopback localhost:5900 (used by qubes.ConnectTCP) MUST succeed!
s = socket.create_connection(("127.0.0.1", 5900), timeout=2)
banner = s.recv(12)
s.close()
assert banner.startswith(b"RFB ")
print(f"[POST-FIX] Loopback 127.0.0.1:5900 (qubes.ConnectTCP regression) SUCCEEDED! banner={banner!r}")
PY

# Simulate unclean lightdm restart (pre runs again, then post)
/usr/bin/qubes-run-x11vnc pre
/usr/bin/qubes-run-x11vnc post
sleep 0.5
echo "[POST-FIX] Restored /etc/X11/xorg.conf first line: $(head -n1 /etc/X11/xorg.conf)"
echo "[POST-FIX] Orphaned x11vnc processes still running after post: $(pgrep -c x11vnc || true)"
test "$(head -n1 /etc/X11/xorg.conf)" = "CustomAdminXorgConf"
test "$(pgrep -c x11vnc || true)" = "0"
echo "[POST-FIX] Finding 05 ALL CHECKS PASSED!"
