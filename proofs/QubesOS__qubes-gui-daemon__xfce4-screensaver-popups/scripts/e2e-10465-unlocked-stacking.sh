#!/bin/bash
# Supplementary regression check for the #10465 fix: with no locker active, a qube's override-redirect popup
# must still be drawn above a normal window (the patch moves XRaiseWindow before XMapWindow).
set -u
OUT=/srv/qubes-lab/runs/IF9/proof-10465; mkdir -p $OUT/screens $OUT/frames
exec > >(tee $OUT/e2e-unlocked-stacking.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout 200 /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
shot() { $QMP screendump $OUT/screens/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/screens/$1.ppm').save('$OUT/screens/$1.png')" && rm -f $OUT/screens/$1.ppm && echo "$(ts) full-screen capture: screens/$1.png"; }
pkgs="qubes-gui-daemon qubes-gui-dom0 qubes-audio-daemon qubes-audio-dom0 qubes-gui-daemon-selinux"
run() {
  d0 'qvm-shutdown --wait --timeout 120 e2e-if9-pop; qvm-start e2e-if9-pop && qvm-run -p e2e-if9-pop "cat > /tmp/vm-popup.py" < /root/if9/vm-popup.py && echo "$(date -u +%T) qube restarted"'
  d0 '(qvm-run e2e-if9-pop "xfce4-terminal --geometry 80x20+330+260 -T window-under-the-popup" >/dev/null 2>&1 &); sleep 12; (qvm-run e2e-if9-pop "python3 /tmp/vm-popup.py 100 50" >/dev/null 2>&1 &); sleep 8; echo "terminal under the popup position, popup loop started"'
  python3 /srv/qubes-lab/runs/IF9/framecap.py if9 6 $OUT/frames $1-unlocked-over-window
  d0 'for i in 1 2 3 4 5 6; do /root/if9/h winfo | grep -q vm-popup && { /root/if9/h winfo | tail -4; break; }; sleep 0.05; done'
  for i in 1 2 3 4 5 6 7 8; do shot $1-unlocked-over-window; python3 -c "from PIL import Image; im=Image.open('$OUT/screens/$1-unlocked-over-window.png').convert('RGB'); print(sum(1 for p in im.getdata() if p[0]>200 and p[1]<80 and p[2]>200))" | grep -q -v '^0$' && break; done
  d0 'qvm-run e2e-if9-pop "pkill -f vm-popup.py; pkill -f xfce4-terminal" >/dev/null 2>&1; echo stopped'
}
echo "== $(ts) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 "rpm -Uvh /root/if9/guid-rpms2/*.rpm 2>&1 | tail -1; rpm -q $pkgs | head -1; qubes-guid --help 2>&1 | grep screensaver-name"
run 5-fix
d0 "rpm -Uvh --oldpackage /root/if9/guid-stock/*.rpm 2>&1 | tail -1; rpm -q $pkgs; rpm -V $pkgs && echo 'rpm -V: clean'"
d0 'qvm-shutdown --wait --timeout 120 e2e-if9-pop; qvm-start e2e-if9-pop && echo "$(date -u +%T) qube restarted on stock"'
cat $OUT/frames/5-fix-unlocked-over-window-summary.txt
echo "UNLOCKED_STACK_DONE $(ts)"
