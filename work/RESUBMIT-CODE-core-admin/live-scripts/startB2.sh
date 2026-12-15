#!/bin/bash
D=/root/completion-20261212/RESUBMIT-CODE-core-admin
cd $D || exit 1
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
if [ -d logs ] && [ ! -d logs-run1 ]; then mv logs logs-run1; fi
mkdir -p logs
bash -n chainB2.sh && bash -n s1000x.sh && bash -n s1032n.sh && echo "syntax ok"
sha256sum rpms/*.rpm *.sh
echo "lock holders: $(fuser /root/e2e/LOCK 2>/dev/null | tr -s ' ')"
echo "package: $(rpm -q qubes-core-dom0); free memory: $(xl info | awk '/free_memory/{print $3}') MB"
setsid nohup bash $D/chainB2.sh > $D/logs/chainB2.nohup 2>&1 < /dev/null &
sleep 10
tail -n 6 $D/logs/chainB2.log
