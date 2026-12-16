set -u
C=test-clock; Q=test-call1
echo "== $(date -u +%FT%TZ) arm: $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
sha256sum /etc/qubes-rpc/qubes.GetDate /usr/bin/qvm-sync-clock
t0=$(date '+%Y-%m-%d %H:%M:%S')
mkdir -p /root/prtest/run
mono() { awk '{printf "%d", $1 * 1000}' /proc/uptime; }
vm() { q=$1; shift; timeout "${VMT:-100}" /usr/lib/qubes/qrexec-client -w 60 -d "$q" "$1" </dev/null 2>&1; }
calm() {
  w=0
  for i in $(seq 60); do
    s=$(mono); a=$(vm $C 'user:echo ok' | tr -d '\n'); b=$(vm $Q 'user:echo ok' | tr -d '\n'); d=$(( $(mono) - s ))
    [ "$a$b" = okok ] && [ $d -lt 4000 ] && break
    w=$(( w + 1 )); sleep 5
  done
  [ $w -gt 0 ] && echo "    (the test system was slow: waited $w times 5 s until both qubes answered within 4 s)"
  return 0
}
clients() { pgrep -fc "[q]rexec-client.*-d $C.*qubes.GetDate"; }
mode() { pkill -f "[q]rexec-client.*-d $C.*qubes.GetDate" 2>/dev/null; sleep 1; vm $C "root:pkill -x sleep; pkill -x head; echo $1 > /home/user/clock-mode" > /dev/null; sleep 1; calm; }
stuck() { echo "    service processes left in $C: $(vm $C 'user:pgrep -xc sleep' | tr -d '\n')"; }
cpu() { echo "    CPU use of $C over 4 s: $(xentop -b -i 2 -d 4 2>/dev/null | awk -v q=$C '$1==q {v=$4} END {print v}') %"; }
call() { vm $Q "user:/home/user/call.sh $1 $2" | sed 's/^/      /'; }
syncclock() {
  s=$(mono)
  timeout "$1" qvm-sync-clock > /root/prtest/run/sync.out 2>&1; rc=$?
  echo "    \$ qvm-sync-clock -> rc=$rc after $(( $(mono) - s )) ms (124 = still running after $1 s and stopped by the test) $(tr '\n' ' ' < /root/prtest/run/sync.out)"
}
offset() { r=$(vm $Q 'user:date +%s' | tr -d '\n'); case "$r" in ''|*[!0-9]*) echo "    dom0 clock minus the clock of $Q: no answer from $Q" ;; *) echo "    dom0 clock minus the clock of $Q: $(( $(date +%s) - r )) s" ;; esac; }
echo "clockvm=[$(qubes-prefs clockvm)] state=$(qvm-ls --raw-data --fields state $C)"

echo "--- 1. the clockvm answers: one call without and one with +nanoseconds (must keep working)"
mode normal
call 1 ""
call 1 +nanoseconds
cpu
echo "--- 2. the clockvm answers: qvm-sync-clock in dom0, after the clock of dom0 was set 90 s ahead (must keep working)"
date -s '+90 seconds' > /dev/null
offset
syncclock 60
offset
echo "--- 3. the clockvm answers: 24 calls at once (must keep working)"
calm
call 24 +nanoseconds > /root/prtest/run/burst.out
echo "    answers with a date: $(grep -cE ': [0-9]{4}-[0-9-]+T[0-9:,]+\+00:00\$ rc=0' /root/prtest/run/burst.out) of $(wc -l < /root/prtest/run/burst.out); slowest: $(sort -n /root/prtest/run/burst.out | tail -n 1 | sed 's/^ *//')"

echo "--- 4. the clockvm accepts the call and never answers: one call from a qube"
mode silent
call 1 +nanoseconds
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
stuck
cpu
echo "--- 5. the same, 6 calls at once; processes in dom0 after 30 s"
mode silent
( call 6 +nanoseconds > /root/prtest/run/six.out ) &
sleep 30
echo "    qrexec-client processes in dom0 for $C after 30 s: $(clients)"
wait; cat /root/prtest/run/six.out
echo "    qrexec-client processes in dom0 for $C after the callers gave up: $(clients)"
cpu
echo "--- 6. the same, qvm-sync-clock in dom0"
mode silent
syncclock 45
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
echo "--- 7. the clockvm sends a date that is 120 s ahead and then stalls: qvm-sync-clock in dom0"
mode stall
syncclock 45
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
offset
echo "--- 7a. the same, one call from a qube"
mode stall
call 1 +nanoseconds
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
echo "--- 7b. the clockvm sends a date that is 120 s ahead and then 200000 more bytes: qvm-sync-clock in dom0"
mode flood
syncclock 45
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
offset
echo "    (clock set again from the clockvm in normal mode)"
mode normal
syncclock 60
offset
echo "    lines 'clockvm timed out' in the journal of dom0 since $t0: $(journalctl --since "$t0" --no-pager -o cat 2>/dev/null | grep -c 'clockvm timed out')"

echo "--- 8. clockvm unset (must keep working)"
mode normal
qubes-prefs clockvm ''
call 1 +nanoseconds
syncclock 60
echo "--- 9. clockvm set and halted (must keep working)"
qubes-prefs clockvm $C
qvm-shutdown --wait --timeout 120 $C; echo "    $C is $(qvm-ls --raw-data --fields state $C)"
call 1 +nanoseconds
syncclock 60
qvm-start $C; echo "    qvm-start $C rc=$?"
vm $C 'root:loginctl enable-linger user' > /dev/null
mode normal
echo "--- 10. clockvm paused: qrexec-client gives up by itself after its 10 s connection timeout (must keep working)"
t10=$(date '+%Y-%m-%d %H:%M:%S')
qvm-pause $C; echo "    $C is $(qvm-ls --raw-data --fields state $C)"
call 1 +nanoseconds
syncclock 60
echo "    journal of dom0 since the pause: $(journalctl --since "$t10" --no-pager -o cat 2>/dev/null | grep -c 'qrexec connection timeout') lines 'qrexec connection timeout', $(journalctl --since "$t10" --no-pager -o cat 2>/dev/null | grep -c 'clockvm timed out') lines 'clockvm timed out'"
qvm-unpause $C; echo "    $C is $(qvm-ls --raw-data --fields state $C)"
sleep 3
mode normal
call 1 +nanoseconds

echo "--- 11. 36 calls at once while the clockvm doesn't answer; it answers again 12 s later; 24 more calls 28 s after the first"
mode silent
vm $C 'user:setsid -f /home/user/normal-in.sh 12 > /dev/null 2>&1 < /dev/null' > /dev/null
( VMT=200 vm $Q 'user:/home/user/two-batches.sh 36 28 24' > /root/prtest/run/two.out 2>&1 ) &
sleep 10
echo "    qrexec-client processes in dom0 for $C after 10 s: $(clients)"
wait
echo "    results (count, batch, answer; <date> stands for a date in the answer):"
sed -E 's/^(first|later) [0-9]+ ms: /\1 /; s/[0-9]{4}-[0-9-]+T[0-9:,]+\+00:00\$/<date>/' /root/prtest/run/two.out | sort | uniq -c | sed 's/^/      /'
echo "    slowest of the first batch: $(grep '^first' /root/prtest/run/two.out | sort -k2 -n | tail -n 1 | cut -c1-60); slowest of the later batch: $(grep '^later' /root/prtest/run/two.out | sort -k2 -n | tail -n 1 | cut -c1-60)"
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
cpu
mode normal
echo "--- end"
cpu
echo "    clockvm=[$(qubes-prefs clockvm)]; qrexec-client processes in dom0 for $C: $(clients)"
j=$(journalctl -u qubesd --since "$t0" --no-pager -o cat)
echo "qubesd journal since $t0: $(echo "$j" | grep -ci 'unhandled exception') 'unhandled exception' lines"
