#!/bin/bash
# K3 helper for the live Qube Settings firewall test on bare-metal host dom0 (run as root).
# usage: k3.sh <cmd> [args]   all actions are logged to $D/run.log
set -u
V=${V:-e2e-k3-fw}
D=/root/e2e/K3
S=$D/shots
mkdir -p $S
U=(runuser -u user -- env DISPLAY=:0 XAUTHORITY=$D/xauth
   DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000)
log() { echo "$(date -u +%H:%M:%S) $*" | tee -a $D/run.log; }
x() { (cd /tmp && timeout 15 "${U[@]}" "$@"); }
win() { x xdotool search --name "$V" 2>/dev/null | head -1; }

cmd=$1; shift
case $cmd in
fw)
    log "\$ qvm-firewall $V list   # ${1:-}   (now: $(date -u +%T), epoch $(date +%s))"
    qvm-firewall $V list 2>&1 | tee -a $D/run.log
    ;;
reset)
    qvm-firewall $V reset
    qvm-firewall $V add accept dsthost=${FW_HOST:-qubes-os.org}
    qvm-firewall $V add accept specialtarget=dns
    qvm-firewall $V add accept proto=icmp
    qvm-firewall $V add drop
    qvm-firewall $V del --rule-no 0
    log "reset $V to: limited (${FW_HOST:-qubes-os.org}, dns, icmp, drop)"
    ;;
open)
    log "\$ qubes-vm-settings --tab firewall $V   (as user on :0)"
    systemd-run -q --collect --uid=1000 --gid=1000 --working-directory=/tmp \
        -E DISPLAY=:0 -E XAUTHORITY=$D/xauth -E XDG_RUNTIME_DIR=/run/user/1000 \
        -E DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
        -p StandardOutput=append:$D/gui-stderr.log -p StandardError=append:$D/gui-stderr.log \
        qubes-vm-settings --tab firewall $V
    for _ in $(seq 60); do w=$(win); [ -n "$w" ] && break; sleep 1; done
    [ -z "${w:-}" ] && { log "window did not appear"; exit 1; }
    sleep 2
    x xdotool windowmove $w 80 60
    # keep our own window on top so other tests windows cannot cover it
    x wmctrl -i -r $w -b add,above
    x xdotool windowactivate --sync $w
    sleep 1
    log "window $w open: $(x xdotool getwindowname $w); geometry $(x xdotool getwindowgeometry $w | tr '\n' ' ')"
    ;;
click)  # click X Y relative to the window's client area origin
    w=$(win); [ -z "$w" ] && { log "no window"; exit 1; }
    x xdotool windowactivate --sync $w
    x xdotool mousemove --window $w "$1" "$2" click 1
    log "click at window+($1,$2) ${3:-}"
    sleep 1
    ;;
key)
    w=$(win); x xdotool windowactivate --sync $w; x xdotool key --window $w "$@"; log "key $*"; sleep 1
    ;;
state)
    w=$(win); if [ -n "$w" ]; then log "window $w still open"; else log "no Qube Settings window for $V"; fi
    ;;
shot)   # shot NAME: full root capture, then crop around the settings window
    f=$S/$1-full.png
    w=$(win); [ -n "$w" ] && { x xdotool windowactivate --sync $w; x xdotool windowraise $w; sleep 1; }
    x /usr/bin/gm import -window root png:- > $f
    w=$(win)
    if [ -n "$w" ]; then
        eval "$(x xdotool getwindowgeometry --shell $w)"
        # include the title bar drawn by the window manager
        gm convert $f -crop $((WIDTH+12))x$((HEIGHT+40))+$((X-6))+$((Y-34)) +repage $S/$1.png
    else
        cp $f $S/$1.png
    fi
    log "screenshot $S/$1.png ($(gm identify -format '%wx%h' $S/$1.png)) sha256 $(sha256sum < $S/$1.png | cut -c1-16)"
    ;;
fullshot)   # fullshot NAME: the whole root window of :0, no crop
    mkdir -p $D/screen
    x /usr/bin/gm import -window root png:- > $D/screen/$1.png
    log "full-screen screenshot screen/$1.png ($(gm identify -format %wx%h $D/screen/$1.png)) sha256 $(sha256sum < $D/screen/$1.png | cut -c1-16)"
    ;;
rec-start)  # root-window frames, about 2 per second, as the desktop user
    rm -rf /tmp/k3frames; mkdir -p /tmp/k3frames; touch /tmp/k3frames/.rec; cp $D/rec.sh /tmp/k3frames/; chown -R user: /tmp/k3frames
    systemd-run -q --collect --unit=k3-rec --uid=1000 --gid=1000 --working-directory=/tmp \
        -E DISPLAY=:0 -E XAUTHORITY=$D/xauth /bin/bash /tmp/k3frames/rec.sh
    log "recording started (root-window frames to /tmp/k3frames)"
    ;;
rec-stop)
    rm -f /tmp/k3frames/.rec; sleep 2
    log "recording stopped: $(ls /tmp/k3frames/*.png | wc -l) frames"
    ;;
*) echo "unknown $cmd"; exit 2 ;;
esac
