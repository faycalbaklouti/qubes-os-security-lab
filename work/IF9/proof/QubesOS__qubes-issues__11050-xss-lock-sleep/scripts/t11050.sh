#!/bin/bash
# IF9 test for QubesOS/qubes-issues#11050: does xss-lock override xfce4-screensaver's "Lock screen with system sleep"?
# Nested Qubes OS 4.3.2 lab "if9" (KSM on at L0); suspend from dom0 with systemctl suspend, wake with QMP system_wakeup.
set -u
OUT=/srv/qubes-lab/runs/IF9/t11050; mkdir -p $OUT
exec > >(tee $OUT/run.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout ${T:-200} /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys: $*"; }
shot() { $QMP screendump $OUT/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/$1.ppm').save('$OUT/$1.png')" && rm -f $OUT/$1.ppm && echo "$(ts) full-screen capture: $1.png"; }
unlock_if_locked() { if d0 /root/if9/h saver | grep -q 'is active'; then keys shift; sleep 2; $QMP type 'qubeslab\n' >/dev/null; echo "$(ts) typed the password"; sleep 4; fi; d0 /root/if9/h saver; }
suspend_wake() {
  d0 '(sleep 2; systemctl suspend) >/dev/null 2>&1 & echo "$(date -u +%T) systemctl suspend"'
  for i in $(seq 1 40); do $QMP cmd '{"execute":"query-status"}' | grep -q '"suspended"' && { echo "$(ts) QEMU reports the guest suspended"; break; }; sleep 2; done
  sleep 8; $QMP cmd '{"execute":"system_wakeup"}' >/dev/null; echo "$(ts) QMP system_wakeup"
  for i in $(seq 1 40); do $QMP cmd '{"execute":"query-status"}' | grep -q '"running"' && break; sleep 2; done
  sleep 25; shot $1-after-wake
  echo "$(ts) after wake: $(d0 /root/if9/h saver)"
  keys shift; sleep 3; shot $1-after-key
}
setting() { d0 "/root/if9/u xfconf-query -c xfce4-screensaver -p /lock/sleep-activation -n -t bool -s $1; echo \"/lock/sleep-activation = \$(/root/if9/u xfconf-query -c xfce4-screensaver -p /lock/sleep-activation)  /lock/enabled = \$(/root/if9/u xfconf-query -c xfce4-screensaver -p /lock/enabled 2>&1)\""; }
inhibitors() { d0 'systemd-inhibit --list --no-pager | grep -E "WHO|sleep"; pgrep -a -u user -x xss-lock || echo "xss-lock: not running"'; }
echo "== $(ts) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 'echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q xss-lock xfce4-screensaver xfce4-session xfce4-settings-qubes xfce4-power-manager; grep -H Exec /etc/xdg/autostart/xfce4-xss-lock.desktop /etc/xdg/autostart/xfce4-screensaver.desktop'
unlock_if_locked

echo; echo "=== 1. Stock session (xss-lock started by /etc/xdg/autostart/xfce4-xss-lock.desktop), user turned off 'Lock screen with system sleep'"
setting false; inhibitors
suspend_wake 1-stock
unlock_if_locked

echo; echo "=== 2. Same setting, xss-lock stopped (what removing the xss-lock autostart would do)"
d0 'pkill -u user -x xss-lock; sleep 1; echo "xss-lock stopped"'; inhibitors
suspend_wake 2-no-xss-lock
unlock_if_locked

echo; echo "=== 3. 'Lock screen with system sleep' back on (the default), xss-lock still stopped"
setting true; inhibitors
suspend_wake 3-no-xss-lock-default
unlock_if_locked

echo; echo "=== 4. Restore: setting reset to its default, xss-lock started again as the autostart does"
d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /lock/sleep-activation -r; (/root/if9/u setsid xss-lock xflock4 </dev/null >/dev/null 2>&1 &); sleep 2; pgrep -a -u user -x xss-lock'
inhibitors
echo "T11050_DONE $(ts)"
