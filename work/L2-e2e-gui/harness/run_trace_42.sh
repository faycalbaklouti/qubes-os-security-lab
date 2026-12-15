#!/bin/bash
set -euo pipefail

wait_clean_desktop() {
  DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority python3 - << 'WPY'
import time
from Xlib import display, X
d = display.Display()
r = d.screen().root
end = time.time() + 14.0
while time.time() < end:
    extra = []
    for c in r.query_tree().children:
        at = c.get_attributes()
        if at.map_state == X.IsViewable and not at.override_redirect:
            g = c.get_geometry()
            if not ((g.width == 1280 and g.height == 800) or (g.width == 1280 and g.height == 31)):
                extra.append((hex(c.id), g.width, g.height, g.x, g.y))
    if not extra:
        break
    time.sleep(0.4)
WPY
}

echo "=== Trace 42: Live Qubes OS 4.3.2 dom0 :0 stock qubes-guid ICCCM border clipping & title-bar coverage (P4-01) pre-fix vs post-fix & qvm-features workaround ==="
echo "Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
cat /etc/qubes-release
uname -r
rpm -q xen-hypervisor qubes-gui-daemon qubes-gui-dom0 qubes-core-dom0 qubes-core-admin-client xfwm4 xorg-x11-server-Xorg
rpm -V qubes-gui-daemon && echo "RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN (0 modified files)"
sha256sum /usr/bin/qubes-guid \
  /var/tmp/t42/qubes-guid.plain-v4318-post-p4 \
  /var/tmp/t42/qubes-guid.rpm-v4320 \
  /var/tmp/t42/qubes-guid.plain-v4320-post-p4 \
  /var/tmp/t42/t42_guest_icccm \
  /var/tmp/t42/t42_dom0_measure.py

echo ""
echo "=== [1. Start isolated red AppVM t42-gui-vm (fedora-44-xfce, netvm='', label=red)] ==="
if ! qvm-check t42-gui-vm >/dev/null 2>&1; then
  qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" t42-gui-vm
fi
qvm-features --unset t42-gui-vm gui-override-redirect >/dev/null 2>&1 || true
qvm-prefs t42-gui-vm memory 400
qvm-prefs t42-gui-vm maxmem 1500
qvm-prefs t42-gui-vm qrexec_timeout 360
qvm-start --skip-if-running t42-gui-vm
DOMID=$(qvm-prefs t42-gui-vm xid)
echo "t42-gui-vm running: domid=$DOMID label=$(qvm-prefs t42-gui-vm label) netvm=$(qvm-prefs t42-gui-vm netvm)"
qvm-run --pass-io -u root --no-gui t42-gui-vm "cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm && sha256sum /tmp/t42_guest_icccm && rpm -q qubes-gui-agent kernel-qubes-vm" < /var/tmp/t42/t42_guest_icccm
qvm-run --pass-io -u root --no-gui t42-gui-vm "systemctl stop qubes-gui-agent.service"
sleep 2
echo "--- Default auto-generated /var/run/qubes/guid-conf.$DOMID ---"
cat "/var/run/qubes/guid-conf.$DOMID"
wait_clean_desktop

echo ""
echo "=== [2. PRE-FIX Run 1: Stock installed /usr/bin/qubes-guid (qubes-gui-daemon-4.3.18-1.fc41, current)] ==="
python3 /var/tmp/t42/t42_dom0_measure.py t42-gui-vm "$DOMID" /usr/bin/qubes-guid run1-stock-v4318 /var/tmp/t42/shots 5

echo ""
echo "=== [3. POST-FIX Run 2: Patched qubes-guid.plain-v4318-post-p4 (v4.3.18 + revised P4)] ==="
python3 /var/tmp/t42/t42_dom0_measure.py t42-gui-vm "$DOMID" /var/tmp/t42/qubes-guid.plain-v4318-post-p4 run2-post-v4318 /var/tmp/t42/shots 5

echo ""
echo "=== [4. PRE-FIX Run 3: Official signed qubes-gui-daemon-4.3.20-1.fc41 RPM binary (current-testing / security-testing)] ==="
python3 /var/tmp/t42/t42_dom0_measure.py t42-gui-vm "$DOMID" /var/tmp/t42/qubes-guid.rpm-v4320 run3-stock-v4320 /var/tmp/t42/shots 5

echo ""
echo "=== [5. POST-FIX Run 4: Patched qubes-guid.plain-v4320-post-p4 (v4.3.20 + revised P4)] ==="
python3 /var/tmp/t42/t42_dom0_measure.py t42-gui-vm "$DOMID" /var/tmp/t42/qubes-guid.plain-v4320-post-p4 run4-post-v4320 /var/tmp/t42/shots 5

echo ""
echo "=== [6. WORKAROUND Run 5: Live qvm-features gui-override-redirect=disabled via /usr/bin/qvm-start-daemon & stock /usr/bin/qubes-guid] ==="
qvm-features t42-gui-vm gui-override-redirect disabled
echo "qvm-features t42-gui-vm gui-override-redirect => $(qvm-features t42-gui-vm gui-override-redirect)"
wait_clean_desktop
python3 /var/tmp/t42/t42_dom0_measure.py t42-gui-vm "$DOMID" QVM_START_DAEMON run5-workaround-qvm-features /var/tmp/t42/shots 5

echo ""
echo "=== [7. Screenshot archive & temporary VM cleanup / stock integrity check] ==="
ls -lh /var/tmp/t42/shots/
tar -C /var/tmp/t42/shots -I "zstd -19" -cf /var/tmp/t42/shots.tar.zst .
sha256sum /var/tmp/t42/shots.tar.zst
qvm-shutdown --wait t42-gui-vm || qvm-kill t42-gui-vm || true
qvm-remove -f t42-gui-vm
rpm -V qubes-gui-daemon && echo "POST_TEST_RPM_VERIFY_STOCK_QUBES_GUI_DAEMON: CLEAN"
sha256sum /usr/bin/qubes-guid
echo "TRACE_42_COMPLETE"
