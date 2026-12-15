#!/bin/bash
# run.sh <test-script> <pkg|disp|both> : run with the perf2bm locks the test needs, log to logs/<name>.log
#   pkg  = dom0-global change only (/root/e2e/LOCK)
#   disp = dom0 screen only (/root/e2e/LOCK.display; screensaver off for the run)
#   both = dom0 packages swapped while using the screen: LOCK first, then LOCK.display without waiting;
#          if the screen is busy, LOCK is released again and the pair is retried (no lock held while waiting)
B=/root/e2e/L2; n=$(basename $1 .sh); mode=${2:-both}; mkdir -p $B/logs
inner="echo lock taken \$(date -u +%T) mode=$mode; bash $B/$1; echo lock released \$(date -u +%T)"
[ $mode != pkg ] && inner="bash $B/ssaver.sh off; $inner; bash $B/ssaver.sh on"
{
echo "waiting for locks ($mode) since $(date -u +%T)"
case $mode in
  pkg)  flock -o -w 21600 /root/e2e/LOCK bash -c "$inner";;
  disp) flock -o -w 21600 /root/e2e/LOCK.display bash -c "$inner";;
  both) end=$(( $(date +%s) + 21600 ))
        while [ $(date +%s) -lt $end ]; do
          # wait until the screen looks free, then take LOCK, then the screen lock without waiting
          flock -w 600 /root/e2e/LOCK.display true || continue
          flock -o -w 3600 /root/e2e/LOCK flock -o -n -E 75 /root/e2e/LOCK.display bash -c "$inner"; rc=$?
          [ $rc -ne 75 ] && [ $rc -ne 1 ] && break
          [ $rc -eq 1 ] && ! grep -q "lock taken" $B/logs/$n.log && { sleep 15; continue; }
          [ $rc -eq 75 ] && { sleep 15; continue; }
          break
        done;;
esac
} > $B/logs/$n.log 2>&1
echo DONE >> $B/logs/$n.log
