#!/bin/bash
# sec-track-a-9739 scenarios; usage: scen.sh <phase> (before|after)
P=$1
D=/root/e2e/sec-track-a-9739
L=$D/logs/$P.log
PASS=$D/pass
exec > >(tee -a "$L") 2>&1
ts() { date -u +%FT%T.%3NZ; }
run() { echo "### $(ts) \$ $*"; local s=$(date +%s.%N); "$@"; local rc=$?; echo "### exit=$rc elapsed=$(echo "$(date +%s.%N) - $s" | bc)s"; return $rc; }
state() { run qvm-ls --raw-data --fields NAME,STATE e2e-9739-dest e2e-9739-hang e2e-9739-ok; }
destprocs() { run timeout 20 qvm-run -p -u root e2e-9739-dest 'ps -eo pid,etimes,args | grep -E "qubes.Backup|qrexec-fork|cat |tee " | grep -v grep; true'; }
leftover() { run sh -c 'ls -d /var/tmp/backup_* 2>/dev/null; pgrep -af "qrexec-client.*e2e-9739|scrypt|tar|gzip|bzip2" ; true'; }
journal() { run journalctl -u qubesd --since "$1" --no-pager -o short-iso-precise; }
stuck() { pgrep -f "qrexec-client -d e2e-9739-dest user:QUBESRPC qubes.Backup" >/dev/null; }
ensure_dest() {
  if [ "$(qvm-ls --raw-data --fields STATE e2e-9739-dest)" != "Running" ]; then run qvm-start e2e-9739-dest; fi
}
unstick() {
  # used only when a backup is still stuck after the client was killed
  echo "### $(ts) backup still stuck in qubesd? checking target service and dom0 temp dir"
  destprocs; leftover
  run qvm-kill e2e-9739-dest
  for i in $(seq 30); do stuck || break; sleep 1; done; leftover
  run qvm-start e2e-9739-dest
}

echo "===== PHASE $P host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run)"
run rpm -q qubes-core-dom0 qubes-core-admin-client
run sh -c 'rpm -V qubes-core-dom0; echo rpm-V-exit=$?'
run systemctl is-active qubesd
state

echo; echo "===== S1 ($P): source error (running volume in file pool) -> qube target"
ensure_dest
[ "$(qvm-ls --raw-data --fields STATE e2e-9739-hang)" = Running ] || run qvm-start e2e-9739-hang
S=$(date '+%F %T'); state
run timeout 60 qvm-backup --yes --passphrase-file $PASS -d e2e-9739-dest /home/user/bk e2e-9739-hang
rc=$?
echo "S1 RESULT phase=$P timeout_rc=$rc"
state; destprocs; leftover
if [ $rc = 124 ] || stuck; then unstick; fi
journal "$S"
run timeout 20 qvm-run -p -u user e2e-9739-dest 'ls -l /home/user/bk'
run qvm-shutdown --wait e2e-9739-hang

echo; echo "===== S2 ($P): target qube out of space (2 MiB tmpfs), full send queue"
ensure_dest
run timeout 30 qvm-run -p -u root e2e-9739-dest 'mkdir -p /tmp/tinybk && mount -t tmpfs -o size=2M tmpfs /tmp/tinybk && chown user:user /tmp/tinybk && df -h /tmp/tinybk'
S=$(date '+%F %T')
run timeout 60 qvm-backup --yes --no-compress --passphrase-file $PASS -d e2e-9739-dest /tmp/tinybk e2e-9739-ok
rc=$?
echo "S2 RESULT phase=$P timeout_rc=$rc"
state; destprocs; leftover
if [ $rc = 124 ] || stuck; then unstick; else
  run timeout 20 qvm-run -p -u root e2e-9739-dest 'df -h /tmp/tinybk; ls -l /tmp/tinybk; rm -f /tmp/tinybk/*; umount /tmp/tinybk'
fi
journal "$S"

echo; echo "===== S3 ($P): Ctrl-C (SIGINT -> admin.backup.Cancel) during backup to qube target"
ensure_dest
S=$(date '+%F %T')
echo "### $(ts) \$ timeout 45 qvm-backup --yes -Z bzip2 --passphrase-file $PASS -d e2e-9739-dest /home/user/bk e2e-9739-ok &   (SIGINT after 3 s)"
st=$(date +%s.%N)
timeout 45 qvm-backup --yes -Z bzip2 --passphrase-file $PASS -d e2e-9739-dest /home/user/bk e2e-9739-ok &
BP=$!
sleep 3
QP=$(pgrep -f "qvm-backup --yes -Z bzip2" | head -1)
echo "### $(ts) qvm-backup pid=$QP; target-side processes before SIGINT:"
timeout 10 qvm-run -p -u root e2e-9739-dest 'ps -eo pid,etimes,args | grep -E "qubes.Backup|cat " | grep -v grep; ls -l /home/user/bk; true'
echo "### $(ts) \$ kill -INT $QP"
kill -INT $QP
wait $BP; rc=$?
echo "### exit=$rc elapsed=$(echo "$(date +%s.%N) - $st" | bc)s"
echo "S3 RESULT phase=$P timeout_rc=$rc"; stuck && echo "S3 backup service still connected right after client exit" || echo "S3 no backup service connection left right after client exit"
sleep 5
state; destprocs; leftover
if [ $rc = 124 ] || stuck; then
  echo "### $(ts) waiting 30 s more to see whether the cancelled backup finishes in qubesd"
  sleep 30; destprocs; leftover
  if stuck; then echo "### $(ts) STILL STUCK after SIGINT+35 s"; unstick; else echo "### $(ts) no stuck backup left"; fi
fi
journal "$S"
run timeout 20 qvm-run -p -u user e2e-9739-dest 'ls -l /home/user/bk; rm -f /home/user/bk/*'

echo; echo "===== S4 ($P): local dom0 target /dev/full, full send queue"
S=$(date '+%F %T')
run timeout 60 qvm-backup --yes --no-compress --passphrase-file $PASS /dev/full e2e-9739-ok
rc=$?
echo "S4 RESULT phase=$P timeout_rc=$rc"
leftover
if [ $rc = 124 ]; then
  echo "### $(ts) dom0-target backup stuck in qubesd; check whether it ever ends (60 s)"
  sleep 60; leftover
fi
journal "$S"

echo; echo "===== S5 ($P): normal-use regression"
ensure_dest
run timeout 20 qvm-run -p -u user e2e-9739-dest 'rm -rf /home/user/bk-good; mkdir -p /home/user/bk-good'
run timeout 300 qvm-backup --yes --passphrase-file $PASS -d e2e-9739-dest /home/user/bk-good e2e-9739-ok
echo "S5a backup RESULT phase=$P rc=$?"
F=$(timeout 20 qvm-run -p -u user e2e-9739-dest 'ls /home/user/bk-good/' | head -1)
run timeout 20 qvm-run -p -u user e2e-9739-dest "ls -l /home/user/bk-good/"
run timeout 300 qvm-backup-restore --verify-only --rename-conflicting --passphrase-file $PASS -d e2e-9739-dest /home/user/bk-good/$F
echo "S5a verify RESULT phase=$P rc=$?"
rm -rf $D/dom0-bk; mkdir -p $D/dom0-bk
run timeout 300 qvm-backup --yes --passphrase-file $PASS $D/dom0-bk e2e-9739-ok
echo "S5b backup RESULT phase=$P rc=$?"
F=$(ls $D/dom0-bk | head -1)
run ls -l $D/dom0-bk
run timeout 300 qvm-backup-restore --verify-only --rename-conflicting --passphrase-file $PASS $D/dom0-bk/$F
echo "S5b verify RESULT phase=$P rc=$?"
rm -rf $D/dom0-bk
state; leftover
echo "===== END PHASE $P $(ts)"
