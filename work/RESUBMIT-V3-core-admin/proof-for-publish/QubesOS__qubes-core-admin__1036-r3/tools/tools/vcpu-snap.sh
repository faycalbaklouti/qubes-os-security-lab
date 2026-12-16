#!/bin/bash
# RESUBMIT-V3-core-admin (dom0, run as a system unit): every 5 s, the CPU time of every vCPU and whether dom0's user sessions are frozen
D=$1; L=$D/vcpu-snap.log
while [ ! -e $D/vcpu-snap.stop ]; do
  echo "--- $(date +%s.%3N) $(date -u +%T.%3N) | $(xl vcpu-list | sed 1d | awk '{printf "%s/%s=%s ", $1, $3, $6}') | dom0 load $(cut -d' ' -f1 /proc/loadavg) | user.slice $(tr '\n' ' ' < /sys/fs/cgroup/user.slice/cgroup.events 2>/dev/null)" >> $L
  sleep 5
done
