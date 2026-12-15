#!/bin/bash
set -euo pipefail

BASE=/root/e2e/UNBLOCK-TRAY
STOCK_DIR=/root/e2e/L2/stock
PATCH_DIR=$BASE/rpms
SHOT_DIR=$BASE/shots
LOG_DIR=$BASE/logs
UWORK=/tmp/unblock-tray-user
VM=e2e-tray-app
mkdir -p "$SHOT_DIR" "$LOG_DIR"
rm -rf "$UWORK" "$SHOT_DIR"/*.png "$LOG_DIR"/*.log
mkdir -p "$UWORK/shots"
cp "$BASE/dom0_inspect_tray.py" "$UWORK/dom0_inspect_tray.py"
cp "$PATCH_DIR/libxcount.so" "$UWORK/libxcount.so"
chmod 0755 "$UWORK" "$UWORK/shots" "$UWORK/dom0_inspect_tray.py" "$UWORK/libxcount.so"
chown -R user:user "$UWORK"

# Acquire both dom0 package-swap LOCK and display LOCK.display
exec 8>/root/e2e/LOCK
exec 9>/root/e2e/LOCK.display
flock -w 600 8
flock -w 600 9

refresh_uenv() {
    SP=$(pgrep -u user -x xfce4-session | head -1)
    UENV=$(tr '\0' '\n' < /proc/$SP/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR)=' | tr '\n' ' ')
}
refresh_uenv

asuser() {
    runuser -u user -- env PATH=/usr/local/bin:/usr/bin:/bin $UENV "$@"
}

inspect_and_shot() {
    local label="$1"
    local png_name="${2:-}"
    if [ -n "$png_name" ]; then
        local tmp_png="$UWORK/shots/$png_name"
        rm -f "$tmp_png"
        asuser python3 "$UWORK/dom0_inspect_tray.py" --vm "$VM" --label "$label" --shot "$tmp_png"
        cp -f "$tmp_png" "$SHOT_DIR/$png_name"
        rm -f "$tmp_png"
    else
        asuser python3 "$UWORK/dom0_inspect_tray.py" --vm "$VM" --label "$label"
    fi
}

SWAPPED=0
cleanup() {
    set +e
    echo "=== [CLEANUP] Restoring stock qubes-gui-daemon & removing throwaway VM ==="
    rm -rf "$UWORK" /tmp/xcount-*.log
    if [ "$SWAPPED" -eq 1 ]; then
        rpm -Uvh --oldpackage --replacepkgs \
            "$STOCK_DIR"/qubes-gui-daemon-4.3.20-1.fc41.x86_64.rpm \
            "$STOCK_DIR"/qubes-gui-dom0-4.3.20-1.fc41.x86_64.rpm \
            "$STOCK_DIR"/qubes-gui-daemon-selinux-4.3.20-1.fc41.x86_64.rpm \
            "$STOCK_DIR"/qubes-audio-daemon-4.3.20-1.fc41.x86_64.rpm \
            "$STOCK_DIR"/qubes-audio-dom0-4.3.20-1.fc41.x86_64.rpm
        echo "$(date -u +%FT%TZ) UNBLOCK-TRAY END reverted to stock signed qubes-gui-daemon-4.3.20-1.fc41; rpm -V: $(rpm -V qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0 || true)" >> /root/e2e/SWAP.log
        SWAPPED=0
    fi
    if qvm-check -q "$VM" 2>/dev/null; then
        qvm-kill "$VM" 2>/dev/null || true
        sleep 1
        qvm-remove -f "$VM" 2>/dev/null || true
    fi
    echo "rpm -q after cleanup:"
    rpm -q qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0
    echo "rpm -V after cleanup:"
    rpm -V qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0 && echo "RPM_VERIFY_CLEAN"
}
trap cleanup EXIT

echo "=== [ENVIRONMENT] Bare-metal Qubes OS 4.3.2 dom0 ==="
echo "timestamp: $(date -u +%FT%TZ)"
echo "hostname: $(hostname)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "ksm_run: $(cat /sys/kernel/mm/ksm/run)"
echo "release: $(cat /etc/qubes-release)"
echo "kernel: $(uname -r)"
xl info | grep -E 'xen_version|xen_commandline' || true
asuser xfce4-panel --version || true
Xorg -version 2>&1 | head -n 4 || true
rpm -q qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0
rpm -V qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0 && echo "STOCK_RPM_VERIFY_CLEAN"

# Ensure clean VM state
if qvm-check -q "$VM" 2>/dev/null; then
    qvm-kill "$VM" 2>/dev/null || true
    qvm-remove -f "$VM" 2>/dev/null || true
fi

echo "=== [SETUP] Creating throwaway AppVM $VM (fedora-44-xfce, label=orange, netvm='', service network-manager=on) ==="
qvm-create --class AppVM --template fedora-44-xfce --label orange "$VM"
qvm-prefs "$VM" netvm ""
qvm-service "$VM" network-manager on
qvm-start "$VM"

# Install persistent guest tools in /rw/usrlocal/bin + rc.local dummy0 + XDG autostart entries
qvm-run -p -u root --no-gui "$VM" 'mkdir -p /rw/usrlocal/bin /rw/config && cat > /rw/usrlocal/bin/guest_tray_driver.py && chmod 0755 /rw/usrlocal/bin/guest_tray_driver.py' < "$BASE/guest_tray_driver.py"
qvm-run -p -u root --no-gui "$VM" 'cat > /rw/usrlocal/bin/guest_amp_vchan.c && gcc -O2 -Wall -Wextra -Werror -o /rw/usrlocal/bin/guest_amp_vchan /rw/usrlocal/bin/guest_amp_vchan.c -ldl' < "$BASE/guest_amp_vchan.c"

qvm-run -p -u root --no-gui "$VM" 'cat > /rw/config/rc.local && chmod 0755 /rw/config/rc.local && /rw/config/rc.local' << 'RCEOF'
#!/bin/sh
ip link show dummy0 >/dev/null 2>&1 || ip link add dummy0 type dummy
ip link set dummy0 up
ip addr replace 192.0.2.10/24 dev dummy0
systemctl start NetworkManager || true
nmcli dev set dummy0 managed yes >/dev/null 2>&1 || true
RCEOF

qvm-run -p -u user --no-gui "$VM" 'mkdir -p /home/user/.config/autostart && cat > /home/user/.config/autostart/e2e-gtk-tray.desktop' << 'DTEOF'
[Desktop Entry]
Type=Application
Name=E2E GTK StatusIcon Tray Driver
Exec=/usr/bin/python3 /rw/usrlocal/bin/guest_tray_driver.py
Terminal=false
X-GNOME-Autostart-enabled=true
DTEOF

wait_guest_state() {
    local expect="$1"
    for _ in $(seq 1 75); do
        st=$(qvm-run -p -u user --no-gui "$VM" 'cat /tmp/tray_state 2>/dev/null || true' </dev/null)
        if [[ "$st" == *"$expect"* ]]; then
            echo "  guest_state: $st"
            return 0
        fi
        sleep 0.2
    done
    echo "  guest_state_timeout (wanted $expect): $(qvm-run -p -u user --no-gui "$VM" 'cat /tmp/tray_state 2>/dev/null || true')" </dev/null
    return 1
}

wait_nm_applet() {
    for _ in $(seq 1 50); do
        nmp=$(qvm-run -p -u user --no-gui "$VM" 'pgrep -x nm-applet || true' | tr '\n' ' ' </dev/null)
        if [ -n "${nmp// /}" ]; then
            echo "  guest nm-applet running: pid=$nmp"
            return 0
        fi
        sleep 0.2
    done
    echo "  guest nm-applet not autostarted yet, launching inside guest X session..."
    qvm-run -p -u user "$VM" 'nohup nm-applet >/tmp/nm-applet.log 2>&1 </dev/null & sleep 0.5'
}

wait_panel_tray_owner() {
    local old_owner="${1:-}"
    for _ in $(seq 1 40); do
        cur=$(asuser python3 -c '
import ctypes, ctypes.util
xlib = ctypes.cdll.LoadLibrary(ctypes.util.find_library("X11"))
xlib.XOpenDisplay.argtypes = [ctypes.c_char_p]
xlib.XOpenDisplay.restype = ctypes.c_void_p
xlib.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
xlib.XInternAtom.restype = ctypes.c_ulong
xlib.XGetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
xlib.XGetSelectionOwner.restype = ctypes.c_ulong
d = xlib.XOpenDisplay(b":0")
a = xlib.XInternAtom(d, b"_NET_SYSTEM_TRAY_S0", 0)
print(hex(xlib.XGetSelectionOwner(d, a)))
')
        if [ "$cur" != "0x0" ] && [ "$cur" != "$old_owner" ]; then
            echo "  new _NET_SYSTEM_TRAY_S0 owner ready: $cur (was $old_owner)"
            return 0
        fi
        sleep 0.25
    done
    echo "  warning: panel tray owner poll ended at $cur (was $old_owner)"
}

run_tray_lifecycle() {
    local arm="$1"
    local mode="$2"
    echo ""
    echo "=================================================================="
    echo "=== LIFECYCLE TEST: arm=$arm trayicon_mode=$mode ==="
    echo "=================================================================="
    if [ "$mode" = "bg" ]; then
        qvm-features "$VM" gui-trayicon-mode bg
    else
        qvm-features --unset "$VM" gui-trayicon-mode 2>/dev/null || true
    fi

    # Full VM boot so XDG autostart launches nm-applet + guest_tray_driver.py right at VM startup
    qvm-shutdown --wait "$VM"
    qvm-start "$VM"
    local xid
    xid=$(qvm-prefs "$VM" xid)
    local gpid=""
    for _ in $(seq 1 30); do
        gpid=$(pgrep -u user -f "/usr/bin/qubes-guid.*-d $xid" | head -1 || true)
        [ -n "$gpid" ] && break
        sleep 0.2
    done
    echo "VM $VM xid=$xid qubes-guid pid=$gpid binary_sha256=$(sha256sum /usr/bin/qubes-guid | awk '{print $1}')"
    echo "guid-conf.$xid: $(tr '\n' ' ' < /var/run/qubes/guid-conf.$xid)"

    wait_guest_state "READY pattern_a"
    wait_nm_applet
    sleep 1.5
    inspect_and_shot "${arm}-${mode}-01-initial" "${arm}-${mode}-01-initial.png"

    # Step 2: Dynamic icon update (Pattern A -> Pattern B)
    qvm-run -p -u user --no-gui "$VM" 'echo "1 update_b" > /tmp/tray_cmd' </dev/null
    wait_guest_state "ACK 1 update_b"
    sleep 0.8
    inspect_and_shot "${arm}-${mode}-02-updated" "${arm}-${mode}-02-updated.png"

    # Step 3: Hide icon (set_visible(False))
    qvm-run -p -u user --no-gui "$VM" 'echo "2 hide" > /tmp/tray_cmd' </dev/null
    wait_guest_state "ACK 2 hide"
    sleep 0.8
    inspect_and_shot "${arm}-${mode}-03-hidden" "${arm}-${mode}-03-hidden.png"

    # Step 4: Re-show icon (Pattern C, set_visible(True))
    qvm-run -p -u user --no-gui "$VM" 'echo "3 reshow_c" > /tmp/tray_cmd' </dev/null
    wait_guest_state "ACK 3 reshow_c"
    sleep 1.0
    inspect_and_shot "${arm}-${mode}-04-reshown" "${arm}-${mode}-04-reshown.png"

    if [ "$mode" = "tint" ]; then
        # Step 5: Live dom0 XFCE panel restart (xfce4-panel -r)
        echo "--- Restarting dom0 xfce4-panel (xfce4-panel -r) under arm=$arm mode=$mode ---"
        local old_owner
        old_owner=$(asuser python3 -c '
import ctypes, ctypes.util
xlib = ctypes.cdll.LoadLibrary(ctypes.util.find_library("X11"))
xlib.XOpenDisplay.argtypes = [ctypes.c_char_p]; xlib.XOpenDisplay.restype = ctypes.c_void_p
xlib.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]; xlib.XInternAtom.restype = ctypes.c_ulong
xlib.XGetSelectionOwner.argtypes = [ctypes.c_void_p, ctypes.c_ulong]; xlib.XGetSelectionOwner.restype = ctypes.c_ulong
d = xlib.XOpenDisplay(b":0"); a = xlib.XInternAtom(d, b"_NET_SYSTEM_TRAY_S0", 0); print(hex(xlib.XGetSelectionOwner(d, a)))
')
        echo "panel_pid_before=$(pgrep -u user -x xfce4-panel | tr '\n' ' ') old_tray_owner=$old_owner"
        asuser xfce4-panel -r
        wait_panel_tray_owner "$old_owner"
        sleep 2.0
        echo "panel_pid_after=$(pgrep -u user -x xfce4-panel | tr '\n' ' ')"
        inspect_and_shot "${arm}-${mode}-05-panel-restart" "${arm}-${mode}-05-panel-restart.png"

        # Step 6: Full VM restart with zero manual guest intervention (pure XDG autostart on reboot)
        echo "--- Restarting VM $VM under arm=$arm mode=$mode (pure autostart check) ---"
        qvm-shutdown --wait "$VM"
        qvm-start "$VM"
        xid=$(qvm-prefs "$VM" xid)
        wait_guest_state "READY pattern_a"
        wait_nm_applet
        sleep 1.5
        inspect_and_shot "${arm}-${mode}-06-vm-restart" "${arm}-${mode}-06-vm-restart.png"
    fi
}

run_amplification_check() {
    local arm="$1"
    echo ""
    echo "=================================================================="
    echo "=== 4096x4096 PIXMAP AMPLIFICATION & is_docked==1 CHECK: arm=$arm ==="
    echo "=================================================================="
    qvm-features --unset "$VM" gui-trayicon-mode 2>/dev/null || true
    local xid
    xid=$(qvm-prefs "$VM" xid)

    # Stop stock guest GUI agent and dom0 qubes-guid for this VM so guest_amp_vchan speaks on port 6000
    qvm-run -p -u root --no-gui "$VM" 'systemctl stop qubes-gui-agent.service' </dev/null
    pkill -f "/usr/bin/qubes-guid.*-d $xid" 2>/dev/null || true
    sleep 1

    # Pass 1: Real setuid /usr/bin/qubes-guid as user (pure timing on KSM=0 + live XFCE panel pixel hash)
    qvm-run -p -u root --no-gui "$VM" '/rw/usrlocal/bin/guest_amp_vchan 3 30' > "$LOG_DIR/amp-guest-${arm}-pass1.log" 2>&1 </dev/null &
    local gjob=$!
    sleep 0.6
    asuser /usr/bin/qubes-guid -N "$VM" -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -v -v -C "/var/run/qubes/guid-conf.$xid" -d "$xid" -f > "$LOG_DIR/amp-guid-${arm}-pass1.log" 2>&1 &
    local djob=$!
    sleep 2.2
    inspect_and_shot "${arm}-amp-pass1-xfce-pixels"
    wait "$gjob" || true
    kill -TERM "$djob" 2>/dev/null || true
    wait "$djob" 2>/dev/null || true
    echo "--- Guest output (pass 1, real setuid /usr/bin/qubes-guid as user, 30x 24x24 on 4096x4096 dump) ---"
    cat "$LOG_DIR/amp-guest-${arm}-pass1.log"

    # Pass 2: Non-setuid copy of the exact installed /usr/bin/qubes-guid with LD_PRELOAD=libxcount.so (AT_SECURE=0)
    cp --no-preserve=mode /usr/bin/qubes-guid "$UWORK/qubes-guid-plain"
    chmod 0755 "$UWORK/qubes-guid-plain"
    rm -f "/tmp/xcount-${arm}.log"
    qvm-run -p -u root --no-gui "$VM" '/rw/usrlocal/bin/guest_amp_vchan 1 15' > "$LOG_DIR/amp-guest-${arm}-pass2.log" 2>&1 </dev/null &
    gjob=$!
    sleep 0.6
    env PATH=/usr/local/bin:/usr/bin:/bin $UENV XCOUNT_LOG="/tmp/xcount-${arm}.log" LD_PRELOAD="$UWORK/libxcount.so" \
        "$UWORK/qubes-guid-plain" -N "$VM" -c 0xf57900 -i /usr/share/icons/hicolor/128x128/devices/appvm-orange.png -l 2 -v -v -C "/var/run/qubes/guid-conf.$xid" -d "$xid" -f > "$LOG_DIR/amp-guid-${arm}-pass2.log" 2>&1 &
    djob=$!
    wait "$gjob" || true
    sleep 0.3
    kill -TERM "$djob" 2>/dev/null || true
    wait "$djob" 2>/dev/null || true
    rm -f "$UWORK/qubes-guid-plain"
    echo "--- Guest output & XCreatePixmap byte counter (pass 2, 5x unembedded 1024x1024 + 15x embedded 24x24 on 4096x4096 dump) ---"
    cat "$LOG_DIR/amp-guest-${arm}-pass2.log"
    cat "/tmp/xcount-${arm}.log" 2>/dev/null || true
    cp -f "/tmp/xcount-${arm}.log" "$LOG_DIR/xcount-${arm}.log" 2>/dev/null || true
    rm -f "/tmp/xcount-${arm}.log"
}

# 1. Run STOCK tests (tint, bg, amplification)
run_tray_lifecycle stock tint
run_tray_lifecycle stock bg
run_amplification_check stock

# 2. Swap to PATCHED qubes-gui-daemon 4.3.20-1.trayfix.fc41
echo ""
echo "=== [SWAP] Installing patched qubes-gui-daemon-4.3.20-1.trayfix.fc41 ==="
echo "$(date -u +%FT%TZ) UNBLOCK-TRAY START swap qubes-gui-daemon 4.3.20-1.fc41 -> 4.3.20-1.trayfix.fc41 (trayicon bounded pixmap + xfce panel e2e)" >> /root/e2e/SWAP.log
SWAPPED=1
rpm -Uvh --oldpackage --replacepkgs \
    "$PATCH_DIR"/qubes-gui-daemon-4.3.20-1.trayfix.fc41.x86_64.rpm \
    "$PATCH_DIR"/qubes-gui-dom0-4.3.20-1.trayfix.fc41.x86_64.rpm \
    "$PATCH_DIR"/qubes-gui-daemon-selinux-4.3.20-1.trayfix.fc41.x86_64.rpm \
    "$PATCH_DIR"/qubes-audio-daemon-4.3.20-1.trayfix.fc41.x86_64.rpm \
    "$PATCH_DIR"/qubes-audio-dom0-4.3.20-1.trayfix.fc41.x86_64.rpm
rpm -q qubes-gui-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-daemon qubes-audio-dom0

# 3. Run PATCHED tests (tint, bg, amplification)
run_tray_lifecycle patched tint
run_tray_lifecycle patched bg
run_amplification_check patched

echo ""
echo "=== [ALL TESTS COMPLETED — EXIT TRAP WILL NOW RESTORE STOCK & REMOVE VM] ==="
