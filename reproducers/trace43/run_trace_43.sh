#!/bin/bash
set -euo pipefail

XVNC_PID=""
WATCHER_PID=""

cleanup_t43() {
  set +e
  if [ -n "$XVNC_PID" ] && kill -0 "$XVNC_PID" 2>/dev/null; then
    kill -TERM "$XVNC_PID" 2>/dev/null
    wait "$XVNC_PID" 2>/dev/null
  fi
  rm -f /var/run/qubes/shm.id.99 /tmp/.X99-lock /tmp/.X11-unix/X99 2>/dev/null
  if qvm-check t43-gui-vm >/dev/null 2>&1; then
    pkill -9 -f "qubes-guid.*-N t43-gui-vm" 2>/dev/null
    qvm-shutdown --wait t43-gui-vm >/dev/null 2>&1 || qvm-kill t43-gui-vm >/dev/null 2>&1
    qvm-remove -f t43-gui-vm >/dev/null 2>&1
  fi
  if [ -n "$WATCHER_PID" ]; then
    kill -CONT "$WATCHER_PID" 2>/dev/null
  fi
}
trap cleanup_t43 EXIT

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

pkill -f xfce4-screensaver 2>/dev/null || true
runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority bash -c "xset s off -dpms && xset dpms force on"

echo "=== Trace 43: Live Qubes OS 4.3.2 dom0 official qubes-gui-daemon-4.3.20-1.fc41 verification: (A) #11316/QSB-128 popup border on :0, (B) gui-override-redirect=disabled workaround on 4.3.20 (P4-01), and (C) P4-02 short _NET_WORKAREA on isolated Xvnc :99 ==="
echo "Date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
cat /etc/qubes-release
uname -r
rpm -q xen-hypervisor qubes-gui-daemon qubes-gui-dom0 qubes-core-dom0 qubes-core-admin-client qubes-db-dom0 xfwm4 xorg-x11-server-Xorg tigervnc-server-minimal
rpm -V qubes-gui-daemon qubes-gui-dom0 qubes-db-dom0 && echo "PRE_TEST_RPM_VERIFY_DOM0: CLEAN (0 modified files in qubes-gui-daemon, qubes-gui-dom0, qubes-db-dom0)"

echo ""
echo "=== [0. Official Qubes R4.3 PGP signature verification & side-by-side extraction (leaving /usr untouched)] ==="
rpm -K -v /var/tmp/t43/rpms/qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm /var/tmp/t43/rpms/qubes-gui-dom0-4.3.20-1.fc41.x86_64.rpm
rm -rf /var/tmp/t43/v4320-rpm /var/tmp/t43/shots
mkdir -p /var/tmp/t43/v4320-rpm /var/tmp/t43/shots
(cd /var/tmp/t43/v4320-rpm && rpm2cpio /var/tmp/t43/rpms/qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm | cpio -idm --quiet)
chmod 0755 /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid /var/tmp/t43/qubes-guid.plain-v4318-post-p4 /var/tmp/t43/qubes-guid.plain-v4320-post-p4
sha256sum \
  /usr/bin/qubes-guid \
  /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid \
  /var/tmp/t43/qubes-guid.plain-v4318-post-p4 \
  /var/tmp/t43/qubes-guid.plain-v4320-post-p4 \
  /var/tmp/t43/t43_guest_popup_and_p402 \
  /var/tmp/t43/t42_guest_icccm \
  /var/tmp/t43/t43_dom0_suite.py

echo ""
echo "=== [1. Create isolated throwaway red AppVM t43-gui-vm (fedora-44-xfce, netvm='', label=red)] ==="
if qvm-check t43-gui-vm >/dev/null 2>&1; then
  qvm-kill t43-gui-vm >/dev/null 2>&1 || true
  qvm-remove -f t43-gui-vm
fi
qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm="" t43-gui-vm
qvm-features --unset t43-gui-vm gui-override-redirect >/dev/null 2>&1 || true
qvm-prefs t43-gui-vm memory 400
qvm-prefs t43-gui-vm maxmem 1500
qvm-prefs t43-gui-vm qrexec_timeout 360
qvm-start t43-gui-vm
DOMID=$(qvm-prefs t43-gui-vm xid)
echo "t43-gui-vm running: domid=$DOMID label=$(qvm-prefs t43-gui-vm label) netvm=$(qvm-prefs t43-gui-vm netvm)"

WATCHER_PID=$(pgrep -f "qvm-start-daemon --all" || true)
if [ -n "$WATCHER_PID" ]; then
  kill -STOP "$WATCHER_PID"
fi

qvm-run --pass-io -u root --no-gui t43-gui-vm \
  "cat > /tmp/t43_guest_popup_and_p402 && chmod 0755 /tmp/t43_guest_popup_and_p402" \
  < /var/tmp/t43/t43_guest_popup_and_p402
qvm-run --pass-io -u root --no-gui t43-gui-vm \
  "cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm" \
  < /var/tmp/t43/t42_guest_icccm
qvm-run --pass-io -u root --no-gui t43-gui-vm \
  "sha256sum /tmp/t43_guest_popup_and_p402 /tmp/t42_guest_icccm && rpm -q qubes-gui-agent && uname -r"
# Stop guest qubes-gui-agent and stub qubes.SetMonitorLayout inside throwaway t43-gui-vm so qvm-start-daemon returns immediately
qvm-run --pass-io -u root --no-gui t43-gui-vm \
  "systemctl stop qubes-gui-agent.service && printf '#!/bin/sh\ncat >/dev/null\nexit 0\n' > /etc/qubes-rpc/qubes.SetMonitorLayout && chmod 0755 /etc/qubes-rpc/qubes.SetMonitorLayout" </dev/null
sleep 1
wait_clean_desktop

echo ""
echo "=== [2. PART A (#11316 / QSB-128 on live dom0 :0): Stock 4.3.18-1.fc41 vs Official Signed 4.3.20-1.fc41 override_redirect=1 popup border] ==="
echo "--- [A1. Stock installed /usr/bin/qubes-guid (4.3.18-1.fc41, 9eb7fd93...)] ---"
python3 /var/tmp/t43/t43_dom0_suite.py part_a t43-gui-vm "$DOMID" /usr/bin/qubes-guid partA-stock-v4318 /var/tmp/t43/shots/partA-01-stock-v4318-qsb128-pre-0of1264.png
wait_clean_desktop

echo ""
echo "--- [A2. Official Qubes-signed qubes-gui-daemon-4.3.20-1.fc41 (dbc92861...)] ---"
python3 /var/tmp/t43/t43_dom0_suite.py part_a t43-gui-vm "$DOMID" /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid partA-official-v4320 /var/tmp/t43/shots/partA-02-official-v4320-qsb128-post-1264of1264.png
wait_clean_desktop

echo ""
echo "=== [3. PART B (08-MEDIUM / P4-01 workaround on official signed 4.3.20-1.fc41 on live dom0 :0)] ==="
echo "--- [B0. Verify exact qubes-gui-dom0 / qvm-start-daemon argv & guid-conf mechanism + qubes-guid CLI flags] ---"
/var/tmp/t43/v4320-rpm/usr/bin/qubes-guid --help 2>&1 | grep -E "override-redirect|config" || true
python3 - << 'QSDPY'
import qubesadmin
from qubesadmin.tools.qvm_start_daemon import DAEMONLauncher, retrieve_gui_daemon_options, serialize_gui_daemon_options
app = qubesadmin.Qubes()
vm = app.domains["t43-gui-vm"]
vm.features["gui-override-redirect"] = "disabled"
guivm = app.domains[vm.guivm]
opts = retrieve_gui_daemon_options(vm, guivm)
cfg = serialize_gui_daemon_options(opts)
launcher = DAEMONLauncher(app=app, enabled_services=["guivm"], vm_names=["t43-gui-vm"], kde=False)
argv = launcher.common_guid_args(vm) + ["-d", str(vm.xid)]
print("qvm-start-daemon retrieve_gui_daemon_options =>", opts)
print("qvm-start-daemon common_guid_args argv       =>", argv)
del vm.features["gui-override-redirect"]
QSDPY

echo ""
echo "--- [B1. Control: Official signed 4.3.20-1.fc41 WITHOUT workaround (gui-override-redirect unset, 5 trials)] ---"
qvm-features --unset t43-gui-vm gui-override-redirect >/dev/null 2>&1 || true
python3 /var/tmp/t43/t43_dom0_suite.py part_b t43-gui-vm "$DOMID" DIRECT /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid partB-01-v4320-default /var/tmp/t43/shots 5
wait_clean_desktop

echo ""
echo "--- [B2. Workaround: Official signed 4.3.20-1.fc41 WITH 'qvm-features t43-gui-vm gui-override-redirect disabled' via qvm_start_daemon (-C guid-conf, 5 trials)] ---"
qvm-features t43-gui-vm gui-override-redirect disabled
echo "qvm-features t43-gui-vm gui-override-redirect => $(qvm-features t43-gui-vm gui-override-redirect)"
python3 /var/tmp/t43/t43_dom0_suite.py part_b t43-gui-vm "$DOMID" QVM_START_DAEMON_BIN /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid partB-02-v4320-workaround-qvm-features /var/tmp/t43/shots 5
wait_clean_desktop

echo ""
echo "--- [B3. Direct CLI flag equivalent: Official signed 4.3.20-1.fc41 WITH '--override-redirect=disabled' argv flag (5 trials)] ---"
qvm-features --unset t43-gui-vm gui-override-redirect >/dev/null 2>&1 || true
python3 /var/tmp/t43/t43_dom0_suite.py part_b t43-gui-vm "$DOMID" CLI_FLAG /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid partB-03-v4320-cli-flag - 5
wait_clean_desktop

echo ""
echo "=== [4. PART C (47-MEDIUM / P4-02 short _NET_WORKAREA on isolated dom0 Xvnc :99 with shmoverride.so)] ==="
DOM0_WA_BEFORE=$(DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP)
SHM0_STAT_BEFORE=$(stat -c "%i %Y %a %U:%G" /var/run/qubes/shm.id.0)
echo "dom0 :0 root properties BEFORE Part C:"
echo "$DOM0_WA_BEFORE"
echo "dom0 :0 shm.id.0 stat BEFORE Part C: $SHM0_STAT_BEFORE"

rm -f /var/run/qubes/shm.id.99 /tmp/.X99-lock /tmp/.X11-unix/X99
LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so /usr/bin/Xvnc :99 -SecurityTypes None -geometry 1024x768 -depth 24 -nolisten tcp >/var/tmp/t43/xvnc99.log 2>&1 &
XVNC_PID=$!
for i in $(seq 1 40); do
  if [ -S /tmp/.X11-unix/X99 ] && [ -f /var/run/qubes/shm.id.99 ]; then
    break
  fi
  sleep 0.1
done
chgrp qubes /var/run/qubes/shm.id.99
chmod 0660 /var/run/qubes/shm.id.99
ls -la /var/run/qubes/shm.id.99
grep "shmoverride:" /var/tmp/t43/xvnc99.log || true

echo ""
echo "--- [C1. Plain stock installed 4.3.18-1.fc41 (/usr/bin/qubes-guid, 9eb7fd93...)] ---"
python3 /var/tmp/t43/t43_dom0_suite.py part_c t43-gui-vm "$DOMID" /usr/bin/qubes-guid partC-01-plain-stock-v4318

echo ""
echo "--- [C2. Plain official signed 4.3.20-1.fc41 (/var/tmp/t43/v4320-rpm/usr/bin/qubes-guid, dbc92861...)] ---"
python3 /var/tmp/t43/t43_dom0_suite.py part_c t43-gui-vm "$DOMID" /var/tmp/t43/v4320-rpm/usr/bin/qubes-guid partC-02-plain-official-v4320

echo ""
echo "--- [C3. Final Dec-08 F1-revised 4.3.18+P4 (/var/tmp/t43/qubes-guid.plain-v4318-post-p4, 770320de...)] ---"
python3 /var/tmp/t43/t43_dom0_suite.py part_c t43-gui-vm "$DOMID" /var/tmp/t43/qubes-guid.plain-v4318-post-p4 partC-03-f1-revised-v4318-post-p4

echo ""
echo "--- [C4. Final Dec-08 F1-revised 4.3.20+P4 (/var/tmp/t43/qubes-guid.plain-v4320-post-p4, ed519714...)] ---"
python3 /var/tmp/t43/t43_dom0_suite.py part_c t43-gui-vm "$DOMID" /var/tmp/t43/qubes-guid.plain-v4320-post-p4 partC-04-f1-revised-v4320-post-p4

kill -TERM "$XVNC_PID" 2>/dev/null || true
wait "$XVNC_PID" 2>/dev/null || true
XVNC_PID=""
rm -f /var/run/qubes/shm.id.99 /tmp/.X99-lock /tmp/.X11-unix/X99

DOM0_WA_AFTER=$(DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority xprop -root _NET_WORKAREA _NET_CURRENT_DESKTOP)
SHM0_STAT_AFTER=$(stat -c "%i %Y %a %U:%G" /var/run/qubes/shm.id.0)
echo ""
echo "dom0 :0 root properties AFTER Part C:"
echo "$DOM0_WA_AFTER"
echo "dom0 :0 shm.id.0 stat AFTER Part C: $SHM0_STAT_AFTER"
[ "$DOM0_WA_BEFORE" = "$DOM0_WA_AFTER" ] && [ "$SHM0_STAT_BEFORE" = "$SHM0_STAT_AFTER" ] && echo "DOM0_DISPLAY_0_ISOLATION_VERIFIED: UNTOUCHED"

echo ""
echo "=== [5. Screenshot manifest, throwaway VM cleanup & stock dom0 RPM integrity check] ==="
(cd /var/tmp/t43/shots && sha256sum *.png | sort -k2 > SHA256SUMS.txt && cat SHA256SUMS.txt)
tar -C /var/tmp/t43/shots -I "zstd -19" -cf /var/tmp/t43/shots.tar.zst .
sha256sum /var/tmp/t43/shots.tar.zst

qvm-shutdown --wait t43-gui-vm || qvm-kill t43-gui-vm || true
qvm-remove -f t43-gui-vm
if [ -n "$WATCHER_PID" ]; then
  kill -CONT "$WATCHER_PID" 2>/dev/null || true
  WATCHER_PID=""
fi
rpm -V qubes-gui-daemon qubes-gui-dom0 qubes-db-dom0 && echo "POST_TEST_RPM_VERIFY_DOM0: CLEAN (0 modified files in qubes-gui-daemon, qubes-gui-dom0, qubes-db-dom0)"
sha256sum /usr/bin/qubes-guid
echo "TRACE_43_COMPLETE"
