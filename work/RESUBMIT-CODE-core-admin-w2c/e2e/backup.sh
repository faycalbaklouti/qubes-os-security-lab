#!/bin/bash
P=$1
SET=${2:-full}
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/backup-$P.log) 2>&1
client() { pgrep -f "qrexec-client -d $DEST .*qubes.Backup" >/dev/null; }
chunks() { find /tmp -maxdepth 3 -name '*.enc' 2>/dev/null | wc -l; }
journal() { echo "\$ journalctl -u qubesd --since '$1' | grep -i backup"; journalctl -u qubesd --since "$1" --no-pager -o short-iso | grep -i -E "backup|Traceback|Error" | tail -12; }
deadline() {
  local secs=$1; shift
  echo "\$ $*"
  local s=$(date +%s.%N)
  "$@" &
  local pid=$! w=0
  while kill -0 $pid 2>/dev/null && [ $w -lt $secs ]; do sleep 1; w=$((w+1)); done
  HUNG=0
  if kill -0 $pid 2>/dev/null; then
    HUNG=1
    echo "[no result after $secs s; target service still connected: $(client && echo yes || echo no); chunks waiting in dom0: $(chunks)]"
    echo "[sending SIGINT to qvm-backup, as Ctrl-C does]"
    kill -INT $pid
    for i in $(seq 25); do kill -0 $pid 2>/dev/null || break; sleep 1; done
    if kill -0 $pid 2>/dev/null; then
      echo "[still running 25 s after the first SIGINT; sending a second one]"
      kill -INT $pid
      for i in $(seq 25); do kill -0 $pid 2>/dev/null || break; sleep 1; done
    fi
    if kill -0 $pid 2>/dev/null; then echo "[still running; SIGKILL]"; kill -KILL $pid; fi
  fi
  wait $pid; local rc=$?
  echo "[exit $rc after $(echo "$(date +%s.%N) - $s" | bc | sed 's/^\./0./; s/\(\.[0-9]\).*/\1/') s; hung=$HUNG]"
  return $rc
}
settle() {
  for i in $(seq 20); do client || break; sleep 1; done
  echo "[afterwards: target service still connected: $(client && echo yes || echo no); chunks left in dom0 /tmp: $(chunks); /tmp used: $(df -h /tmp | awk 'NR==2{print $3}')]"
  if client; then echo "[removing the stuck service by killing and restarting $DEST]"; quiet qvm-kill $DEST; sleep 3; r qvm-start $DEST; fi
}

echo "===== backup scenarios, package under test: $P ($SET)"
hdr
ensure $DEST

echo; echo "===== S1. source error: running qube in a file pool, backup to a qube"
ensure $SRC
S=$(date '+%F %T')
deadline 60 qvm-backup --yes --passphrase-file $PASS -d $DEST /home/user/bk $SRC
settle
journal "$S"
r qvm-shutdown --wait $SRC

echo; echo "===== S2. Ctrl-C during a backup to a qube"
ensure $DEST
S=$(date '+%F %T')
inq $DEST 'rm -f /home/user/bk/*'
echo "\$ qvm-backup --yes -Z bzip2 --passphrase-file $PASS -d $DEST /home/user/bk $BIG   (SIGINT once the target has received data)"
s=$(date +%s.%N)
qvm-backup --yes -Z bzip2 --passphrase-file $PASS -d $DEST /home/user/bk $BIG &
pid=$!
for i in $(seq 120); do [ "$(timeout 20 qvm-run -p -u root $DEST 'stat -c %s /home/user/bk/* 2>/dev/null | head -1' 2>/dev/null)" -gt 0 ] 2>/dev/null && break; sleep 1; done
echo "[bytes in the target's backup file: $(timeout 20 qvm-run -p -u root $DEST 'stat -c %s /home/user/bk/* | head -1' 2>/dev/null)]"
echo "[$(ts) SIGINT to qvm-backup]"
c=$(date +%s.%N)
kill -INT $pid
for i in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
if kill -0 $pid 2>/dev/null; then
  echo "[qvm-backup still running 30 s after SIGINT; target service still connected: $(client && echo yes || echo no)]"
  echo "[sending a second SIGINT]"
  kill -INT $pid
  for i in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
  kill -0 $pid 2>/dev/null && { echo "[still running; SIGKILL]"; kill -KILL $pid; }
fi
wait $pid; rc=$?
echo "[exit $rc, $(echo "$(date +%s.%N) - $c" | bc | sed 's/^\./0./; s/\(\.[0-9]\).*/\1/') s after the first SIGINT]"
settle
journal "$S"
inq $DEST 'ls -l /home/user/bk; rm -f /home/user/bk/*'

echo; echo "===== S3. target runs out of space while chunks are waiting: 2.2 GB qube, 300 MB target file system mounted sync"
ensure $DEST
inq $DEST 'umount /home/user/smallbk 2>/dev/null; rm -f /home/user/small.img; mkdir -p /home/user/smallbk; truncate -s 300M /home/user/small.img && mkfs.ext4 -q -F /home/user/small.img && mount -o loop,sync /home/user/small.img /home/user/smallbk && chown user:user /home/user/smallbk && df -h /home/user/smallbk | tail -1'
S=$(date '+%F %T')
( while sleep 3; do echo "[$(date -u +%T) chunks waiting in dom0 /tmp: $(chunks); target service connected: $(client && echo yes || echo no)]"; done ) > $D/logs/backup-$P-S3-sampler.log 2>&1 &
sampler=$!
echo "\$ qvm-backup --yes --no-compress --passphrase-file $PASS -d $DEST /home/user/smallbk $BIG"
s=$(date +%s.%N)
qvm-backup --yes --no-compress --passphrase-file $PASS -d $DEST /home/user/smallbk $BIG &
pid=$!
for i in $(seq 60); do client && break; sleep 0.5; done
gone=0; HUNG=0
for i in $(seq 900); do
  kill -0 $pid 2>/dev/null || break
  if client; then gone=0; else gone=$((gone+1)); fi
  if [ $gone -ge 60 ]; then HUNG=1; break; fi
  sleep 1
done
if [ $HUNG = 1 ]; then
  echo "[qvm-backup still running 60 s after the target service ended; chunks waiting in dom0: $(chunks)]"
  echo "[sending SIGINT to qvm-backup, as Ctrl-C does]"
  kill -INT $pid
  for i in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
  kill -0 $pid 2>/dev/null && { echo "[still running; SIGKILL]"; kill -KILL $pid; }
fi
wait $pid; rc=$?
echo "[exit $rc after $(echo "$(date +%s.%N) - $s" | bc | sed 's/^\./0./; s/\(\.[0-9]\).*/\1/') s; hung=$HUNG]"
kill $sampler 2>/dev/null; wait $sampler 2>/dev/null
echo "[sampler, every 3 s; first line, lines where the state changes, last line]"
awk '{k=$0; sub(/^\[[0-9:]+ /,"",k)} NR==1 || k!=prev {print} {prev=k; last=$0} END{print last}' $D/logs/backup-$P-S3-sampler.log | uniq | tail -40
settle
journal "$S"
inq $DEST 'df -h /home/user/smallbk | tail -1; ls -l /home/user/smallbk | tail -3; umount /home/user/smallbk; rm -f /home/user/small.img'

if [ "$SET" = full ]; then
echo; echo "===== K1. target qube out of space before any chunk waits: 25 MB qube, 2 MB tmpfs"
ensure $DEST
inq $DEST 'mkdir -p /tmp/tinybk && mount -t tmpfs -o size=2M tmpfs /tmp/tinybk && chown user:user /tmp/tinybk'
deadline 90 qvm-backup --yes --no-compress --passphrase-file $PASS -d $DEST /tmp/tinybk $OK
settle
inq $DEST 'umount /tmp/tinybk'

echo; echo "===== K2. dom0 target that can't be written: /dev/full"
deadline 90 qvm-backup --yes --no-compress --passphrase-file $PASS /dev/full $OK

echo; echo "===== K3. normal backup to a qube, then verify"
ensure $DEST
inq $DEST 'rm -rf /home/user/bk-good; su user -c "mkdir -p /home/user/bk-good"'
rt timeout 300 qvm-backup --yes --passphrase-file $PASS -d $DEST /home/user/bk-good $OK
f=$(timeout 30 qvm-run -p -u user $DEST 'ls /home/user/bk-good/' | head -1)
inq $DEST 'ls -l /home/user/bk-good/'
rt timeout 300 qvm-backup-restore --verify-only --rename-conflicting --passphrase-file $PASS -d $DEST /home/user/bk-good/$f

echo; echo "===== K4. normal backup to dom0, then verify"
rm -rf $D/dom0-bk; mkdir -p $D/dom0-bk
rt timeout 300 qvm-backup --yes --passphrase-file $PASS $D/dom0-bk $OK
r ls -l $D/dom0-bk
rt timeout 300 qvm-backup-restore --verify-only --rename-conflicting --passphrase-file $PASS $D/dom0-bk/$(ls $D/dom0-bk | head -1)
rm -rf $D/dom0-bk
fi
echo; echo "[end of run $P: $(state $DEST $SRC $OK $BIG)]"
echo "[/tmp used in dom0: $(df -h /tmp | awk 'NR==2{print $3}'); backup profiles left: $(ls /etc/qubes/backup/ | grep -c backup-run)]"
echo BACKUP-DONE-$P
