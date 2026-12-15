#!/bin/bash
P=$1
DELAY=${2:-3}
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/s2probe-$P.log) 2>&1
client() { pgrep -f "qrexec-client -d $DEST .*qubes.Backup" >/dev/null; }
obs() {
  echo "[$1: qvm-backup running: $(kill -0 $pid 2>/dev/null && echo yes || echo no); target service connected: $(client && echo yes || echo no); backup temp dirs in dom0 /tmp: $(ls -d /tmp/tmp???????? 2>/dev/null | wc -l); in the target: $(timeout 20 qvm-run -p -u root $DEST 'echo "dd running: $(pgrep -x dd | wc -l);"; ls -l /home/user/bk | tail -1 | cut -c24-90' 2>/dev/null | tr '\n' ' ')]"
}
echo "===== cancel probe, package under test: $P, SIGINT $DELAY s after the target service starts"
hdr
ensure $DEST
inq $DEST 'rm -f /home/user/bk/*'
echo "\$ qvm-backup --yes -Z bzip2 --passphrase-file $PASS -d $DEST /home/user/bk $BIG"
qvm-backup --yes -Z bzip2 --passphrase-file $PASS -d $DEST /home/user/bk $BIG > $D/logs/s2probe-$P.client 2>&1 &
pid=$!
for i in $(seq 60); do client && break; sleep 0.5; done
sleep $DELAY
obs "before SIGINT"
echo "[$(ts) SIGINT to qvm-backup]"
kill -INT $pid
for t in 2 10 30; do
  sleep $([ $t = 2 ] && echo 2 || echo $((t == 10 ? 8 : 20)))
  obs "$t s after SIGINT"
done
grep -E "Backup error|Traceback" $D/logs/s2probe-$P.client | head -3
if client; then
  echo "\$ qubesd-query -e dom0 admin.backup.Cancel dom0 backup-run-$pid   (a second cancel)"
  qubesd-query -e dom0 admin.backup.Cancel dom0 backup-run-$pid 2>&1 | tr '\0' ' ' | cut -c1-200; echo
  sleep 5
  obs "5 s after the second cancel"
fi
kill -0 $pid 2>/dev/null && { kill -INT $pid; sleep 5; kill -KILL $pid 2>/dev/null; }
wait $pid; echo "[qvm-backup exit $?]"
if client; then echo "[the target service is still connected; killing and restarting $DEST]"; quiet qvm-kill $DEST; sleep 3; r qvm-start $DEST; inq $DEST 'su user -c "mkdir -p /home/user/bk /home/user/bk-good"'; fi
obs "end"
echo S2PROBE-DONE-$P
