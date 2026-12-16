set -u
C=test-clock; Q=test-call1
echo "== $(date -u +%FT%TZ) burst and recovery, arm: $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
sha256sum /etc/qubes-rpc/qubes.GetDate /usr/bin/qvm-sync-clock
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
summary() {
  sed -E 's/^(first |later )?[0-9]+ ms: //; s/[0-9]{4}-[0-9-]+T[0-9:,]+\+00:00\$/<date>/' "$1" | sort | uniq -c | sed 's/^ */      /'
}
echo "clockvm=[$(qubes-prefs clockvm)] state=$(qvm-ls --raw-data --fields state $C)"

for k in 1 2 3; do
  echo "--- 3.$k the clockvm answers: 24 calls at once (must keep working)"
  mode normal
  vm $Q 'user:/home/user/call.sh 24 +nanoseconds' > /root/prtest/run/burst2.out
  echo "    answers (count, answer):"; summary /root/prtest/run/burst2.out
  echo "    slowest: $(sort -n /root/prtest/run/burst2.out | tail -n 1 | cut -c1-70); failures (time and exit status): $(grep -v '+00:00\$' /root/prtest/run/burst2.out | sort -n | tr -s ' ' | tr '\n' ';' | cut -c1-300)"
done

echo "--- 11. 36 calls at once while the clockvm doesn't answer; it answers again 12 s later; 24 more calls 28 s after the first"
mode normal
vm $C 'root:echo "silent-until $(( $(date +%s) + 12 ))" > /home/user/clock-mode; cat /home/user/clock-mode' | sed 's/^/    clock-mode in the clock qube: /'
( VMT=200 vm $Q 'user:/home/user/two-batches.sh 36 28 24' > /root/prtest/run/two2.out 2>&1 ) &
sleep 10
echo "    qrexec-client processes in dom0 for $C after 10 s: $(clients)"
sleep 24
echo "    qrexec-client processes in dom0 for $C after 34 s: $(clients)"
wait
echo "    results (count, batch, answer; <date> stands for a date in the answer):"
sed -E 's/^(first|later) [0-9]+ ms: /\1 /; s/[0-9]{4}-[0-9-]+T[0-9:,]+\+00:00\$/<date>/' /root/prtest/run/two2.out | sort | uniq -c | sed 's/^/      /'
echo "    slowest of the first batch: $(grep '^first' /root/prtest/run/two2.out | sort -k2 -n | tail -n 1 | cut -c1-60); slowest of the later batch: $(grep '^later' /root/prtest/run/two2.out | sort -k2 -n | tail -n 1 | cut -c1-60)"
echo "    qrexec-client processes in dom0 for $C afterwards: $(clients)"
mode normal
echo "--- end"
echo "    clockvm=[$(qubes-prefs clockvm)]; qrexec-client processes in dom0 for $C: $(clients)"
