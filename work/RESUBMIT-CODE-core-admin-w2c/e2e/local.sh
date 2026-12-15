#!/bin/bash
# L1 and L2: a slow local (dom0) target that runs out of space while chunks are waiting.
# Usage: local.sh <label of the package under test> <fill|cancel>
#   fill:   L1, the target fills up during a running backup
#   cancel: L2, Ctrl-C first, then the target fills up before the chunk being written is finished
# The target is a 300 MB file system mounted sync, which the sender writes slowly. Once the queue
# is full, the script takes all but 3 MiB of the free space with a second file, so that the backup
# runs out of space in the chunk it is writing.
P=$1
MODE=$2
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/local-$P-$MODE.log) 2>&1
T=$D/smallbk
IMG=$D/small.img
LEFT=3145728
chunks() { find /tmp -maxdepth 3 -name '*.enc' 2>/dev/null | wc -l; }
tsize() { local b; b=$(stat -c %s $T/qubes-* 2>/dev/null | head -1); echo ${b:-0}; }
avail() { df --output=avail -B1 $T | tail -1 | tr -d ' '; }
since() { echo "$(date +%s.%N) - $1" | bc | sed 's/^\./0./; s/\(\.[0-9]\).*/\1/'; }
stop_backup() {
  echo "[$(ts) sending SIGINT to qvm-backup]"
  kill -INT $pid
  for i in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
  if kill -0 $pid 2>/dev/null; then
    echo "[still running 30 s later; sending another SIGINT]"
    kill -INT $pid
    for i in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
  fi
  kill -0 $pid 2>/dev/null && { echo "[still running; SIGKILL]"; kill -KILL $pid; }
}

if [ "$MODE" = cancel ]; then
  echo "===== L2. Ctrl-C while chunks are waiting, then the local target runs out of space: 2.2 GB qube, dom0 file system mounted sync; package under test: $P"
else
  echo "===== L1. local target runs out of space while chunks are waiting: 2.2 GB qube, dom0 file system mounted sync; package under test: $P"
fi
hdr
mountpoint -q $T && umount $T
rm -f $IMG; mkdir -p $T
r truncate -s 300M $IMG
r mkfs.ext4 -q -F -m 0 $IMG
r mount -o loop,sync $IMG $T
df -h $T | tail -1
( while sleep 3; do echo "[$(date -u +%T) target file: $(tsize) bytes; free on the target: $(avail) bytes; chunks waiting in dom0 /tmp: $(chunks)]"; done ) > $D/logs/local-$P-$MODE-sampler.log 2>&1 &
sampler=$!
echo "\$ qvm-backup --yes --no-compress --passphrase-file $PASS $T $BIG"
s=$(date +%s.%N)
qvm-backup --yes --no-compress --passphrase-file $PASS $T $BIG &
pid=$!
c=$s
b=0
for i in $(seq 2400); do
  kill -0 $pid 2>/dev/null || break
  b=$(tsize)
  [ "$b" -ge 1000000 ] && [ "$(chunks)" -ge 12 ] && break
  sleep 0.2
done
HUNG=0
if kill -0 $pid 2>/dev/null && [ "$b" -ge 1000000 ] && [ "$(chunks)" -ge 12 ]; then
  echo "[$(ts) target file: $b bytes; chunks in dom0 /tmp: $(chunks), which is the one being written, ten in the queue and one more; free on the target: $(avail) bytes]"
  r fallocate -l $(( $(avail) - LEFT )) $T/filler
  echo "[$(ts) free on the target after the second file took the rest: $(avail) bytes]"
  if [ "$MODE" = cancel ]; then
    echo "[$(ts) SIGINT to qvm-backup, as Ctrl-C does]"
    c=$(date +%s.%N)
    kill -INT $pid
  fi
  last=-1; same=0; full=0; waited=0
  for i in $(seq 1600); do
    kill -0 $pid 2>/dev/null || break
    b=$(tsize)
    if [ "$b" = "$last" ]; then same=$((same+1)); else same=0; last=$b; fi
    if [ $full = 0 ] && [ $same -ge 10 ] && [ "$(avail)" -lt 1048576 ]; then
      full=1
      echo "[$(ts) the target is full and its file has not grown for 5 s: $b bytes, $(avail) bytes free; chunks in dom0 /tmp: $(chunks); qvm-backup still running]"
    fi
    if [ $full = 1 ]; then waited=$((waited+1)); [ $waited -ge 120 ] && { HUNG=1; break; }; fi
    sleep 0.5
  done
  if kill -0 $pid 2>/dev/null; then
    if [ $HUNG = 1 ]; then
      echo "[qvm-backup still running 60 s after the target became full; chunks in dom0 /tmp: $(chunks)]"
    else
      echo "[time limit of this script reached with the target file at $(tsize) bytes and $(avail) bytes free; no verdict]"
    fi
    stop_backup
  fi
else
  echo "[the queue did not fill: target file at $b bytes, chunks in dom0 /tmp: $(chunks), qvm-backup running: $(kill -0 $pid 2>/dev/null && echo yes || echo no); no verdict]"
  kill -0 $pid 2>/dev/null && stop_backup
fi
wait $pid; rc=$?
if [ "$MODE" = cancel ]; then
  echo "[exit $rc, $(since $c) s after the first SIGINT, $(since $s) s after the start; hung=$HUNG]"
else
  echo "[exit $rc after $(since $s) s; hung=$HUNG]"
fi
kill $sampler 2>/dev/null; wait $sampler 2>/dev/null
echo "[sampler, every 3 s; first line, lines where the number of chunks changes, last line]"
awk '{k=$0; sub(/^.*chunks waiting/,"",k)} NR==1 || k!=prev {print} {prev=k; last=$0} END{print last}' $D/logs/local-$P-$MODE-sampler.log | uniq | tail -24
sleep 3
for x in $(fuser -m $T 2>/dev/null | tr -s ' ' '\n' | grep -E '^[0-9]+$'); do
  if [ "$(cat /proc/$x/comm 2>/dev/null)" = tar ]; then
    echo "[a tar process of the ended backup still writes to the target (pid $x, child of $(ps -o comm= -p $(ps -o ppid= -p $x | tr -d ' '))); stopping it]"
    kill $x
  fi
done
sleep 1
echo "[afterwards: chunks left in dom0 /tmp: $(chunks); /tmp used: $(df -h /tmp | awk 'NR==2{print $3}'); qvm-backup processes: $(pgrep -c -f 'qvm-backup --yes')]"
r ls -l $T
df -h $T | tail -1
umount $T; rm -f $IMG
mountpoint -q $T && echo "[WARNING: the test target is still mounted]"
echo "[end of $MODE run $P: $(state $BIG); backup profiles left: $(ls /etc/qubes/backup/ | grep -c backup-run)]"
echo LOCAL-DONE-$P-$MODE
