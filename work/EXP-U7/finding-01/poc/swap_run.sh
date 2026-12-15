#!/bin/bash
# EXP-U7: live after-test of both fixes on perf3bm (run under flock /root/e2e/LOCK).
# Swaps three qubes-core-dom0 4.3.53 files, restarts qubesd, runs the tests, restores, verifies.
L=/root/e2e/EXP-U7
SP=/usr/lib/python3.13/site-packages/qubes
FILES="api/misc.py vm/dispvm.py vm/mix/dvmtemplate.py"
say() { echo "== $(date -u +%FT%TZ) $*"; }
susp() { dmsetup info -c -o name,attr --noheadings 2>/dev/null | awk '$2 ~ /s/' | wc -l; }
restore() {
  for f in $FILES; do
    d=$(dirname $f); b=$(basename $f .py)
    cp -a $L/backup/$b.py $SP/$f
    cp -a $L/backup/pyc-$b/. $SP/$d/__pycache__/
  done
  systemctl restart qubesd
  for i in $(seq 1 60); do qubesd-query -e dom0 admin.vm.List dom0 >/dev/null 2>&1 && break; sleep 1; done
  say "restored stock files, qubesd $(systemctl is-active qubesd)"
  rpm -V qubes-core-dom0 && say "rpm -V qubes-core-dom0: clean"
  for f in $FILES; do sha256sum $SP/$f; done
  say "suspended dm devices: $(susp)"
  echo "$(date -u +%FT%TZ) EXP-U7 END qubes-core-dom0 4.3.53 file swap restored (rpm -V clean=$(rpm -V qubes-core-dom0 >/dev/null 2>&1 && echo yes || echo no))" >> /root/e2e/SWAP.log
}
say "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0
say "suspended dm devices before: $(susp)"
rpm -V qubes-core-dom0 && say "rpm -V before: clean"
mkdir -p $L/backup
for f in $FILES; do
  d=$(dirname $f); b=$(basename $f .py)
  cp -a $SP/$f $L/backup/$b.py
  mkdir -p $L/backup/pyc-$b; cp -a $SP/$d/__pycache__/$b.cpython-313*.pyc $L/backup/pyc-$b/
  cmp $SP/$f $L/swap/stock/$b.py || { say "stock mismatch for $f, abort"; exit 1; }
done
say "##### finding-02 BEFORE (stock files, same lock window)"
$L/f2_preload.sh </dev/null 2>&1
echo "$(date -u +%FT%TZ) EXP-U7 START qubes-core-dom0 4.3.53 file swap (api/misc.py vm/dispvm.py vm/mix/dvmtemplate.py), qubesd restart, boot_id $(cat /proc/sys/kernel/random/boot_id)" >> /root/e2e/SWAP.log
trap restore EXIT
for f in $FILES; do b=$(basename $f .py); cat $L/swap/patched/$b.py > $SP/$f; done
systemctl restart qubesd
for i in $(seq 1 60); do qubesd-query -e dom0 admin.vm.List dom0 >/dev/null 2>&1 && break; sleep 1; done
say "patched files in place, qubesd $(systemctl is-active qubesd)"
for f in $FILES; do sha256sum $SP/$f; done

say "##### finding-01 AFTER: same request from e2e-u7-a (its QubesDB still holds $(qvm-run -p --no-gui -u user e2e-u7-a 'qubesdb-list /features-request/ | wc -l' </dev/null) entries)"
$L/f1_cross.sh e2e-u7-a e2e-u7-b 20000 d </dev/null 2>&1
say "##### finding-01 regression: a small request (3 entries) from e2e-u7-b"
qvm-run -p --no-gui -u user e2e-u7-b 'for i in 1 2 3; do qubesdb-write /features-request/supported-rpc.u7ok.$i 1; done; qrexec-client-vm dom0 qubes.FeaturesRequest </dev/null; echo "features_request_rc=$?"' </dev/null 2>&1
say "supported-rpc.* on e2e-u7-b: $(qvm-features e2e-u7-b </dev/null | grep '^supported-rpc' | tr -s ' ' | tr '\n' ';')"

say "##### finding-02 AFTER"
$L/f2_preload.sh </dev/null 2>&1
say "##### finding-02 regression (unchanged template)"
$L/f2_regress.sh </dev/null 2>&1
say "journal lines about discarded preloads:"
journalctl -u qubesd --since "-6 min" --no-pager 2>/dev/null | grep -i -E "Discarding preloaded|outdated" | tail -n 6 | cut -c1-220
say "tests finished, restoring"
