#!/bin/bash
set -euo pipefail
L=/root/completion-20261212/EXP-U65-ver
mkdir -p "$L"
exec > >(tee "$L/session-setup.log") 2>&1

echo "== $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"

qvm-shutdown --wait sys-firewall sys-net || true
echo 'user:<redacted>' | chpasswd

mkdir -p /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/99-lab-plasma.conf <<'CONF'
[Seat:*]
autologin-user=user
autologin-session=plasmax11
autologin-user-timeout=0
CONF

echo "=== pre-login user kde configs ==="
ls -la /home/user/.config/kwinrc /home/user/.config/kscreenlockerrc 2>&1 || true

systemctl restart lightdm

for i in $(seq 1 45); do
    if pgrep -u user -x kwin_x11 >/dev/null && pgrep -u user -f qrexec-policy-agent >/dev/null && pgrep -u user -f 'qvm-start-daemon.*--kde' >/dev/null; then
        echo "PLASMA_X11_READY after $((i*2))s"
        break
    fi
    sleep 2
done

sleep 5

echo "=== loginctl ==="
loginctl list-sessions --no-pager

echo "=== user session processes ==="
ps -fu user | grep -E "kwin|plasma|qrexec-policy-agent|qvm-start-daemon|qubes-|kscreenlocker" | grep -v grep || true

echo "=== X11 environment ==="
su - user -c 'DISPLAY=:0 xprop -root _NET_SUPPORTING_WM_CHECK _NET_DESKTOP_GEOMETRY _NET_CURRENT_DESKTOP' || true

echo "=== KWin supportInformation (focus/compositing excerpt) ==="
su - user -c 'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus qdbus-qt6 org.kde.KWin /KWin supportInformation' > "$L/kwin-support-info.txt" 2>&1 || \
su - user -c 'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus qdbus6 org.kde.KWin /KWin supportInformation' > "$L/kwin-support-info.txt" 2>&1 || \
su - user -c 'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus qdbus org.kde.KWin /KWin supportInformation' > "$L/kwin-support-info.txt" 2>&1 || true
grep -iE "KWin version|focus|compositing|x11|Wayland|Placement|Stealing|glVendor|glRenderer" "$L/kwin-support-info.txt" | head -40 || true

echo "=== stock kscreenlockerrc ==="
cat /home/user/.config/kscreenlockerrc 2>&1 || echo "(not present - using Plasma defaults)"
su - user -c 'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus kwriteconfig6 --file kscreenlockerrc --group Daemon --key Autolock false; kwriteconfig6 --file powerdevilrc --group AC --group Display --key TurnOffDisplayIdleTimeoutSec 0; DISPLAY=:0 xset s off -dpms' 2>&1 || true

qvm-prefs untrusted netvm "" || true
qvm-prefs vault netvm "" || true
qvm-features --unset untrusted gui-override-redirect 2>/dev/null || true
qvm-start untrusted vault

for i in $(seq 1 30); do
    if pgrep -fa "qubes-guid -N untrusted" >/dev/null && pgrep -fa "qubes-guid -N vault" >/dev/null; then
        break
    fi
    sleep 1
done

echo "=== qubes-guid processes ==="
pgrep -fa "qubes-guid" || true

echo "=== qrexec-policy-agent PID (untouched since login) ==="
pgrep -fa "qrexec-policy-agent" || true

echo "=== dom0 & untrusted Python/X11 tools check ==="
python3 -c 'import Xlib, PIL; print("dom0 Xlib+PIL OK")' 2>&1 || true
qvm-run -p -u user untrusted 'python3 -c "import Xlib; print(\"untrusted Xlib OK\")"; which gcc; rpm -q qubes-gui-agent qubes-core-agent libX11' 2>&1 || true

echo "=== xl info memory ==="
xl info | grep -E "total_memory|free_memory|xen_version"
echo "SESSION_SETUP_DONE $(date -u +%FT%TZ)"
