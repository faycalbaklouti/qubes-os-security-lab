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
