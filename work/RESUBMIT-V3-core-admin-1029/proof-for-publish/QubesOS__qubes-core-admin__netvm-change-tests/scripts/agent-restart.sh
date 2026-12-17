#!/bin/bash
# Frees /root/e2e/LOCK and LOCK.display: the qrexec-policy-agent started by another lane's swap at 15:44 UTC
# inherited both lock descriptors (fd 8, fd 9), so the lock stayed taken after that lane's END line.
# Restarts the agent with the same command line and session environment and without those descriptors.
set -u
ts() { date -u +%FT%TZ; }
old=$(pgrep -u user -f '^/usr/bin/python3 /usr/bin/qrexec-policy-agent$' | head -1)
[ -n "$old" ] || { echo "no policy agent found"; exit 1; }
held=$(ls -l /proc/$old/fd 2>/dev/null | grep -c -E '/root/e2e/LOCK')
echo "$(ts) agent pid $old holds $held lock descriptors; flock -n: $(flock -n /root/e2e/LOCK -c 'echo free' 2>/dev/null || echo locked)"
[ "$held" -gt 0 ] || { echo "agent holds no lock descriptor, nothing to do"; exit 0; }
echo "$(ts) RESUBMIT-V3-core-admin-1029 NOTE: LOCK and LOCK.display were held by qrexec-policy-agent pid $old (user), started at $(date -u -d "$(ps -o lstart= -p $old)" +%H:%M) UTC by another lane's swap with both lock descriptors inherited (fd 8, fd 9); restarting the agent with the same command line and session environment and without those descriptors (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
kill "$old"
for i in $(seq 1 20); do kill -0 "$old" 2>/dev/null || break; sleep 0.2; done
runuser -u user -- env -i SHELL=/bin/bash LOGNAME=user USER=user HOME=/home/user LANG=en_US.UTF-8 \
  XAUTHORITY=/run/lightdm/user/xauthority DISPLAY=:0.0 XDG_CURRENT_DESKTOP=XFCE XDG_SESSION_ID=1 \
  XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus \
  PATH=/home/user/.local/bin:/home/user/bin:/usr/local/bin:/usr/bin:/usr/local/sbin:/usr/sbin \
  setsid -f /usr/bin/python3 /usr/bin/qrexec-policy-agent </dev/null >/dev/null 2>&1
sleep 2
new=$(pgrep -u user -f '^/usr/bin/python3 /usr/bin/qrexec-policy-agent$' | head -1)
nheld=$(ls -l /proc/$new/fd 2>/dev/null | grep -c -E '/root/e2e/LOCK')
state=$(flock -n /root/e2e/LOCK -c 'echo free' 2>/dev/null || echo locked)
echo "$(ts) new agent pid $new, lock descriptors $nheld, flock -n: $state"
echo "$(ts) RESUBMIT-V3-core-admin-1029 NOTE: qrexec-policy-agent restarted as pid $new (no lock descriptors: $nheld), LOCK now $state (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
