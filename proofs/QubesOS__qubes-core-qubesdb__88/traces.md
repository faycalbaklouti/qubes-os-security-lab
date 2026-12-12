<details><summary>Test script (dom0) and the in-qube flood script</summary>

```sh
#!/bin/bash
# PRs QubesOS/qubes-core-qubesdb#88 (per-VM dom0 quotas) and #89 (hygiene), against a build of main (ec6e8299).
# e2e-l3-q0: base build in the qube and in its dom0 qubesdb-daemon; e2e-l3-q88 / e2e-l3-q89: PR builds on both sides.
set -u
L=/root/e2e/L3/logqdb; mkdir -p $L
exec > >(tee -a $L/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}')"
QS="e2e-l3-q0 e2e-l3-q88 e2e-l3-q89"
dpid() { pgrep -f "qubesdb-daemon $(xl domid $1) $1" | head -1; }
rss() { awk '/VmRSS/{print $2}' /proc/$(dpid $1)/status; }
for v in $QS; do echo "$v: qube $(qvm-run -q -u root --pass-io $v 'rpm -q qubes-db') dom0 daemon pid $(dpid $v) exe $(sha256sum /proc/$(dpid $v)/exe | cut -c1-16)"; done
for b in qdb-base-f41 qdb-88-f41 qdb-89-f41; do echo "reference $b qubesdb-daemon $(rpm2cpio /root/e2e/L3/rpms/$b/rpms/qubes-db-4*.rpm | cpio -i --quiet --to-stdout ./usr/sbin/qubesdb-daemon | sha256sum | cut -c1-16)"; done

echo; echo "== regression before the flood: qube start already worked; reads, dom0->qube write, watches"
for v in $QS; do
  qubesdb-write -d $v /l3-dom0 hello-from-dom0
  echo "$v: /name=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /name') /l3-dom0=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /l3-dom0') dom0 daemon RSS ${rss_v:-}$(rss $v) KiB"
done

echo; echo "== flood: root in each qube writes 40000 entries of 3000 bytes (about 117 MiB) with qubesdb-write"
cat > $L/flood.sh <<'EOF'
v=$(head -c 2250 /dev/urandom | base64 -w0)
i=0; fails=0
while [ $i -lt 40000 ]; do
  args=""; j=0
  while [ $j -lt 200 ]; do args="$args /l3/e$i $v"; i=$((i+1)); j=$((j+1)); done
  qubesdb-write $args 2>/dev/null || fails=$((fails+1))
done
echo "qubesdb-write batches failed in the qube: $fails of 200; local entries: $(qubesdb-list /l3/ | wc -l)"
EOF
for v in $QS; do
  r0=$(rss $v); s=$(date +%s)
  qvm-run -q -u root --pass-io $v 'bash -s' < $L/flood.sh | sed "s/^/$v: /"
  sleep 3
  n=$(qubesdb-list -d $v /l3/ 2>/dev/null | wc -l)
  echo "$v: dom0 daemon RSS $r0 -> $(rss $v) KiB, entries under /l3/ in dom0's copy: $n, $(( $(date +%s)-s )) s"
  echo "  dom0 daemon log: $(tail -n 2 /var/log/qubes/qubesdb.$v.log 2>/dev/null | tr '\n' ' ' | cut -c1-200)"
done

echo; echo "== after the flood: dom0 writes still land, qube still works, restart of the qube's qubesdb, shutdown/start"
for v in $QS; do
  qubesdb-write -d $v /l3-dom0 after-flood; e1=$?
  echo "$v: dom0 write exit=$e1, qube sees /l3-dom0=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /l3-dom0'), /name=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /name')"
  qvm-run -q -u root --pass-io $v 'qubesdb-rm /l3/; echo "after rm: $(qubesdb-list /l3/ | wc -l) local entries"; (timeout 10 qubesdb-watch /l3-w > /tmp/w.out 2>&1 &); sleep 1' | sed "s/^/  /"
  qubesdb-write -d $v /l3-w ping; sleep 1
  echo "  watch fired in qube: $(qvm-run -q -u root --pass-io $v 'cat /tmp/w.out' | tr '\n' ' ')"
  echo "  dom0 copy after qube rm: $(qubesdb-list -d $v /l3/ 2>/dev/null | wc -l) entries, RSS $(rss $v) KiB"
  qvm-run -q -u root --pass-io $v 'systemctl restart qubes-db; sleep 2; echo "  after restarting qubes-db in the qube: /name=$(qubesdb-read /name) /l3-dom0=$(qubesdb-read /l3-dom0)"'
  qubesdb-write -d $v /l3-dom0 after-restart; sleep 1
  echo "  dom0 -> qube after restart: $(qvm-run -q -u root --pass-io $v 'qubesdb-read /l3-dom0')"
  s=$(date +%s); qvm-shutdown -q --wait $v; echo "  shutdown exit=$? ($(( $(date +%s)-s )) s)"
done
echo "== done $(date -u +%FT%TZ)"

# ---- swap-start.sh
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

<details><summary>dom0 package swaps: base build for e2e-l3-q0, PR build for e2e-l3-q88; stock restored</summary>

```
== 2026-12-12T11:01:20Z swap qubesdb -> qdb-base-f41, start: e2e-l3-q0
qubes-db-4.3.3-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
python3-qubesdb-4.3.3-1.fc41.x86_64
fb0b4327dff0da60a1d43d419f7ade7a6cefd3a9f1c5caded36bff24482af69f  /usr/sbin/qubesdb-daemon
93bd2e901712e136300db111898bfee8ff5f53ffed273b7018b214cefdcbd52a  /usr/lib64/libqubesdb.so
python3-qubesdb-4.3.4-1.fc41.l3base   
Cleaning up / removing...
qubes-db-dom0-4.3.3-1.fc41            
python3-qubesdb-4.3.3-1.fc41          
qubes-db-4.3.3-1.fc41                 
qubes-db-libs-4.3.3-1.fc41            
-- installed qdb-base-f41:
qubes-db-4.3.4-1.fc41.l3base.x86_64
qubes-db-libs-4.3.4-1.fc41.l3base.x86_64
qubes-db-dom0-4.3.4-1.fc41.l3base.x86_64
python3-qubesdb-4.3.4-1.fc41.l3base.x86_64
5b91686c8c9d2a8e720c5d2ff87fda2f26ffa4b82f51e91242e293ffe8d9fc99  /usr/sbin/qubesdb-daemon
16c6bf741476c9f0b5f53e9d4b32df78310e65c85b4a9e08185057f4c2bd1574  /usr/lib64/libqubesdb.so
qvm-start e2e-l3-q0 exit=0 (8 s)
e2e-l3-q0 qubesdb-daemon pid 793578 exe sha256 5b91686c8c9d2a8e720c5d2ff87fda2f26ffa4b82f51e91242e293ffe8d9fc99
python3-qubesdb-4.3.3-1.fc41          
Cleaning up / removing...
qubes-db-dom0-4.3.4-1.fc41.l3base     
python3-qubesdb-4.3.4-1.fc41.l3base   
qubes-db-4.3.4-1.fc41.l3base          
qubes-db-libs-4.3.4-1.fc41.l3base     
-- restored stock:
qubes-db-4.3.3-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
python3-qubesdb-4.3.3-1.fc41.x86_64
fb0b4327dff0da60a1d43d419f7ade7a6cefd3a9f1c5caded36bff24482af69f  /usr/sbin/qubesdb-daemon
93bd2e901712e136300db111898bfee8ff5f53ffed273b7018b214cefdcbd52a  /usr/lib64/libqubesdb.so
rpm -V qubes-db qubes-db-libs qubes-db-dom0 python3-qubesdb: clean
== 2026-12-12T11:01:28Z swap done
== 2026-12-12T11:01:28Z swap qubesdb -> qdb-88-f41, start: e2e-l3-q88
qubes-db-4.3.3-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
python3-qubesdb-4.3.3-1.fc41.x86_64
fb0b4327dff0da60a1d43d419f7ade7a6cefd3a9f1c5caded36bff24482af69f  /usr/sbin/qubesdb-daemon
93bd2e901712e136300db111898bfee8ff5f53ffed273b7018b214cefdcbd52a  /usr/lib64/libqubesdb.so
python3-qubesdb-4.3.4-1.fc41.l3pr88   
Cleaning up / removing...
qubes-db-dom0-4.3.3-1.fc41            
python3-qubesdb-4.3.3-1.fc41          
qubes-db-4.3.3-1.fc41                 
qubes-db-libs-4.3.3-1.fc41            
-- installed qdb-88-f41:
qubes-db-4.3.4-1.fc41.l3pr88.x86_64
qubes-db-libs-4.3.4-1.fc41.l3pr88.x86_64
qubes-db-dom0-4.3.4-1.fc41.l3pr88.x86_64
python3-qubesdb-4.3.4-1.fc41.l3pr88.x86_64
b36ff99b605adc3fa4f483420b40ec23f72d852b21b52f072ad3612dbcad5fae  /usr/sbin/qubesdb-daemon
1eafde53f3e949bf3aacf9db1ddd72ee21f5a476f5dc67370de87c575f7894f6  /usr/lib64/libqubesdb.so
qvm-start e2e-l3-q88 exit=0 (7 s)
e2e-l3-q88 qubesdb-daemon pid 793863 exe sha256 b36ff99b605adc3fa4f483420b40ec23f72d852b21b52f072ad3612dbcad5fae
python3-qubesdb-4.3.3-1.fc41          
Cleaning up / removing...
qubes-db-dom0-4.3.4-1.fc41.l3pr88     
python3-qubesdb-4.3.4-1.fc41.l3pr88   
qubes-db-4.3.4-1.fc41.l3pr88          
qubes-db-libs-4.3.4-1.fc41.l3pr88     
-- restored stock:
qubes-db-4.3.3-1.fc41.x86_64
qubes-db-libs-4.3.3-1.fc41.x86_64
qubes-db-dom0-4.3.3-1.fc41.x86_64
python3-qubesdb-4.3.3-1.fc41.x86_64
fb0b4327dff0da60a1d43d419f7ade7a6cefd3a9f1c5caded36bff24482af69f  /usr/sbin/qubesdb-daemon
93bd2e901712e136300db111898bfee8ff5f53ffed273b7018b214cefdcbd52a  /usr/lib64/libqubesdb.so
rpm -V qubes-db qubes-db-libs qubes-db-dom0 python3-qubesdb: clean
== 2026-12-12T11:01:37Z swap done
```

</details>

<details><summary>Versions and daemon hashes</summary>

```
== 2026-12-12T11:07:14Z dom0 6.18.64-1.qubes.fc41.x86_64 xen 4.19.6
e2e-l3-q0: qube qubes-db-4.3.4-1.fc44.l3base.x86_64 dom0 daemon pid 793578 exe 5b91686c8c9d2a8e
e2e-l3-q88: qube qubes-db-4.3.4-1.fc44.l3pr88.x86_64 dom0 daemon pid 793863 exe b36ff99b605adc3f
e2e-l3-q89: qube qubes-db-4.3.4-1.fc44.l3pr89.x86_64 dom0 daemon pid 794224 exe 95ad9d98983e1312
reference qdb-base-f41 qubesdb-daemon e3b0c44298fc1c14
reference qdb-88-f41 qubesdb-daemon e3b0c44298fc1c14
reference qdb-89-f41 qubesdb-daemon e3b0c44298fc1c14
```

</details>

<details><summary>Before: base build (main ec6e8299), qube e2e-l3-q0</summary>

```
== regression before the flood: qube start already worked; reads, dom0->qube write, watches
e2e-l3-q0: /name=e2e-l3-q0 /l3-dom0=hello-from-dom0 dom0 daemon RSS 2124 KiB
== flood: root in each qube writes 40000 entries of 3000 bytes (about 117 MiB) with qubesdb-write
e2e-l3-q0: qubesdb-write batches failed in the qube: 0 of 200; local entries: 40000
e2e-l3-q0: dom0 daemon RSS 2124 -> 124000 KiB, entries under /l3/ in dom0's copy: 40000, 281 s
  dom0 daemon log: 
== after the flood: dom0 writes still land, qube still works, restart of the qube's qubesdb, shutdown/start
e2e-l3-q0: dom0 write exit=0, qube sees /l3-dom0=after-flood, /name=e2e-l3-q0
  after rm: 0 local entries
  watch fired in qube: /l3-w 
  dom0 copy after qube rm: 0 entries, RSS 32716 KiB
  after restarting qubes-db in the qube: /name=e2e-l3-q0 /l3-dom0=after-flood
  dom0 -> qube after restart: after-restart
  shutdown exit=0 (4 s)
== done 2026-12-12T11:21:08Z
```

</details>

<details><summary>After: this PR, qube e2e-l3-q88</summary>

```
== regression before the flood: qube start already worked; reads, dom0->qube write, watches
e2e-l3-q88: /name=e2e-l3-q88 /l3-dom0=hello-from-dom0 dom0 daemon RSS 2000 KiB
== flood: root in each qube writes 40000 entries of 3000 bytes (about 117 MiB) with qubesdb-write
e2e-l3-q88: qubesdb-write batches failed in the qube: 0 of 200; local entries: 40000
e2e-l3-q88: dom0 daemon RSS 2000 -> 19040 KiB, entries under /l3/ in dom0's copy: 5592, 285 s
  dom0 daemon log: VM quota exceeded, refusing writes that need more room 
== after the flood: dom0 writes still land, qube still works, restart of the qube's qubesdb, shutdown/start
e2e-l3-q88: dom0 write exit=0, qube sees /l3-dom0=after-flood, /name=e2e-l3-q88
  after rm: 0 local entries
  watch fired in qube: /l3-w 
  dom0 copy after qube rm: 0 entries, RSS 5172 KiB
  after restarting qubes-db in the qube: /name=e2e-l3-q88 /l3-dom0=after-flood
  dom0 -> qube after restart: after-restart
  shutdown exit=0 (4 s)
== done 2026-12-12T11:21:08Z
```

</details>

<details><summary>Unit tests / CI on the PR head (GitHub checks)</summary>

```
PR QubesOS/qubes-core-qubesdb#88 head d6b5e2834ba2fbb324be3b4cbcf5ec297fe21974
status     success    policy/qubesos/code-signing  https://www.qubes-os.org/doc/code-signing/
status     pending    policy/qubesos/maintainer-tag  
status     failure    continuous-integration/pullrequest  https://gitlab.com/QubesOS/qubes-core-qubesdb/-/pipelines/3187759598
note: r4.3:build:vm-win10 (job 18899277883) failed in the CI runner before compiling: 'Failed to start vm: qrexec call failed: QubesMemoryError / Not enough memory to start domain' (https://gitlab.com/QubesOS/qubes-core-qubesdb/-/jobs/18899277883). All Linux build, install and reproducibility jobs passed.
```

</details>
