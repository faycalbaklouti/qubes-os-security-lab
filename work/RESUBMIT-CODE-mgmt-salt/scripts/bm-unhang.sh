set -u
date -u +%FT%TZ
P=$(pgrep -f 'qubesctl --skip-dom0 --targets=e2e-rcms-personal --show-output test.ping' | head -1)
echo "hung qubesctl pid: $P"
[ -n "$P" ] || exit 0
L=/root/e2e/RESUBMIT-CODE-mgmt-salt/logs
{
  echo "=== qubesctl (main f3619c8a) still running after SIGINT while salt ran; diagnostics taken at $(date -u +%FT%TZ) ==="
  ps -o pid,ppid,pgid,stat,etimes,lstart,args -p $P
  echo "--- threads"
  ps -L -o tid,stat,wchan:32,comm -p $P
  echo "--- children"
  pgrep -a -P $P || echo "(none)"
  echo "--- signals"
  grep -E '^(Sig|Shd)(Q|Pnd|Blk|Ign|Cgt)|^Threads|^State' /proc/$P/status
  echo "--- open fds"
  ls -l /proc/$P/fd 2>/dev/null | cut -c1-160 | head -30
  echo "--- python stacks, if py-spy is here"
  command -v py-spy > /dev/null && py-spy dump --pid $P 2>&1 | head -60 || echo "(no py-spy)"
  echo "--- gdb python backtrace, if gdb is here"
  command -v gdb > /dev/null && timeout 20 gdb -p $P -batch -ex 'thread apply all bt 12' 2>&1 | grep -v '^\[New\|^Reading\|^warning' | head -80 || echo "(no gdb)"
} > $L/interrupt-main-while-salt-runs.hang.txt 2>&1
cut -c1-200 $L/interrupt-main-while-salt-runs.hang.txt | head -90
echo "--- ending it with SIGKILL at $(date -u +%FT%TZ) (it ignores SIGINT, SIGTERM and SIGHUP after the first signal)"
kill -KILL $P
sleep 2
pgrep -af 'qubesctl --skip-dom0' | grep -v pgrep || echo "gone"
