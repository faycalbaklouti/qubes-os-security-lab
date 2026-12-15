#!/bin/bash
# IF9 #11050 case 2 repeated with a visible check: after wake, Super+M must open the Qubes app menu if the screen is not locked.
set -u
OUT=/srv/qubes-lab/runs/IF9/t11050; mkdir -p $OUT
exec > >(tee $OUT/run-case2b.log) 2>&1
QMP="/srv/e2e/scripts/qmp.py if9"
d0() { printf '%s\n' "$*" | timeout 200 /srv/e2e/if9/d0 'bash -s'; }
ts() { date -u +%FT%TZ; }
keys() { local j="" k; for k in "$@"; do j="$j{\"type\":\"qcode\",\"data\":\"$k\"},"; done; $QMP cmd "{\"execute\":\"send-key\",\"arguments\":{\"keys\":[${j%,}]}}" >/dev/null; echo "$(ts) keys: $*"; }
shot() { $QMP screendump $OUT/$1.ppm >/dev/null && python3 -c "from PIL import Image; Image.open('$OUT/$1.ppm').save('$OUT/$1.png')" && rm -f $OUT/$1.ppm && echo "$(ts) full-screen capture: $1.png"; }
echo "== $(ts) L0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run) (nested lab, KSM on at L0)"
d0 '/root/if9/h saver; /root/if9/u xfconf-query -c xfce4-screensaver -p /lock/sleep-activation -n -t bool -s false; echo "/lock/sleep-activation = $(/root/if9/u xfconf-query -c xfce4-screensaver -p /lock/sleep-activation)"; pkill -u user -x xss-lock; sleep 1; pgrep -a -u user -x xss-lock || echo "xss-lock: not running"; systemd-inhibit --list --no-pager | grep -E "WHO|sleep"'
d0 '(sleep 2; systemctl suspend) >/dev/null 2>&1 & echo "$(date -u +%T) systemctl suspend"'
for i in $(seq 1 40); do $QMP cmd '{"execute":"query-status"}' | grep -q '"suspended"' && { echo "$(ts) QEMU reports the guest suspended"; break; }; sleep 2; done
sleep 8; $QMP cmd '{"execute":"system_wakeup"}' >/dev/null; echo "$(ts) QMP system_wakeup"
for i in $(seq 1 40); do $QMP cmd '{"execute":"query-status"}' | grep -q '"running"' && break; sleep 2; done
sleep 25; echo "$(ts) after wake: $(d0 /root/if9/h saver)"
keys meta_l m; sleep 4; shot 2b-no-xss-lock-after-wake-super-m
echo "$(ts) $(d0 /root/if9/h saver)"
keys esc; sleep 2
d0 '/root/if9/u xfconf-query -c xfce4-screensaver -p /lock/sleep-activation -r; (/root/if9/u setsid xss-lock xflock4 </dev/null >/dev/null 2>&1 &); sleep 2; pgrep -a -u user -x xss-lock'
echo "CASE2B_DONE $(ts)"
