<details><summary>Test script (dom0)</summary>

```sh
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
```

</details>

<details><summary>dom0 package swap: PR qrexec-daemon for e2e-l3-s256p; stock restored</summary>

```
== 2026-12-12T11:00:47Z swap qrexec -> qrexec-256-f41, start: e2e-l3-s256p
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
a6f5ca9908311597aa83e09c650f577d53133439b52199078ad65279eb9174b4  /usr/sbin/qrexec-daemon
798f09052f6bef339cfb0049caeb2c534da00136eebbd4afe73fbc802abbc210  /usr/bin/qrexec-client
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
qubes-core-qrexec-4.3.15-1.fc41.l3pr25########################################
qubes-core-qrexec-dom0-4.3.15-1.fc41.l########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-libs-4.3.15-1.fc41  ########################################
-- installed qrexec-256-f41:
qubes-core-qrexec-4.3.15-1.fc41.l3pr256.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.l3pr256.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr256.x86_64
099522ecbb4052fc04151a2efc32f50a80efd486b594a376ce3cffe7b846e9d3  /usr/sbin/qrexec-daemon
a5ccbae9af45c152e41a83437edf0310a971c107546382d2c42ff4e61bf1835c  /usr/bin/qrexec-client
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
qvm-start e2e-l3-s256p exit=0 (7 s)
e2e-l3-s256p qrexec-daemon pid 792498 exe sha256 099522ecbb4052fc04151a2efc32f50a80efd486b594a376ce3cffe7b846e9d3
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.fc41.l########################################
qubes-core-qrexec-4.3.15-1.fc41.l3pr25########################################
qubes-core-qrexec-libs-4.3.15-1.fc41.l########################################
-- restored stock:
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
a6f5ca9908311597aa83e09c650f577d53133439b52199078ad65279eb9174b4  /usr/sbin/qrexec-daemon
798f09052f6bef339cfb0049caeb2c534da00136eebbd4afe73fbc802abbc210  /usr/bin/qrexec-client
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0: clean
== 2026-12-12T11:00:56Z swap done
```

</details>

<details><summary>Before and after: SIGKILL of the policy handler while the call waits for ask</summary>

```
== 2026-12-12T11:03:00Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
test.L3Ask * @tag:e2e-l3 @tag:e2e-l3 ask
e2e-l3-s256s: guivm=e2e-l3-gui daemon pid 798790 exe a6f5ca9908311597
e2e-l3-s256p: guivm=e2e-l3-gui daemon pid 792498 exe 099522ecbb4052fc
reference: stock daemon a6f5ca9908311597, PR build 099522ecbb4052fc

== A: a policy handler (forked by qrexec-daemon) is killed by SIGKILL while the call waits for 'ask'
e2e-l3-s256s: daemon 798790 children: 799019 799049 
killed handler 799019 at 11:03:28
killed handler 799049 at 11:03:28
caller exit=124 after 60 s (124 = still waiting at 60 s)
  daemon log: 
  later normal call: arglen=0 from=e2e-l3-s256s 2 exit=0 
e2e-l3-s256p: daemon 792498 children: 801033 801039 
killed handler 801033 at 11:04:29
killed handler 801039 at 11:04:29
caller exit=126 after 4 s (124 = still waiting at 60 s)
  out: Request refused
  daemon log: 2026-12-12 11:04:29.739 qrexec-daemon[792498]: qrexec-daemon.c:836:reap_children: Handler for connection SOCKET12 killed by signal 9, but the response (allow) was already sent 2026-12-12 11:04:29.744 qrexec-daemon[792498]: qrexec-daemon.c:848:reap_children: Handler for connection SOCKET13 killed by signal 9 
  later normal call: arglen=0 from=e2e-l3-s256p 2 exit=0 
```

</details>

<details><summary>Before and after: unmatched MSG_SERVICE_CONNECT from a local client</summary>

```
== B: all 256 policy_pending slots in use, then a local client sends MSG_SERVICE_CONNECT with an unknown ident
started 256 calls
e2e-l3-s256s: pending handlers (children of the daemon): 22
sent MSG_SERVICE_CONNECT ident L3UNMATCHED; daemon closed: True
  daemon log: 2026-12-12 11:05:43.030 qrexec-daemon[798790]: qrexec-daemon.c:611:handle_cmdline_body_from_client: Connection with ident SOCKET196 not requested or already handled
  daemon alive
started 256 calls
e2e-l3-s256p: pending handlers (children of the daemon): 1
sent MSG_SERVICE_CONNECT ident L3UNMATCHED; daemon closed: True
  daemon log: 2026-12-12 11:06:56.054 qrexec-daemon[792498]: qrexec-daemon.c:619:handle_cmdline_body_from_client: Connection with ident L3UNMATCHED not requested or already handled
  daemon alive
== done 2026-12-12T11:07:14Z
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-qrexec#256 head 0bc12b625f909973464b3412b64ad5d166fede69
check-run  success    codecov/patch  https://github.com/QubesOS/qubes-core-qrexec/runs/149228358794
check-run  success    codecov/project  https://github.com/QubesOS/qubes-core-qrexec/runs/149228351585
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    docs/readthedocs.org:qubes-core-qrexec  https://qubes-doc--256.org.readthedocs.build/projects/core-qrexec/en/256/
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-qrexec/-/pipelines/3180856306
```

</details>
