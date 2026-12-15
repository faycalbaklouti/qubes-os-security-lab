#!/bin/bash
# IF9 test for QubesOS/qubes-issues#8225: does the desktop show through the lock screen while the display
# configuration changes (mode switch, output off/on, as with a monitor hotplug or a KVM switch)?
# Nested Qubes OS 4.3.2 lab "if9" (KSM on at L0), one virtual VGA output; frames from QMP screendump.
set -u
OUT=/srv/qubes-lab/runs/IF9/t8225; mkdir -p $OUT
exec > >(tee $OUT/run.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout ${T:-120} /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys: $*"; }
echo "== $(ts) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q xfce4-screensaver xfwm4 xorg-x11-server-Xorg; /root/if9/u xrandr | head -3'
d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode -r 2>/dev/null; /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -r 2>/dev/null; /root/if9/u xflock4 2>/dev/null; sleep 5; /root/if9/h saver'
python3 /srv/qubes-lab/runs/IF9/framecap.py if9 75 $OUT locked-xrandr nonblack &
CAP=$!
sleep 5
d0 'U=/root/if9/u; O=$($U xrandr | awk "/ connected/{print \$1; exit}"); for i in 1 2 3; do date -u "+%T.%3N mode 1024x768"; $U xrandr --output $O --mode 1024x768; sleep 4; date -u "+%T.%3N mode 1280x800"; $U xrandr --output $O --mode 1280x800; sleep 4; done; for i in 1 2 3; do date -u "+%T.%3N output off"; $U xrandr --output $O --off; sleep 4; date -u "+%T.%3N output on (auto)"; $U xrandr --output $O --auto; sleep 4; done; /root/if9/u xrandr | head -3; /root/if9/h saver; /root/if9/h winfo | tail -4'
wait $CAP
keys shift; sleep 2; $QMP type 'qubeslab\n' >/dev/null; sleep 4; d0 '/root/if9/h saver; /root/if9/u xrandr | head -3'
$QMP screendump $OUT/after-unlock.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/after-unlock.ppm').save('$OUT/after-unlock.png')" && rm -f $OUT/after-unlock.ppm
cat $OUT/*-summary.txt
echo "T8225_DONE $(ts)"
