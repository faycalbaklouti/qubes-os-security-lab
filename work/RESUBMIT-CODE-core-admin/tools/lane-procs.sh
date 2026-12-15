#!/bin/bash
# usage: lane-procs.sh   (run in a lab's dom0) lists processes of this lane: by working directory and by script name
me=$$
for p in /proc/[0-9]*; do
  pid=${p#/proc/}; [ "$pid" = "$me" ] && continue
  cwd=$(readlink "$p/cwd" 2>/dev/null) || continue
  cmd=$(tr '\0' ' ' < "$p/cmdline" 2>/dev/null | cut -c1-160)
  case "$cwd $cmd" in
    *lane-procs.sh*) ;;
    *completion-20261212/RESUBMIT-CODE-core-admin*|*chainA*|*chainB*|*s1000*|*s1029*|*s1032*|*e2e-rcca*) echo "PROC $pid cwd=$cwd cmd=$cmd" ;;
  esac
done
echo "lane processes listed above: end ($(hostname) $(cat /proc/sys/kernel/random/boot_id))"
ls -d /root/completion-20261212/RESUBMIT-CODE-core-admin 2>/dev/null && du -sh /root/completion-20261212/RESUBMIT-CODE-core-admin 2>/dev/null | cut -f1
