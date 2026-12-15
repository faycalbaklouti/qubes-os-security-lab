#!/bin/bash
# IF9 test for QubesOS/qubes-issues#10465 / #9430: does a VM's override-redirect popup show on top of the
# R4.3 lock screen? Nested Qubes OS 4.3.2 lab "if9" (KSM on at L0). Frames: QMP screendump of the VGA output.
set -u
RUN=${RUN:-stock}; OUT=/srv/qubes-lab/runs/IF9/t10465/$RUN; mkdir -p $OUT
exec > >(tee $OUT/run.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout ${T:-120} /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys: $*"; }
cap() { python3 /srv/qubes-lab/runs/IF9/framecap.py if9 $1 $OUT $2; }
echo "== $(ts) run=$RUN L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-gui-dom0 xfce4-screensaver xfwm4 xfce4-notifyd; echo "xfwm4 use_compositing: $(/root/if9/u xfconf-query -c xfwm4 -p /general/use_compositing 2>&1)"; echo "saver mode: $(/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode 2>&1)"; /root/if9/h guidargs e2e-if9-pop'
d0 'qvm-run e2e-if9-pop "pkill -f vm-popup.py" >/dev/null 2>&1; (qvm-run e2e-if9-pop "python3 /tmp/vm-popup.py 200 100" > /root/if9/popup-$RUN.log 2>&1 &); sleep 8; echo "$(date -u +%T) VM popup loop started: map every 200 ms, shown for 100 ms"'
echo "--- 1. unlocked desktop (popup should be visible about half the time)"; cap 6 unlocked
echo "--- 2. locked, default blank saver"
d0 '/root/if9/u xflock4; sleep 5; /root/if9/h saver; echo "override-redirect viewable windows, stacking order bottom to top:"; /root/if9/h winfo'
cap 40 locked-blank
keys shift; sleep 2; $QMP type 'qubeslab\n' >/dev/null; sleep 4; d0 '/root/if9/h saver'
echo "--- 3. locked, animated theme (floaters), as in the report"
d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode -s 2 && /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -n -a -t string -s screensavers-xfce-floaters 2>/dev/null || /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -a -t string -s screensavers-xfce-floaters; /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list; ls /usr/share/applications/screensavers/ 2>/dev/null | head'
d0 '/root/if9/u xflock4; sleep 5; /root/if9/h saver'
cap 40 locked-floaters
keys shift; sleep 2; $QMP type 'qubeslab\n' >/dev/null; sleep 4; d0 '/root/if9/h saver'
d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode -r; /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -r; qvm-run e2e-if9-pop "pkill -f vm-popup.py"; sleep 1; echo "popup loop stopped; maps logged: $(tail -1 /root/if9/popup-$RUN.log)"'
cat $OUT/*-summary.txt
echo "T10465_DONE $(ts)"
