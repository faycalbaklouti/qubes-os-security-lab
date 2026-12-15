#!/bin/bash
# Test for qubes-keepass-dom0.sh: does the dom0 script find the focused qube?
# Real Xvfb + real window manager (xfwm4 = Qubes default, or i3) on Fedora 41.
# qvm-check / qvm-run are recording stubs (no Qubes here); the focused window
# carries the _QUBES_VMNAME/_QUBES_LABEL properties that qubes-guid sets.
# usage: kp-test.sh <path to qubes-keepass-dom0.sh> <xfwm4|i3>
S=${1:?script}; WM=${2:?wm}
Xvfb :5 -screen 0 1024x768x24 >/dev/null 2>&1 &
export DISPLAY=:5; sleep 1
dbus-uuidgen --ensure=/etc/machine-id 2>/dev/null; eval $(dbus-launch --sh-syntax 2>/dev/null)
if [ "$WM" = i3 ]; then
  mkdir -p /root/.config/i3; printf 'focus_follows_mouse no\n' > /root/.config/i3/config
  i3 -c /root/.config/i3/config >/tmp/wm.log 2>&1 &
else
  xfwm4 --compositor=off --sm-client-disable >/tmp/wm.log 2>&1 &
fi
sleep 2
xterm -T "[work] demo window" &
W=$(timeout 10 xdotool search --sync --class XTerm | head -1)
xprop -id $W -f _QUBES_VMNAME 8s -set _QUBES_VMNAME work
xprop -id $W -f _QUBES_LABEL 32c -set _QUBES_LABEL 3
xdotool windowfocus $W 2>/dev/null
for i in $(seq 1 50); do xprop -notype -root _NET_ACTIVE_WINDOW | grep -qi "$(printf '0x%x' $W)" && break; sleep 0.2; done
mkdir -p /stub; rm -f /tmp/calls.txt
for t in qvm-check qvm-run; do
  printf '#!/bin/sh\nprintf "%%s|" %s "$@" >> /tmp/calls.txt; echo >> /tmp/calls.txt\nexit 0\n' $t > /stub/$t; chmod +x /stub/$t
done
export PATH=/stub:$PATH
echo "wm=$WM $(rpm -q xfwm4 i3 2>/dev/null | grep -v 'not installed' | tr '\n' ' ')"
echo "root: $(xprop -root _NET_ACTIVE_WINDOW)"
echo "focused window: $(printf '0x%x' $W) $(xprop -id $W -notype _QUBES_VMNAME _QUBES_LABEL | tr '\n' ' ')"
bash "$S" >/tmp/out.txt 2>&1
echo "script rc=$?"
grep -E "^\+ (local ID|qvm-run)" /tmp/out.txt | sed 's/^/trace: /'
if grep -q "^qvm-run|.*|work|--trust-level|3|" /tmp/calls.txt 2>/dev/null; then
  echo "RESULT wm=$WM: PASS (qubes-keepass started for qube 'work', trust level 3)"
else
  echo "calls: $(cat /tmp/calls.txt 2>/dev/null | tr '\n' ' ')"
  echo "RESULT wm=$WM: FAIL (focused qube not detected, nothing happens)"
fi
