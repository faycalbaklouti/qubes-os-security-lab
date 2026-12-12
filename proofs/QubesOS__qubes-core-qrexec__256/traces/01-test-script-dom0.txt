#!/bin/bash
# PR QubesOS/qubes-core-qrexec#256: policy_pending bounds and signal-killed policy handlers.
# e2e-l3-s256s runs under the stock qrexec-daemon, e2e-l3-s256p under the PR daemon (swap-start.sh).
# Both have guivm=e2e-l3-gui, whose fake policy.Ask service never answers, so "ask" calls stay pending.
set -u
L=/root/e2e/L3/log256; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
grep L3Ask /etc/qubes/policy.d/30-e2e-l3.policy
for v in e2e-l3-b e2e-l3-gui e2e-l3-s256s; do qvm-start -q $v 2>/dev/null; done
qvm-run -q -u root --pass-io e2e-l3-gui 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nexec sleep 900\n" > /usr/local/etc/qubes-rpc/policy.Ask; chmod +x /usr/local/etc/qubes-rpc/policy.Ask; echo 10000000 > /sys/module/xen_gntalloc/parameters/limit; sync'
dpid() { pgrep -f "qrexec-daemon .* $1 " | head -1; }
for v in e2e-l3-s256s e2e-l3-s256p; do echo "$v: guivm=$(qvm-prefs $v guivm) daemon pid $(dpid $v) exe $(sha256sum /proc/$(dpid $v)/exe | cut -c1-16)"; done
echo "reference: stock daemon $(sha256sum /usr/sbin/qrexec-daemon | cut -c1-16), PR build $(rpm2cpio /root/e2e/L3/rpms/qrexec-256-f41/rpms/qubes-core-qrexec-dom0-4*.rpm | cpio -i --quiet --to-stdout ./usr/sbin/qrexec-daemon | sha256sum | cut -c1-16)"

echo; echo "== A: a policy handler (forked by qrexec-daemon) is killed by SIGKILL while the call waits for 'ask'"
for v in e2e-l3-s256s e2e-l3-s256p; do
  qvm-run -q --pass-io $v 's=$(date +%s); timeout 60 qrexec-client-vm e2e-l3-b test.L3Ask </dev/null >/tmp/a.out 2>&1; rc=$?; echo "caller exit=$rc after $(( $(date +%s)-s )) s (124 = still waiting at 60 s)"; sed "s/^/  out: /" /tmp/a.out' &
  sleep 5
  d=$(dpid $v); kids=$(pgrep -P $d | tr '\n' ' ')
  echo "$v: daemon $d children: $kids"
  for k in $kids; do kill -9 $k && echo "killed handler $k at $(date +%T)"; done
  wait $!
  echo "  daemon log: $(tail -n 3 /var/log/qubes/qrexec.$v.log | tr '\n' ' ' | cut -c1-400)"
  echo "  later normal call: $(qvm-run -q --pass-io $v 'echo x | timeout 20 qrexec-client-vm e2e-l3-b test.L3Count; echo exit=$?' | tr '\n' ' ')"
done

echo; echo "== B: all 256 policy_pending slots in use, then a local client sends MSG_SERVICE_CONNECT with an unknown ident"
cat > $L/connect.py <<'EOF'
import socket, struct, sys
s = socket.socket(socket.AF_UNIX); s.connect("/var/run/qubes/qrexec." + sys.argv[1])
h = s.recv(8); t, n = struct.unpack("<II", h); ver = s.recv(n)
s.sendall(struct.pack("<II", 0x300, 4) + ver)
body = struct.pack("<II", 0, 0) + b"L3UNMATCHED\0"
s.sendall(struct.pack("<II", 0x202, len(body)) + body)
print("sent MSG_SERVICE_CONNECT ident L3UNMATCHED; daemon closed:", s.recv(64) == b"")
EOF
for v in e2e-l3-s256s e2e-l3-s256p; do
  qvm-run -q --pass-io $v 'for i in $(seq 256); do timeout 120 qrexec-client-vm e2e-l3-b test.L3Ask </dev/null >/dev/null 2>&1 & done; sleep 1; echo started 256 calls'
  for i in $(seq 30); do n=$(pgrep -c -P $(dpid $v)); [ "$n" -ge 256 ] && break; sleep 2; done
  echo "$v: pending handlers (children of the daemon): $n"
  python3 $L/connect.py $v
  sleep 1
  echo "  daemon log: $(grep -a 'not requested or already handled' /var/log/qubes/qrexec.$v.log | tail -n 1 | cat -v | cut -c1-300)"
  echo "  daemon $(dpid $v >/dev/null && echo alive || echo GONE)"
  pkill -9 -P $(dpid $v) 2>/dev/null
done
qvm-run -q -u root --pass-io e2e-l3-gui 'pkill -f "sleep 900"'
qvm-shutdown -q --wait e2e-l3-s256s e2e-l3-s256p e2e-l3-gui e2e-l3-b
echo "== done $(date -u +%FT%TZ)"
