#!/bin/bash
# dom0 (bare-metal host 2): stock (s), patched (p) and fixes-reverted (r) qrexec-daemon side by side
set -u
P=e2e-rv3qr1
cd /root/e2e/RV3QR1
dpid() { pgrep -f "qrexec-daemon .* $1 " | head -1; }
dlog() { tail -n "$2" /var/log/qubes/qrexec.$1.log | sed 's/^/    log: /'; }
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-core-qrexec-dom0
cat /etc/qubes/policy.d/30-$P.policy
for v in s p r; do
  d=$(dpid $P-$v)
  echo "$P-$v: qrexec-daemon pid $d exe sha256 $(sha256sum /proc/$d/exe | cut -c1-64)"
done
for f in rpms/pr rpms/rev; do
  echo "reference $f: $(rpm2cpio $f/qubes-core-qrexec-dom0-*.rpm | cpio -i --quiet --to-stdout ./usr/sbin/qrexec-daemon | sha256sum | cut -c1-64)"
done
echo "reference stock: $(sha256sum /usr/sbin/qrexec-daemon | cut -c1-64)"

for v in s p r; do
  q=$P-$v; d=$(dpid $q)
  echo; echo "#### $q"
  echo "-- normal call before: $(qvm-run -q --pass-io $q "timeout 20 qrexec-client-vm $P-tgt test.Rv3Echo </dev/null; echo exit=\$?" | tr '\n' ' ')"

  echo "-- A: handler of a call waiting at 'ask' killed with SIGKILL"
  qvm-run -q --pass-io $q 's=$(date +%s); timeout 60 qrexec-client-vm '$P'-tgt test.Rv3Ask </dev/null >/tmp/a.out 2>&1; echo "caller exit=$? after $(( $(date +%s)-s )) s"; sed "s/^/    out: /" /tmp/a.out' &
  for i in $(seq 40); do k=$(pgrep -P $d | tr '\n' ' '); [ -n "$k" ] && break; sleep 0.5; done
  sleep 2; k=$(pgrep -P $d | tr '\n' ' ')
  for c in $k; do kill -9 $c && echo "killed handler $c at $(date +%T)"; done
  wait $!
  dlog $q 1

  echo "-- B: dom0 service call already allowed, its handler killed with SIGKILL"
  qvm-run -q --pass-io $q 'timeout 60 qrexec-client-vm dom0 test.Rv3Sleep </dev/null >/dev/null 2>&1; echo "caller exit=$?"' &
  for i in $(seq 40); do pgrep -f "^sleep 37$" >/dev/null && break; sleep 0.5; done
  k=$(pgrep -P $d | tr '\n' ' ')
  for c in $k; do kill -9 $c && echo "killed handler $c at $(date +%T)"; done
  wait $!
  pkill -f "^sleep 37$"
  dlog $q 1

  echo "-- C: MSG_SERVICE_CONNECT with an ident no call is waiting for"
  python3 connect.py $q
  sleep 1
  echo "    log: $(grep -a 'not requested or already handled' /var/log/qubes/qrexec.$q.log | tail -n 1)"

  echo "-- normal call after: $(qvm-run -q --pass-io $q "timeout 20 qrexec-client-vm $P-tgt test.Rv3Echo </dev/null; echo exit=\$?" | tr '\n' ' ')"
  echo "-- denied call after: $(qvm-run -q --pass-io $q "timeout 20 qrexec-client-vm $P-tgt test.Rv3NoPolicy </dev/null 2>&1; echo exit=\$?" | tr '\n' ' ')"
  echo "-- daemon $(kill -0 $d 2>/dev/null && echo alive || echo GONE)"
done
echo "== done $(date -u +%FT%TZ)"
