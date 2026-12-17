#!/bin/bash
set -u
L=ENTRY-GUI-AUDIO-20261217
D=/root/e2e/$L
LOG=$D/w05-live.log
VM=e2e-ega-mk
U=(runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority
   XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus)
mkdir -p "$D"

log() { echo "[$(date -u +%FT%T.%3NZ)] $*" | tee -a "$LOG"; }
bootid() { cat /proc/sys/kernel/random/boot_id; }

shot() {
    local tmp=/tmp/ega-w05-$1.png
    "${U[@]}" python3 - "$tmp" <<'PY'
import sys
import gi
gi.require_version('Gdk', '3.0')
from gi.repository import Gdk
root = Gdk.get_default_root_window()
pb = Gdk.pixbuf_get_from_window(root, 0, 0, root.get_width(), root.get_height())
pb.savev(sys.argv[1], 'png', [], [])
PY
    mv "$tmp" "$D/w05-$1.png"
    log "screenshot w05-$1.png sha256 $(sha256sum "$D/w05-$1.png" | cut -c1-16)"
}

start() {
    log "START boot_id $(bootid) ksm=$(cat /sys/kernel/mm/ksm/run)"
    rpm -q xfce4-panel libwnck3 xfwm4 gtk3 pango qubes-gui-daemon qubes-gui-dom0 | tee -a "$LOG"
    if ! flock -n /root/e2e/LOCK true; then log "LOCK busy, not starting"; exit 3; fi
    nohup flock -o /root/e2e/LOCK sleep 2700 >/dev/null 2>&1 &
    echo $! > "$D/lockholder.pid"
    sleep 1
    if flock -n /root/e2e/LOCK true; then log "lock holder did not take the lock"; exit 3; fi
    log "LOCK held by pid $(cat "$D/lockholder.pid")"
    echo "$(date -u +%FT%TZ) $L W05 START: throwaway qube $VM (fedora-44-xfce, no netvm); dom0 session unlocked for screenshots, locked again at END; no package change (boot_id $(bootid))" >> /root/e2e/SWAP.log
    qvm-create -C AppVM -t fedora-44-xfce -l orange --prop netvm= "$VM" 2>&1 | tee -a "$LOG"
    qvm-start "$VM" 2>&1 | tee -a "$LOG"
    qvm-run --pass-io "$VM" 'python3 -c "import gi; gi.require_version(\"Gtk\", \"3.0\"); from gi.repository import Gtk; print(\"qube gtk\", Gtk.get_major_version(), Gtk.get_minor_version(), Gtk.get_micro_version())"' 2>&1 | tee -a "$LOG"
    qvm-run --pass-io "$VM" 'cat > /tmp/w05-mk.py' < "$D/w05-mk.py"
    qvm-run --pass-io "$VM" 'DISPLAY=:0 nohup python3 /tmp/w05-mk.py 24 > /tmp/w05-mk.log 2>&1 < /dev/null & echo harness started' 2>&1 | tee -a "$LOG"
    local n=0 i
    for i in $(seq 1 120); do
        n=$("${U[@]}" xdotool search --name 'egamk-' 2>/dev/null | wc -l)
        [ "$n" -ge 22 ] && break
        sleep 1
    done
    log "dom0 windows named egamk-*: $n"
    sleep 8
    qvm-run --pass-io "$VM" 'cat /tmp/w05-mk.log' 2>&1 | tee -a "$LOG"
    local w
    for w in $("${U[@]}" xdotool search --name '^EGA<span' 2>/dev/null); do
        log "dom0 window $w"
        "${U[@]}" xprop -id "$w" WM_NAME _NET_WM_NAME _NET_WM_STATE _QUBES_VMNAME 2>&1 | tee -a "$LOG"
    done
    loginctl unlock-session 1
    sleep 3
    "${U[@]}" xfce4-screensaver-command --query 2>&1 | tee -a "$LOG"
    shot s1
}

click() {
    log "click at $1,$2"
    "${U[@]}" xdotool mousemove "$1" "$2" click 1
    sleep 2
    shot "$3"
}

end() {
    "${U[@]}" xdotool key Escape
    sleep 1
    qvm-run --pass-io "$VM" 'pkill -f w05-mk.py; echo harness stopped' 2>&1 | tee -a "$LOG"
    "${U[@]}" xfce4-screensaver-command --lock 2>&1 | tee -a "$LOG"
    sleep 3
    "${U[@]}" xfce4-screensaver-command --query 2>&1 | tee -a "$LOG"
    qvm-kill "$VM" 2>&1 | tee -a "$LOG"
    qvm-remove -f "$VM" 2>&1 | tee -a "$LOG"
    pkill -P "$(cat "$D/lockholder.pid")" sleep
    sleep 1
    if flock -n /root/e2e/LOCK true; then log "LOCK released"; else log "LOCK still held"; fi
    log "e2e-ega qubes left: $(qvm-ls --raw-list | grep -c '^e2e-ega-')"
    echo "$(date -u +%FT%TZ) $L W05 END: $VM removed, screen locked again, no package change (boot_id $(bootid))" >> /root/e2e/SWAP.log
    log "END boot_id $(bootid)"
}

case "${1:-}" in
    start) start ;;
    shot) shot "$2" ;;
    click) click "$2" "$3" "$4" ;;
    end) end ;;
    *) echo "usage: $0 start|shot NAME|click X Y NAME|end"; exit 2 ;;
esac
