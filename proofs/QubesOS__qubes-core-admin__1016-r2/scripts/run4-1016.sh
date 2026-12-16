set -u
C=test-clock; Q=test-call1
echo "== $(date -u +%FT%TZ) case 11 again, with a 30 s silent window; arm: $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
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
echo "clockvm=[$(qubes-prefs clockvm)] state=$(qvm-ls --raw-data --fields state $C); minute of the hour: $(date +%M) (dom0's hourly qvm-sync-clock runs at minute 0)"
echo "--- 11b. 36 calls at once while the clock qube is silent for 30 s; 24 more calls 55 s after the first, when it answers again"
mode normal
vm $C 'root:echo "silent-until $(( $(date +%s) + 30 ))" > /home/user/clock-mode; cat /home/user/clock-mode' | sed 's/^/    clock-mode in the clock qube: /'
( VMT=200 vm $Q 'user:/home/user/two-batches.sh 36 55 24' > /root/prtest/run/two3.out 2>&1 ) &
s=$(mono)
for t in 10 28 54; do
  while [ $(( $(mono) - s )) -lt $(( t * 1000 )) ]; do sleep 0.5; done
  echo "    at $t s: qrexec-client processes in dom0 for $C: $(clients)"
done
wait
echo "    results (count, batch, answer; <date> stands for a date in the answer):"
sed -E 's/^(first|later) [0-9]+ ms: /\1 /; s/[0-9]{4}-[0-9-]+T[0-9:,]+\+00:00\$/<date>/' /root/prtest/run/two3.out | sort | uniq -c | sed 's/^/      /'
echo "    first batch, calls without a date (time, exit status): $(grep '^first' /root/prtest/run/two3.out | grep -v '+00:00\$' | awk '{print $2 " ms " $NF}' | sort -n | tr '\n' ';' | cut -c1-500)"
echo "    later batch: slowest $(grep '^later' /root/prtest/run/two3.out | sort -k2 -n | tail -n 1 | cut -c1-70); calls without a date: $(grep '^later' /root/prtest/run/two3.out | grep -v '+00:00\$' | awk '{print $2 " ms " $NF}' | sort -n | tr '\n' ';' | cut -c1-300)"
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
mode normal
echo "--- end"
echo "    clockvm=[$(qubes-prefs clockvm)]; qrexec-client processes in dom0 for $C: $(clients); minute of the hour: $(date +%M)"
