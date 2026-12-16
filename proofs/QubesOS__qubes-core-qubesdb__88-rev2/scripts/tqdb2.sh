#!/bin/bash
# Run in the bare-metal host's dom0 as root after setup.sh. e2e-rv3qdb-q0 runs the base build (main ec6e8299) in the
# qube and as its dom0 qubesdb-daemon; e2e-rv3qdb-q88 runs the PR #88 revision on both sides.
set -u
E=/root/e2e/RV3QDB; mkdir -p $E
exec > >(tee -a $E/run.log) 2>&1
echo "== $(date -u +%FT%TZ) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
QS="e2e-rv3qdb-q0 e2e-rv3qdb-q88"
dpid() { pgrep -f "qubesdb-daemon $(xl domid $1) $1" | head -1; }
rss() { awk '/VmRSS/{print $2}' /proc/$(dpid $1)/status; }
for v in $QS; do echo "$v: qube $(qvm-run -q -u root --pass-io $v 'rpm -q qubes-db') dom0 daemon pid $(dpid $v) exe $(sha256sum /proc/$(dpid $v)/exe | cut -c1-64)"; done

echo; echo "== size of dom0's copy for the normal running qubes (entries x 96 bytes + value bytes, as the PR counts it)"
python3 - <<'PY'
import subprocess, qubesdb
names = subprocess.run(["qvm-ls", "--raw-data", "--running", "--fields", "NAME,CLASS"], capture_output=True, text=True).stdout.split()
for line in names:
    n, c = line.split("|")
    if c == "AdminVM" or n.startswith("e2e-rv3qdb"):
        continue
    try:
        d = qubesdb.QubesDB(n).multiread("/")
    except Exception as e:
        print(f"{n}: unreadable ({e})"); continue
    print(f"{n}: {len(d)} entries, {sum(len(v) for v in d.values())} value bytes, counted size {len(d)*96 + sum(len(v) for v in d.values())}")
PY

echo; echo "== before the flood: reads, dom0->qube write"
for v in $QS; do
  qubesdb-write -d $v /l3-dom0 hello-from-dom0
  echo "$v: /name=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /name') /l3-dom0=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /l3-dom0') dom0 daemon RSS $(rss $v) KiB"
done

echo; echo "== flood: root in each qube writes 40000 entries of 3000 bytes (about 117 MiB) with qubesdb-write"
for v in $QS; do
  r0=$(rss $v); s=$(date +%s)
  qvm-run -q -u root --pass-io $v 'bash -s' < $E/flood.sh | sed "s/^/$v: /"
  sleep 3
  n=$(qubesdb-list -d $v /l3/ 2>/dev/null | wc -l)
  echo "$v: dom0 daemon RSS $r0 -> $(rss $v) KiB, entries under /l3/ in dom0's copy: $n, $(( $(date +%s)-s )) s"
  echo "  dom0 daemon log: $(grep -c 'database size limit reached' /var/log/qubes/qubesdb.$v.log) x '$(grep -m1 'database size limit' /var/log/qubes/qubesdb.$v.log)'"
done

echo; echo "== after the flood: dom0 writes, rm frees room, a new qube write reaches dom0, watch, restart, shutdown"
for v in $QS; do
  qubesdb-write -d $v /l3-dom0 after-flood; e1=$?
  echo "$v: dom0 write exit=$e1, qube sees /l3-dom0=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /l3-dom0'), /name=$(qvm-run -q -u root --pass-io $v 'qubesdb-read /name')"
  qvm-run -q -u root --pass-io $v 'qubesdb-write /l3-late before-rm; qubesdb-rm /l3/; echo "after rm: $(qubesdb-list /l3/ | wc -l) local entries"; qubesdb-write /l3-new after-rm; (timeout 10 qubesdb-watch /l3-w > /tmp/w.out 2>&1 &); sleep 1' | sed "s/^/  /"
  sleep 1
  echo "  dom0 copy after qube rm: $(qubesdb-list -d $v /l3/ 2>/dev/null | wc -l) entries under /l3/, RSS $(rss $v) KiB"
  echo "  qube write before rm (at the limit): dom0 sees /l3-late='$(qubesdb-read -d $v /l3-late 2>&1)'"
  echo "  qube write after rm: dom0 sees /l3-new='$(qubesdb-read -d $v /l3-new 2>&1)'"
  qubesdb-write -d $v /l3-w ping; sleep 1
  echo "  watch fired in qube: $(qvm-run -q -u root --pass-io $v 'cat /tmp/w.out' | tr '\n' ' ')"
  qvm-run -q -u root --pass-io $v 'systemctl restart qubes-db; sleep 2; echo "  after restarting qubes-db in the qube: /name=$(qubesdb-read /name) /l3-dom0=$(qubesdb-read /l3-dom0) /l3-new=$(qubesdb-read /l3-new)"'
  qubesdb-write -d $v /l3-dom0 after-restart; sleep 1
  echo "  dom0 -> qube after restart: $(qvm-run -q -u root --pass-io $v 'qubesdb-read /l3-dom0')"
  s=$(date +%s); qvm-shutdown -q --wait $v; echo "  shutdown exit=$? ($(( $(date +%s)-s )) s)"
done
echo "== done $(date -u +%FT%TZ)"
