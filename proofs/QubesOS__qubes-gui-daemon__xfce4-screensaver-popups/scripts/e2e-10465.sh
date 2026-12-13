#!/bin/bash
# End-to-end test for QubesOS/qubes-issues#10465: a qube's popup windows drawn on top of the R4.3 lock screen.
# Private nested Qubes OS 4.3.2 lab "if9" on lab host (QEMU/KVM, KSM on at L0). Keys and frames go through QMP;
# frames are full-screen screendumps of the lab's VGA output, counted for the qube's magenta test popup.
set -u
OUT=${OUT:-/srv/qubes-lab/runs/IF9/proof-10465}
QMP="/srv/e2e/scripts/qmp.py if9"
mkdir -p $OUT/screens $OUT/frames
exec > >(tee $OUT/e2e.log) 2>&1
ts() { date -u +%FT%TZ; }
d0() { printf '%s\n' "$*" | timeout ${T:-200} /srv/e2e/if9/d0 'bash -s'; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys: $*"; }
shot() { $QMP screendump $OUT/screens/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/screens/$1.ppm').save('$OUT/screens/$1.png')" && rm -f $OUT/screens/$1.ppm && echo "$(ts) full-screen capture: screens/$1.png"; }
cap() { python3 /srv/qubes-lab/runs/IF9/framecap.py if9 $1 $OUT/frames $2 ${3:-magenta}; }
lock() { d0 '/root/if9/u xflock4 2>/dev/null; sleep 5; /root/if9/h saver'; }
unlock() { keys shift; sleep 2; $QMP type 'qubeslab\n' >/dev/null; echo "$(ts) typed the user's password and Enter"; sleep 4; d0 '/root/if9/h saver'; }
theme() { if [ "$1" = blank ]; then d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode -r 2>/dev/null; /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -r 2>/dev/null; echo "screensaver theme: default (blank screen)"'; else d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode -n -t int -s 2; /root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list -n -a -t string -s screensavers-xfce-floaters; echo "screensaver theme: mode $(/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/mode), $(/root/if9/u xfconf-query -c xfce4-screensaver -p /saver/themes/list | tail -1) (animated)"'; fi; }
restart_qube() { d0 'qvm-shutdown --wait --timeout 120 e2e-if9-pop; qvm-start e2e-if9-pop && qvm-run -p e2e-if9-pop "cat > /tmp/vm-popup.py" < /root/if9/vm-popup.py && echo "$(date -u +%T) qube e2e-if9-pop restarted"; /root/if9/h guidargs e2e-if9-pop'; }
popups_on() { d0 '(qvm-run e2e-if9-pop "python3 /tmp/vm-popup.py 100 50" >/dev/null 2>&1 &); sleep 8; echo "$(date -u +%T) in the qube: a 480x160 override-redirect popup mapped every 100 ms, shown for 50 ms"'; }
popups_off() { d0 'qvm-run e2e-if9-pop "pkill -f vm-popup.py" >/dev/null 2>&1; echo "$(date -u +%T) popup loop stopped"'; }
run_set() {
  popups_on
  echo "-- unlocked desktop (control: the popup must be seen)"; cap 6 $1-unlocked
  theme blank; lock; echo "override-redirect windows while locked (bottom to top):"; d0 '/root/if9/h winfo | tail -3'
  shot $1-locked-blank; cap 60 $1-locked-blank; unlock
  theme floaters; lock; shot $1-locked-floaters; cap 60 $1-locked-floaters; unlock; theme blank
  popups_off
}
step() { echo; echo "=== $* ($(ts))"; }
pkgs="qubes-gui-daemon qubes-gui-dom0 qubes-audio-daemon qubes-audio-dom0 qubes-gui-daemon-selinux"

step "Environment"
echo "L0 host $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run): nested lab, KSM on at L0"
d0 "/root/if9/h versions | head -6; rpm -q $pkgs xfce4-screensaver xfwm4; echo \"xfwm4 compositing: \$(/root/if9/u xfconf-query -c xfwm4 -p /general/use_compositing)\"; qvm-prefs e2e-if9-pop template; qvm-run -p e2e-if9-pop 'rpm -q qubes-gui-agent'"

step "1. Stock qubes-gui-daemon 4.3.20-1 (R4.3 security-testing), rpm -V clean"
d0 "rpm -V $pkgs && echo 'rpm -V: clean'; qubes-guid --help 2>&1 | grep screensaver-name"
restart_qube; run_set 1-stock

step "2. qubes-gui-daemon 4.3.20 with the fix (5f7e121 + 726c8f8, cherry-picks of the two PR commits)"
d0 "rpm -Uvh /root/if9/guid-rpms2/*.rpm 2>&1 | tail -6; rpm -q $pkgs; qubes-guid --help 2>&1 | grep screensaver-name"
restart_qube; run_set 2-fix

step "3. Regression checks on the fix build"
d0 '(qvm-run e2e-if9-pop "xfce4-terminal --geometry 70x12+120+120 -T qube-terminal" >/dev/null 2>&1 &); sleep 12; qvm-run e2e-if9-pop "notify-send \"Notification from the qube\" \"still shown on the unlocked desktop\"" >/dev/null 2>&1; sleep 3; echo "terminal and notification started"'
shot 3-fix-window-and-notification
lock; shot 3-fix-locked-with-window; unlock
d0 'qvm-run e2e-if9-pop "pkill -f xfce4-terminal" >/dev/null 2>&1; echo "terminal closed"'

step "4. Restore the stock packages"
d0 "rpm -Uvh --oldpackage /root/if9/guid-stock/*.rpm 2>&1 | tail -6; rpm -q $pkgs; rpm -V $pkgs && echo 'rpm -V: clean'; qubes-guid --help 2>&1 | grep screensaver-name"
restart_qube
echo; echo "=== Frame counts"; cat $OUT/frames/*-summary.txt
echo "E2E_DONE $(ts)"
