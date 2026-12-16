set -u
C=test-clock; Q=test-call1
echo "== $(date -u +%FT%TZ) where the slow calls of a 24-call burst wait; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
sha256sum /etc/qubes-rpc/qubes.GetDate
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
scripts() { pgrep -fc '[q]ubes-rpc/qubes.GetDate'; }
clients() { pgrep -fc "[q]rexec-client.*-d $C.*qubes.GetDate"; }
pkill -f "[q]rexec-client.*-d $C.*qubes.GetDate" 2>/dev/null; sleep 1
vm $C "root:pkill -x sleep; pkill -x head; echo normal > /home/user/clock-mode" > /dev/null; sleep 1; calm
echo "--- 24 calls at once while the clockvm answers; dom0 processes for these calls at 5, 25 and 60 s"
( vm $Q 'user:/home/user/call.sh 24 +nanoseconds' > /root/prtest/run/burst3.out ) &
s=$(mono)
for t in 5 25 60; do
  while [ $(( $(mono) - s )) -lt $(( t * 1000 )) ]; do sleep 0.5; done
  echo "    at ${t} s: qubes.GetDate scripts in dom0: $(scripts); qrexec-client processes in dom0 for $C: $(clients)"
done
wait
echo "    answers (count, answer):"
sed -E 's/^ *[0-9]+ ms: //; s/[0-9]{4}-[0-9-]+T[0-9:,]+\+00:00\$/<date>/' /root/prtest/run/burst3.out | sort | uniq -c | sed 's/^ */      /'
echo "    failures (time and exit status): $(grep -v '+00:00\$' /root/prtest/run/burst3.out | sort -n | tr -s ' ' | tr '\n' ';' | cut -c1-300)"
echo "    dom0 journal for this burst: $(journalctl --since "@$(( $(date +%s) - 100 ))" --no-pager 2>/dev/null | grep -ciE 'vchan connection timeout|Data vchan connection failed') lines 'vchan connection timeout' or 'Data vchan connection failed'"
echo "    test-call1 journal for this burst: $(vm $Q "root:journalctl --since '-100s' --no-pager | grep -ciE 'vchan connection timeout|Data vchan connection failed|failed'" | tr -d '\n') lines with 'vchan connection timeout', 'Data vchan connection failed' or 'failed'"
echo "--- end"
