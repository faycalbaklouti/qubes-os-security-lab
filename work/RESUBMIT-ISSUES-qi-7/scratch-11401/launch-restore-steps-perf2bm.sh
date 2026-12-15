#!/bin/bash
set -u
cd /srv/lanes/RESUBMIT-ISSUES-qi-7 || exit 1
LOG=scratch-11401/restore-steps.perf2bm.log
ST=scratch-11401/restore-steps.perf2bm.status
echo "launched $(date -u +%FT%TZ)" > "$ST"
if scp -q -o BatchMode=yes -o ConnectTimeout=20 scratch-11401/restore-steps.sh perf2bm:/root/qi7-restore-steps.sh; then
  ssh -n -o BatchMode=yes -o ConnectTimeout=20 -o ServerAliveInterval=30 perf2bm \
    'bash /root/qi7-restore-steps.sh 14 10 12; rc=$?; rm -f /root/qi7-restore-steps.sh; echo "script rc=$rc"; ls -d /root/qi7-* 2>/dev/null; exit 0' > "$LOG" 2>&1
  echo "ssh rc=$? $(date -u +%FT%TZ)" >> "$ST"
else
  echo "scp failed $(date -u +%FT%TZ)" >> "$ST"
fi
echo "RESTORE-STEPS-DONE" >> "$ST"
