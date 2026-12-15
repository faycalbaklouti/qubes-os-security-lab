#!/bin/bash
# Runs as "user" in the dom0 X session. usage: shot.sh <tag>
# Takes the screenshots the way the README's shortcuts do and records what
# the target qube received.
T=$1; Q=e2e-k1a-shot; O=/var/tmp/k1a-ss/out; S=/opt/qubes-screenshooter
q() { qvm-run -q -p "$Q" "$1"; }
# timestamped log of every scripted input, used for the video overlay
ev() { echo "$(date +%s.%N) $*" >> /var/tmp/k1a-ss/events.log; }
fetch() { # copy whatever arrived in the qube to $O/$T-$1-received-*.png and describe it
  local n=0
  for f in $(q 'ls ~/QubesIncoming/dom0/ 2>/dev/null'); do
    n=$((n+1)); q "cat ~/QubesIncoming/dom0/$f" > "$O/$T-$1-received.png"
    echo "  received in qube: ~/QubesIncoming/dom0/$f ($(file -b "$O/$T-$1-received.png" | cut -d, -f2 | tr -d ' ')), metadata marker present: $(grep -aq secret-metadata-marker "$O/$T-$1-received.png" && echo yes || echo no)"
    # show the received file on the real screen, opened inside the qube
    ev "scripted: open the received file in the qube (ristretto)"
    qvm-run -q "$Q" "ristretto ~/QubesIncoming/dom0/$f" >/dev/null 2>&1 &
    sleep 4; timeout 10 gm import -window root "$O/$T-$1-received-opened-in-qube.png"
    q 'pkill -x ristretto' >/dev/null 2>&1; sleep 1
  done
  [ $n = 0 ] && echo "  received in qube: nothing"
  q 'rm -rf ~/QubesIncoming/dom0'
}
timeout 5 xfce4-screensaver-command --deactivate >/dev/null 2>&1
q 'rm -rf ~/QubesIncoming/dom0'
W=$(timeout 10 xdotool search --name 'K1A TEST WINDOW' | head -1)
ev "scripted focus: [$Q] K1A TEST WINDOW"; timeout 10 xdotool windowactivate --sync "$W"; timeout 5 xdotool windowraise "$W"; sleep 1
echo "active window: $(timeout 5 xprop -notype -root _NET_ACTIVE_WINDOW | cut -d'#' -f2) = $(timeout 5 xprop -id "$W" -notype _QUBES_VMNAME WM_NAME | tr '\n' ' ')"
echo "client size (dom0 xwininfo, if present): $(timeout 5 xwininfo -id "$W" 2>/dev/null | awk '/Width:/{w=$2}/Height:/{h=$2}END{print w"x"h}')"
echo "--- active-vm: xfce4-screenshooter -m -w -o $S/send-screenshot-to-active-vm"
# The script ends with "exec qvm-run ... xclip", which stays open while the
# qube's xclip owns the clipboard, so xfce4-screenshooter is not waited for.
ev "command (Print shortcut): xfce4-screenshooter -m -w -o send-screenshot-to-active-vm"
timeout 120 xfce4-screenshooter -m -w -o $S/send-screenshot-to-active-vm > "$O/$T-active.stderr" 2>&1 &
SP=$!
for i in $(seq 1 40); do
  [ -n "$(q 'ls ~/QubesIncoming/dom0/ 2>/dev/null')" ] && break
  kill -0 $SP 2>/dev/null || break
  sleep 0.5
done
sleep 1.5
timeout 10 gm import -window root "$O/$T-active-desktop.png"
sleep 2
sed 's/^/  stderr: /' "$O/$T-active.stderr"
fetch active
echo "  qube clipboard targets: $(q 'DISPLAY=:0 timeout 5 xclip -o -sel c -t TARGETS 2>&1 | tr "\n" " "')"
pkill -f "^/usr/bin/python3 /usr/bin/qvm-run -q -- $Q printf" && echo "  (stopped the qvm-run left waiting on the qube's xclip)"
wait $SP 2>/dev/null
sleep 9
echo "--- chosen-vm: $S/send-screenshot-to-chosen-vm <image with a metadata comment>, qube picked in the zenity list"
gm convert -size 120x80 xc:blue -comment secret-metadata-marker "$O/region-$T.png"
( sleep 3; Z=$(timeout 10 xdotool search --sync --name 'Screenshot to VM' | head -1); ev "scripted focus: zenity list"; timeout 5 xdotool windowactivate --sync "$Z"; ev "typed: $Q"; timeout 5 xdotool type --delay 50 "$Q"; sleep 0.5; ev "keys: Return"; timeout 5 xdotool key Return ) &
ev "command (as Ctrl+Print would run it): send-screenshot-to-chosen-vm <test image>"
timeout 120 $S/send-screenshot-to-chosen-vm "$O/region-$T.png" > "$O/$T-chosen.stderr" 2>&1 &
SP=$!
for i in $(seq 1 60); do
  [ -n "$(q 'ls ~/QubesIncoming/dom0/ 2>/dev/null')" ] && break
  kill -0 $SP 2>/dev/null || break
  sleep 0.5
done
sleep 1.5
timeout 10 gm import -window root "$O/$T-chosen-desktop.png"
sleep 2
wait %1 2>/dev/null
grep -v -E "dconf|^$|please wait" "$O/$T-chosen.stderr" | sed 's/^/  stderr: /'
fetch chosen
pkill -f "^/usr/bin/python3 /usr/bin/qvm-run -q -- $Q printf" && echo "  (stopped the qvm-run left waiting on the qube's xclip)"
wait $SP 2>/dev/null
rm -f "$O/region-$T.png"
sleep 9
