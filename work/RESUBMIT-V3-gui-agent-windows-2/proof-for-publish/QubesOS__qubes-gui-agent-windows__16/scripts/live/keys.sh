#!/bin/bash
# keys.sh <dir> <vm>: (caller holds LOCK.display) type in the qube's Notepad, press F12 (sent as the test keycode), type again, then CapsLock and type
D=$1; VM=$2
sp=$(pgrep -u user -x xfce4-session | head -1)
envs=$(tr '\0' '\n' < /proc/$sp/environ | grep -E '^(DISPLAY|XAUTHORITY)=' | sed 's/^/export /;s/$/;/' | tr '\n' ' ')
X() { su user -s /bin/bash -c "$envs $*"; }
win() { w=$(X "timeout 5 xdotool search --onlyvisible --name 'Notepad'" | tail -1); [ -n "$w" ] || w=$(X "timeout 5 xdotool search --onlyvisible --name '$VM'" | tail -1); echo "$w"; }
ev() { echo "$(date -u +%T.%N) $*" | tee -a $D/events.log; }
wid=$(win); ev "window: $wid $(X "timeout 5 xdotool getwindowname $wid")"
X "timeout 5 xdotool windowactivate --sync $wid"; sleep 1
ev "type 'typed before F12. '"; X "timeout 20 xdotool type --delay 80 'typed before F12. '"
sleep 1; bash <run dir>/fullshot.sh $D/screen-1-before-f12.png "Notepad|$VM"
ev "key F12 (sent to the qube as the test keycode)"; X "timeout 5 xdotool key F12"
sleep 10; bash <run dir>/fullshot.sh $D/screen-2-after-f12.png "Notepad|$VM"
wid=$(win); ev "window after F12: '$wid' $(X "timeout 5 xdotool getwindowname $wid" 2>&1)"
[ -n "$wid" ] && X "timeout 5 xdotool windowactivate --sync $wid"; sleep 1
ev "type 'typed after F12. '"; X "timeout 20 xdotool type --delay 80 'typed after F12. '"
ev "key Caps_Lock, keys c a p s, key Caps_Lock"; X "timeout 5 xdotool key Caps_Lock"; sleep 1; X "timeout 10 xdotool key --delay 120 c a p s"; sleep 1; X "timeout 5 xdotool key Caps_Lock"
ev "type ' end'"; X "timeout 10 xdotool type --delay 80 ' end'"
sleep 2; bash <run dir>/fullshot.sh $D/screen-3-typed-after.png "Notepad|$VM"
ev "dom0 CapsLock LED after the run: $(X "timeout 5 xset q" | grep -o 'Caps Lock: *[a-z]*')"
