#!/bin/bash
# Runs inside a Fedora 44 container. For each window manager, starts it on
# Xvfb, opens one xterm with _QUBES_VMNAME/_QUBES_LABEL set, focuses it, and
# runs each variant of qubes-keepass-dom0.sh with qvm-check/qvm-run stubbed.
set -u
mkdir -p /stub
printf '#!/bin/sh\nexit 0\n' > /stub/qvm-check
printf '#!/bin/sh\necho "STUB qvm-run $*"\n' > /stub/qvm-run
chmod +x /stub/*
export PATH=/stub:$PATH
echo "versions: $(rpm -q xfwm4 i3 xprop xdotool xorg-x11-server-Xvfb | tr '\n' ' ')"
n=90
for wm in xfwm4 i3; do
  n=$((n+1)); export DISPLAY=:$n
  Xvfb :$n -screen 0 1024x768x24 >/dev/null 2>&1 & XP=$!
  sleep 2
  if [ $wm = i3 ]; then i3 -c /dev/null >/dev/null 2>&1 & else dbus-launch --exit-with-session xfwm4 --compositor=off >/dev/null 2>&1 & fi
  WP=$!
  for i in $(seq 50); do xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q 'window id' && break; sleep 0.2; done
  xterm -T app-window -e sleep 600 & TP=$!; sleep 2
  WIN=$(xdotool search --name app-window | head -1)
  xprop -id "$WIN" -f _QUBES_VMNAME 8s -set _QUBES_VMNAME work
  xprop -id "$WIN" -f _QUBES_LABEL 32c -set _QUBES_LABEL 3
  for i in $(seq 50); do xdotool windowactivate "$WIN" 2>/dev/null; xprop -root _NET_ACTIVE_WINDOW | grep -q "$(printf '0x%x' "$WIN")" && break; sleep 0.2; done
  echo "=== wm=$wm focused=$(printf '0x%x' "$WIN")"
  echo "root: $(xprop -root _NET_ACTIVE_WINDOW)"
  for v in "$@"; do
    echo "--- variant $v"
    bash -x "/work/work/$v/qubes-keepass-dom0.sh" 2>&1 | grep -E "^\+ local '?ID=|STUB qvm-run" || echo "(no qvm-run call)"
  done
  kill $TP $WP $XP 2>/dev/null; wait 2>/dev/null
done
