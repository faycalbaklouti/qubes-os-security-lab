<details><summary>Test script (dom0)</summary>

```sh
#!/bin/bash
# PR QubesOS/qubes-core-qrexec#261: control-vchan payloads over 4 KiB.
# Qubes (started beforehand by swap-start.sh):
#   x261s: stock agent, stock dom0 qrexec-daemon      x261p/y261p: PR agent, PR daemon
#   x261m: stock agent, PR daemon (mixed)              e2e-l3-b: stock agent, stock daemon (target)
set -u
L=/root/e2e/L3/log261; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
for v in e2e-l3-b e2e-l3-x261s; do qvm-start -q $v 2>/dev/null; done
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p e2e-l3-b; do
  p=$(pgrep -f "qrexec-daemon .* $v " | head -1)
  echo "$v: agent $(qvm-run -q -u root --pass-io $v 'rpm -q qubes-core-qrexec-vm') daemon pid $p exe $(sha256sum /proc/$p/exe | cut -c1-16)"
  qvm-run -q -u root --pass-io $v 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\necho arglen=\${#QREXEC_SERVICE_ARGUMENT} from=\$QREXEC_REMOTE_DOMAIN; wc -c\n" > /usr/local/etc/qubes-rpc/test.L3Count; chmod +x /usr/local/etc/qubes-rpc/test.L3Count; sync'
done
echo "reference: stock 4.3.15 qrexec-daemon $(sha256sum /usr/sbin/qrexec-daemon | cut -c1-16) (installed now), PR build $(rpm2cpio /root/e2e/L3/rpms/qrexec-261-f41/rpms/qubes-core-qrexec-dom0-4*.rpm | cpio -i --quiet --to-stdout ./usr/sbin/qrexec-daemon | sha256sum | cut -c1-16)"
alive() { p=$(pgrep -f "qrexec-daemon .* $1 " | head -1); [ -n "$p" ] && echo "daemon alive (pid $p)" || echo "daemon GONE"; }
echo; echo "== regression first: normal calls"
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p; do
  echo "$v: dom0->qube $(timeout 30 qvm-run -q --pass-io $v 'echo ok') | qube->b $(qvm-run -q --pass-io $v 'echo hi | timeout 30 qrexec-client-vm e2e-l3-b test.L3Count+short | tr "\n" " "')"
done
ARG=$(head -c 4500 /dev/zero | tr '\0' a)
CMD="echo $(head -c 5000 /dev/zero | tr '\0' b) | wc -c"
echo; echo "== A: dom0 -> qube command line of ${#CMD} bytes (qvm-run, MSG_EXEC_CMDLINE)"
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m; do
  out=$(timeout 60 qvm-run -q --pass-io $v "$CMD" 2>&1); rc=$?
  echo "$v: exit=$rc output='$(echo $out | cut -c1-120)'; $(alive $v); follow-up qvm-run: $(timeout 30 qvm-run -q --pass-io $v 'echo ok' 2>&1 | tail -1)"
  echo "  daemon log: $(tail -n 2 /var/log/qubes/qrexec.$v.log | tr '\n' ' ' | cut -c1-300)"
done
echo; echo "== B: qube -> qube call with a ${#ARG}-byte service argument (MSG_TRIGGER_SERVICE3 + MSG_EXEC_CMDLINE)"
for pair in "e2e-l3-x261p e2e-l3-y261p" "e2e-l3-x261s e2e-l3-b"; do
  set -- $pair
  out=$(qvm-run -q --pass-io $1 "echo payload | timeout 60 qrexec-client-vm $2 test.L3Count+$ARG; echo exit=\$?" 2>&1)
  echo "$1 -> $2: $(echo $out | cut -c1-200)"
  echo "  caller $(alive $1); target $(alive $2)"
  echo "  caller daemon log: $(tail -n 2 /var/log/qubes/qrexec.$1.log | tr '\n' ' ' | cut -c1-300)"
done
echo; echo "== after: normal calls"
for v in e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p; do
  echo "$v: $(timeout 30 qvm-run -q --pass-io $v 'echo dom0-call-ok' 2>&1 | tail -1)"
done
qvm-shutdown -q --wait e2e-l3-x261s e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p e2e-l3-b
echo "== done $(date -u +%FT%TZ)"

# ---- swap-start.sh (dom0 package swap while the PR-daemon qubes start)
#!/bin/bash
# Run under: flock /root/e2e/LOCK /root/e2e/L3/swap-start.sh <family> <variant> <qube>...
# Installs the given locally built dom0 RPMs (no scriptlets: they only restart dom0's own
# qrexec-policy-daemon / qubes-db-dom0 service, which must not be restarted on this shared host),
# starts the given qubes so that their per-qube dom0 daemon (qrexec-daemon / qubesdb-daemon) runs
# the new binary, then reinstalls the stock RPMs and verifies them with rpm -V.
set -u
fam=$1 var=$2; shift 2
R=/root/e2e/L3/rpms
S=/root/e2e/L3/stock-f41
L=/root/e2e/L3/swaplog; mkdir -p $L
log=$L/$fam-$var.log
exec > >(tee -a $log) 2>&1
echo "== $(date -u +%FT%TZ) swap $fam -> $var, start: $*"
case $fam in
  qrexec) pk="qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0"; bins="/usr/sbin/qrexec-daemon /usr/bin/qrexec-client /etc/qubes-rpc/policy.RegisterArgument"
          files="$R/$var/rpms/qubes-core-qrexec-4*.rpm $R/$var/rpms/qubes-core-qrexec-libs-*.rpm $R/$var/rpms/qubes-core-qrexec-dom0-*.rpm"
          stock="$S/qubes-core-qrexec-4*.rpm $S/qubes-core-qrexec-libs-*.rpm $S/qubes-core-qrexec-dom0-*.rpm";;
  qubesdb) pk="qubes-db qubes-db-libs qubes-db-dom0 python3-qubesdb"; bins="/usr/sbin/qubesdb-daemon /usr/lib64/libqubesdb.so"
          files="$R/$var/rpms/qubes-db-4*.rpm $R/$var/rpms/qubes-db-libs-*.rpm $R/$var/rpms/qubes-db-dom0-*.rpm $R/$var/rpms/python3-qubesdb-*.rpm"
          stock="$S/qubes-db-4*.rpm $S/qubes-db-libs-*.rpm $S/qubes-db-dom0-*.rpm $S/python3-qubesdb-*.rpm";;
  xen) pk="xen-libs"; bins="/usr/lib64/libxenvchan.so.4.19.0"
       files="$R/$var/xen-libs-4*.rpm"; stock="$S/xen-libs-4*.rpm";;
esac
rpm -q $pk; sha256sum $bins
rpm -Uvh --oldpackage --noscripts --notriggers $files 2>&1 | grep -v '^\s*$' | tail -6
echo "-- installed $var:"; rpm -q $pk; sha256sum $bins
for v in "$@"; do s=$(date +%s); qvm-start -q $v; echo "qvm-start $v exit=$? ($(( $(date +%s)-s )) s)"; done
case $fam in
  qrexec) for v in "$@"; do p=$(pgrep -f "qrexec-daemon .* $v " | head -1); echo "$v qrexec-daemon pid $p exe sha256 $(sha256sum /proc/$p/exe | cut -c1-64)"; done;;
  qubesdb) for v in "$@"; do x=$(xl domid $v); p=$(pgrep -f "qubesdb-daemon $x $v" | head -1); echo "$v qubesdb-daemon pid $p exe sha256 $(sha256sum /proc/$p/exe | cut -c1-64)"; done;;
esac
rpm -Uvh --oldpackage --noscripts --notriggers $stock 2>&1 | grep -v '^\s*$' | tail -6
echo "-- restored stock:"; rpm -q $pk; sha256sum $bins
rpm -V $pk && echo "rpm -V $pk: clean"
echo "== $(date -u +%FT%TZ) swap done"
```

</details>

<details><summary>dom0 package swap: PR qrexec-daemon for x261p, x261m, y261p; stock restored</summary>

```
== 2026-12-12T11:00:56Z swap qrexec -> qrexec-261-f41, start: e2e-l3-x261p e2e-l3-x261m e2e-l3-y261p
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
a6f5ca9908311597aa83e09c650f577d53133439b52199078ad65279eb9174b4  /usr/sbin/qrexec-daemon
798f09052f6bef339cfb0049caeb2c534da00136eebbd4afe73fbc802abbc210  /usr/bin/qrexec-client
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
qubes-core-qrexec-4.3.15-1.fc41.l3pr26########################################
qubes-core-qrexec-dom0-4.3.15-1.fc41.l########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-libs-4.3.15-1.fc41  ########################################
-- installed qrexec-261-f41:
qubes-core-qrexec-4.3.15-1.fc41.l3pr261.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.l3pr261.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.l3pr261.x86_64
4bb4965a7fe8fe4966db4f54e4d258e2a750a6bfe71ac1ea8c062bffba981379  /usr/sbin/qrexec-daemon
0fa8f760b661cd267be22c4733e1fc712278476c84d70d6b4406e35960fb3c9f  /usr/bin/qrexec-client
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
qvm-start e2e-l3-x261p exit=0 (7 s)
qvm-start e2e-l3-x261m exit=0 (8 s)
qvm-start e2e-l3-y261p exit=0 (8 s)
e2e-l3-x261p qrexec-daemon pid 792715 exe sha256 4bb4965a7fe8fe4966db4f54e4d258e2a750a6bfe71ac1ea8c062bffba981379
e2e-l3-x261m qrexec-daemon pid 793044 exe sha256 4bb4965a7fe8fe4966db4f54e4d258e2a750a6bfe71ac1ea8c062bffba981379
e2e-l3-y261p qrexec-daemon pid 793330 exe sha256 4bb4965a7fe8fe4966db4f54e4d258e2a750a6bfe71ac1ea8c062bffba981379
qubes-core-qrexec-4.3.15-1.fc41       ########################################
qubes-core-qrexec-dom0-4.3.15-1.fc41  ########################################
Cleaning up / removing...
qubes-core-qrexec-dom0-4.3.15-1.fc41.l########################################
qubes-core-qrexec-4.3.15-1.fc41.l3pr26########################################
qubes-core-qrexec-libs-4.3.15-1.fc41.l########################################
-- restored stock:
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-libs-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
a6f5ca9908311597aa83e09c650f577d53133439b52199078ad65279eb9174b4  /usr/sbin/qrexec-daemon
798f09052f6bef339cfb0049caeb2c534da00136eebbd4afe73fbc802abbc210  /usr/bin/qrexec-client
e56e32671e54ff84c7a739acbb291e1724c35db175f755a807df516b29757f68  /etc/qubes-rpc/policy.RegisterArgument
rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0: clean
== 2026-12-12T11:01:20Z swap done
```

</details>

<details><summary>Regression first: normal calls (stock, PR, mixed)</summary>

```
== 2026-12-12T11:02:10Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
e2e-l3-x261s: agent qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64 daemon pid 796487 exe a6f5ca9908311597
e2e-l3-x261p: agent qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr261.x86_64 daemon pid 792715 exe 4bb4965a7fe8fe49
e2e-l3-x261m: agent qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64 daemon pid 793044 exe 4bb4965a7fe8fe49
e2e-l3-y261p: agent qubes-core-qrexec-vm-4.3.15-1.fc44.l3pr261.x86_64 daemon pid 793330 exe 4bb4965a7fe8fe49
e2e-l3-b: agent qubes-core-qrexec-vm-4.3.15-1.fc44.x86_64 daemon pid 796026 exe a6f5ca9908311597
reference: stock 4.3.15 qrexec-daemon a6f5ca9908311597 (installed now), PR build 4bb4965a7fe8fe49

== regression first: normal calls
e2e-l3-x261s: dom0->qube ok | qube->b arglen=5 from=e2e-l3-x261s 3 
e2e-l3-x261p: dom0->qube ok | qube->b arglen=5 from=e2e-l3-x261p 3 
e2e-l3-x261m: dom0->qube ok | qube->b arglen=5 from=e2e-l3-x261m 3 
e2e-l3-y261p: dom0->qube ok | qube->b arglen=5 from=e2e-l3-y261p 3 
```

</details>

<details><summary>Before and after: long command line and long service argument</summary>

```
== A: dom0 -> qube command line of 5013 bytes (qvm-run, MSG_EXEC_CMDLINE)
e2e-l3-x261s: exit=0 output='5001'; daemon alive (pid 796487); follow-up qvm-run: ok
  daemon log: Server capabilities: body markup true, persistence false Entering loop 
e2e-l3-x261p: exit=0 output='5001'; daemon alive (pid 792715); follow-up qvm-run: ok
  daemon log: Server capabilities: body markup true, persistence false Entering loop 
e2e-l3-x261m: exit=0 output='5001'; daemon alive (pid 793044); follow-up qvm-run: ok
  daemon log: Server capabilities: body markup true, persistence false Entering loop 

== B: qube -> qube call with a 4500-byte service argument (MSG_TRIGGER_SERVICE3 + MSG_EXEC_CMDLINE)
e2e-l3-x261p -> e2e-l3-y261p: arglen=4500 from=e2e-l3-x261p 8 exit=0
  caller daemon alive (pid 792715); target daemon alive (pid 793330)
  caller daemon log: Server capabilities: body markup true, persistence false Entering loop 
e2e-l3-x261s -> e2e-l3-b: Request refused exit=126
  caller daemon alive (pid 796620); target daemon alive (pid 796026)
  caller daemon log: Entering loop 2026-12-12 11:02:43.156 qrexec-daemon[796487]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting 
```

</details>

<details><summary>After the long calls; extra stock run with 8-60 KB command lines</summary>

```
== after: normal calls
e2e-l3-x261s: 2026-12-12 11:02:43.745 qrexec-client[797522]: qrexec-daemon-common.c:268:connect_unix_socket: connect /var/run/qubes/qrexec.e2e-l3-x261s: No such file or directory
e2e-l3-x261p: dom0-call-ok
e2e-l3-x261m: dom0-call-ok
e2e-l3-y261p: dom0-call-ok
== done 2026-12-12T11:03:00Z

== 2026-12-12T11:10:08Z extra: larger dom0 -> qube command lines on stock (e2e-l3-x261s, stock agent + stock daemon)
cmdline 8013 bytes: exit=0 output=8001; daemon alive
cmdline 20013 bytes: exit=0 output=20001; daemon alive
cmdline 60013 bytes: exit=0 output=60001; daemon alive
Unknown capability x-canonical-private-icon-only detected
Server capabilities: body markup true, persistence false
Entering loop
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-qrexec#261 head 2e2737bfd4ae4710965fa8c5e1c3bc86b9fa3786
check-run  success    codecov/patch  https://github.com/QubesOS/qubes-core-qrexec/runs/150325694740
check-run  success    codecov/project  https://github.com/QubesOS/qubes-core-qrexec/runs/150325689836
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     success    docs/readthedocs.org:qubes-core-qrexec  https://qubes-doc--261.org.readthedocs.build/projects/core-qrexec/en/261/
status     success    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-qrexec/-/pipelines/3187758845
```

</details>
