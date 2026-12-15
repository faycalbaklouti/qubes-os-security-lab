#!/bin/bash
# Runs as "user" in the dom0 X session. usage: kp-shot.sh <variant: stock|patched>
# Focuses a window of the app qube and runs qubes-keepass-dom0.sh, as the
# README's FAQ describes ("sleep 5 && qubes-keepass-dom0.sh"), then presses
# Return in the rofi prompt if one appears.
V=$1; W=/var/tmp/k1a-kp; O=$W/out; APP=e2e-k1a-kpapp
q() { qvm-run -q -p "$APP" "$1"; }
ev() { echo "$(date +%s.%N) $*" >> /var/tmp/k1a-kp/events.log; }
timeout 5 xfce4-screensaver-command --deactivate >/dev/null 2>&1
q 'printf clipboard-before-test | DISPLAY=:0 xclip -selection clipboard >/dev/null 2>&1'
echo "app qube clipboard before: $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
WIN=$(timeout 10 xdotool search --name 'K1A KP APP' | head -1)
ev "title: $V qubes-keepass-dom0.sh"; ev "scripted focus: [$APP] K1A KP APP"; timeout 10 xdotool windowactivate --sync "$WIN"; sleep 1
echo "focused: $(timeout 5 xprop -root _NET_ACTIVE_WINDOW)"
echo "focused window: $(timeout 5 xprop -id "$WIN" _QUBES_VMNAME _QUBES_LABEL | tr '\n' ' ')"
echo "--- bash -x qubes-keepass-dom0.sh ($V)"
ev "command (keyboard shortcut): qubes-keepass-dom0.sh"
timeout 120 bash -x $W/$V/qubes-keepass-dom0.sh > $O/$V-trace.log 2>&1 &
SP=$!
R=""
for i in $(seq 1 30); do
  R=$(timeout 5 xdotool search --class rofi 2>/dev/null | head -1)
  [ -n "$R" ] && break
  kill -0 $SP 2>/dev/null || { sleep 1; R=$(timeout 5 xdotool search --class rofi 2>/dev/null | head -1); break; }
  sleep 0.5
done
sleep 2
timeout 10 gm import -window root "$O/$V-1-after-trigger.png"
if [ -n "$R" ]; then
  echo "rofi window from the vault appeared: $R $(timeout 5 xprop -id "$R" WM_CLASS _QUBES_VMNAME | tr '\n' ' ')"
  ev "scripted focus: rofi window"; timeout 5 xdotool windowactivate --sync "$R"; sleep 0.5; ev "keys: Return"; timeout 5 xdotool key Return
  sleep 2.5
  echo "app qube clipboard after Return: $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
  timeout 10 gm import -window root "$O/$V-2-after-return.png"
else
  echo "no rofi window appeared within 15 s"
  echo "app qube clipboard: $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
fi
wait $SP; echo "qubes-keepass-dom0.sh exit status: $?"
echo "--- trace"; cat $O/$V-trace.log
sleep 12
echo "app qube clipboard 12 s later (ini timeout = 10): $(q 'DISPLAY=:0 timeout 5 xclip -o -selection clipboard')"
