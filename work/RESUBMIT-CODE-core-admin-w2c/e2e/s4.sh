#!/bin/bash
# S4: Ctrl-C while chunks are waiting for a slow target, then the target runs out of space
# before the chunk being written is finished. Usage: s4.sh <label of the package under test>
P=$1
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/s4-$P.log) 2>&1
client() { pgrep -f "qrexec-client -d $DEST .*qubes.Backup" >/dev/null; }
chunks() { find /tmp -maxdepth 3 -name '*.enc' 2>/dev/null | wc -l; }
tsize() { timeout 20 qvm-run -p -u root $DEST 'stat -c %s /home/user/smallbk/qubes-backup-* 2>/dev/null | head -1' 2>/dev/null; }
since() { echo "$(date +%s.%N) - $1" | bc | sed 's/^\./0./; s/\(\.[0-9]\).*/\1/'; }

echo "===== S4. Ctrl-C while chunks are waiting, then the target runs out of space: 2.2 GB qube, 300 MB target file system mounted sync; package under test: $P"
hdr
ensure $DEST
inq $DEST 'umount /home/user/smallbk 2>/dev/null; rm -f /home/user/small.img; mkdir -p /home/user/smallbk; truncate -s 300M /home/user/small.img && mkfs.ext4 -q -F /home/user/small.img && mount -o loop,sync /home/user/small.img /home/user/smallbk && chown user:user /home/user/smallbk && df -h /home/user/smallbk | tail -1'
S=$(date '+%F %T')
echo "\$ qvm-backup --yes --no-compress --passphrase-file $PASS -d $DEST /home/user/smallbk $BIG   (SIGINT once the third 100 MB chunk is being written and the queue is full)"
s=$(date +%s.%N)
qvm-backup --yes --no-compress --passphrase-file $PASS -d $DEST /home/user/smallbk $BIG &
pid=$!
b=0
for i in $(seq 400); do
  kill -0 $pid 2>/dev/null || break
  b=$(tsize); b=${b:-0}
  [ "$b" -ge 222000000 ] 2>/dev/null && [ "$(chunks)" -ge 11 ] && break
  sleep 0.5
done
if ! kill -0 $pid 2>/dev/null; then
  wait $pid
  echo "[qvm-backup ended with $? before the cancel point (target file at $b bytes); S4 not run]"
  echo S4-DONE-$P
  exit 1
fi
echo "[$(ts) target file: $b bytes of 264241152 that fit; chunks waiting in dom0: $(chunks); target service connected: $(client && echo yes || echo no)]"
echo "[$(ts) SIGINT to qvm-backup, as Ctrl-C does]"
c=$(date +%s.%N)
kill -INT $pid
sleep 1
echo "[$(ts) 1 s after the SIGINT: qvm-backup running: $(kill -0 $pid 2>/dev/null && echo yes || echo no); target service connected: $(client && echo yes || echo no); target file: $(tsize) bytes]"
gone=0; HUNG=0; ended=""
for i in $(seq 400); do
  kill -0 $pid 2>/dev/null || break
  if client; then gone=0; else
    [ $gone = 0 ] && { ended=$(since $c); echo "[$(ts) the target service has ended, $ended s after the SIGINT; qvm-backup still running]"; }
    gone=$((gone+1))
  fi
  if [ $gone -ge 60 ]; then HUNG=1; break; fi
  sleep 1
done
if [ $HUNG = 1 ]; then
  echo "[qvm-backup still running 60 s after the target service ended; chunks waiting in dom0: $(chunks)]"
  echo "[sending a second SIGINT to qvm-backup]"
  kill -INT $pid
  for i in $(seq 30); do kill -0 $pid 2>/dev/null || break; sleep 1; done
  kill -0 $pid 2>/dev/null && { echo "[still running; SIGKILL]"; kill -KILL $pid; }
fi
wait $pid; rc=$?
echo "[exit $rc, $(since $c) s after the first SIGINT, $(since $s) s after the start; hung=$HUNG]"
for i in $(seq 20); do client || break; sleep 1; done
echo "[afterwards: target service still connected: $(client && echo yes || echo no); chunks left in dom0 /tmp: $(chunks); /tmp used: $(df -h /tmp | awk 'NR==2{print $3}')]"
if client; then echo "[removing the stuck service by killing and restarting $DEST]"; quiet qvm-kill $DEST; sleep 3; r qvm-start $DEST; fi
echo "\$ journalctl -u qubesd --since '$S' | grep -i backup"; journalctl -u qubesd --since "$S" --no-pager -o short-iso | grep -i -E "backup|Traceback|Error" | tail -12
inq $DEST 'df -h /home/user/smallbk | tail -1; ls -l /home/user/smallbk | tail -3; umount /home/user/smallbk; rm -f /home/user/small.img'
echo "[end of S4 $P: $(state $DEST $BIG); /tmp used in dom0: $(df -h /tmp | awk 'NR==2{print $3}')]"
echo S4-DONE-$P
