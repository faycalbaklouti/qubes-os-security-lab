#!/bin/bash
# IF9 #10465 part 2: (a) dom0 notifications through the default notification proxy while locked;
# (b) the same VM popup test with this qube's qubes-guid restarted with --screensaver-name xfce4-screensaver.
set -u
OUT=/srv/qubes-lab/runs/IF9/t10465/guid-ab; mkdir -p $OUT
exec > >(tee $OUT/run.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout ${T:-120} /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys: $*"; }
cap() { python3 /srv/qubes-lab/runs/IF9/framecap.py if9 $1 $OUT $2 ${3:-magenta}; }
lock() { d0 '/root/if9/u xflock4 2>/dev/null; sleep 5; /root/if9/h saver'; }
unlock() { keys shift; sleep 2; $QMP type 'qubeslab\n' >/dev/null; sleep 4; d0 '/root/if9/h saver'; }
echo "== $(ts) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-gui-dom0 qubes-notification-daemon xfce4-notifyd; qvm-run -p e2e-if9-pop "systemctl --user is-active qubes-notification-agent.service; rpm -q qubes-notification-agent 2>/dev/null || true"'
echo "--- a. VM notifications through the default proxy (shown by dom0 xfce4-notifyd), blank lock screen"
d0 '(qvm-run e2e-if9-pop "for i in \$(seq 1 120); do notify-send \"VM NOTIFICATION \$i\" \"private message body\"; sleep 0.3; done" >/dev/null 2>&1 &); sleep 3; echo "notify-send loop started"'
sleep 3; shot() { $QMP screendump $OUT/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/$1.ppm').save('$OUT/$1.png')" && rm -f $OUT/$1.ppm && echo "$(ts) full-screen capture: $1.png"; }
shot a-notification-unlocked
lock
cap 30 a-notify-locked-blank nonblack
unlock
d0 'qvm-run e2e-if9-pop "pkill -f notify-send; true" >/dev/null 2>&1; sleep 2; echo stopped'
echo "--- b. restart this qube's qubes-guid with --screensaver-name xfce4-screensaver (same other arguments)"
d0 'set -x; args=$(pgrep -a qubes-guid | grep -E -- "-N e2e-if9-pop( |$)" | head -1 | cut -d" " -f3-); echo "old args: $args"; pkill -f -- "qubes-guid -N e2e-if9-pop "; sleep 2; /root/if9/u /usr/bin/qubes-guid $args --screensaver-name xscreensaver --screensaver-name xfce4-screensaver; sleep 3; pgrep -a qubes-guid | grep -- "-N e2e-if9-pop"'
d0 'qvm-run e2e-if9-pop "pkill -f vm-popup.py" >/dev/null 2>&1; (qvm-run e2e-if9-pop "python3 /tmp/vm-popup.py 200 100" >/dev/null 2>&1 &); sleep 8; echo "VM popup loop started"'
cap 6 b-unlocked
lock; d0 '/root/if9/h winfo | tail -5'
cap 40 b-locked-blank
unlock
d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode -n -t int -s 2; /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -n -a -t string -s screensavers-xfce-floaters; echo "mode=$(/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode) themes=$(/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list | tr "\n" " ")"'
lock; shot b-floaters-locked
cap 40 b-locked-floaters
unlock
d0 'qvm-run e2e-if9-pop "pkill -f vm-popup.py" >/dev/null 2>&1; echo stopped'
cat $OUT/*-summary.txt
echo "GUIDAB_DONE $(ts)"
