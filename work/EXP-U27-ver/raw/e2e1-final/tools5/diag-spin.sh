#!/bin/bash
# EXP-U27-ver (dom0): why do the qubes of this lab burn CPU from the suspend request on?
# Run as a system unit (systemd-run), so that it keeps sampling while systemd freezes user sessions for the sleep.
# It takes a snapshot of every vCPU's CPU time before and after each step: idle, RTC alarm set, suspend requested,
# after the wake-up. Each qube runs a "top" sampler of its own. usage: diag-spin.sh NAME
set -u
NAME=$1
R=/root/completion-20261212/EXP-U27-ver/runs/$NAME; mkdir -p $R
L=$R/dom0.log
QUBES="e2e-u27v-up e2e-u27v-fw e2e-u27v-c1"
snap() { echo "--- $(date +%s.%3N) $(date -u +%T.%3N) $1 | $(xl vcpu-list | sed 1d | awk '{printf "%s/%s=%s ", $1, $3, $6}') | dom0 load $(cut -d' ' -f1 /proc/loadavg) | user.slice $(tr '\n' ' ' < /sys/fs/cgroup/user.slice/cgroup.events 2>/dev/null)" >> $L; }
echo "== $(date -u +%FT%TZ) $NAME dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(rpm -q qubes-core-dom0) systemd $(systemctl --version | head -n 1 | cut -d' ' -f2)" >> $L
echo "cgroup of this script: $(cut -d: -f3 /proc/self/cgroup)" >> $L
echo "dom0 processes that hold a qrexec stream open, with their cgroup:" >> $L
for p in $(pgrep -f "qvm-run -p|qrexec-client"); do echo "  $p $(cut -d: -f3 /proc/$p/cgroup) $(tr '\0' ' ' < /proc/$p/cmdline | cut -c1-110)" >> $L; done
for q in $QUBES; do
  timeout 60 qvm-run -p -u root $q "mkdir -p /home/user/u27v; rm -f /home/user/u27v/top.log; (setsid nohup sh -c 'while true; do echo \"=== \$(date +%s.%N) \$(cat /sys/devices/system/clocksource/clocksource0/current_clocksource)\"; top -b -n 1 -o %CPU -w 140 | sed -n 1,13p; sleep 3; done' > /home/user/u27v/top.log 2>&1 < /dev/null &); echo sampler-started" < /dev/null >> $L 2>&1
done
snap "idle 0"; sleep 20; snap "idle +20"
WAKE=$(( $(date +%s) + 180 ))
rtcwake -m no -u -t $WAKE >> $L 2>&1
snap "RTC alarm set for $WAKE"; sleep 20; snap "RTC alarm +20"
echo "--- $(date +%s.%3N) $(date -u +%T.%3N) systemctl suspend requested" >> $L
systemctl suspend --no-block >> $L 2>&1
t0=$(date +%s)
for i in $(seq 1 80); do
  sleep 5
  now=$(date +%s)
  snap "request +$(( now - t0 )) s"
  [ $now -gt $(( WAKE + 70 )) ] && break
done
journalctl -b -o short-precise --no-pager -u qubes-suspend -u systemd-suspend -t systemd-sleep | tail -n 8 >> $L 2>&1
for q in $QUBES; do
  timeout 150 qvm-run -p -u root $q "cat /home/user/u27v/top.log; pkill -f 'while true; do echo'" < /dev/null > $R/top-$q.log 2>> $L
  echo "top log of $q: $(wc -l < $R/top-$q.log) lines" >> $L
done
snap "end"
echo DIAG_DONE >> $L
