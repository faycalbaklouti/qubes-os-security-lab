#!/bin/bash
# EXP-U5: run the finding-01 PoC with the patched mic.py loaded in qubesd, under /root/e2e/LOCK.
set -u
L=/root/e2e/exp-u5; cd $L
D=/usr/lib/python3.13/site-packages/qubesguidaemon
log(){ echo "$(date -u +%FT%TZ) EXP-U5 $*" | tee -a /root/e2e/SWAP.log; }
restore(){
  rm -rf $D && cp -a $L/qubesguidaemon.stock $D
  systemctl restart qubesd; sleep 5
  log "END restored qubes-gui-dom0 mic.py, rpm -V clean=[$(rpm -V qubes-gui-dom0 | tr '\n' ' ')], qubesd $(systemctl is-active qubesd)"
}
exec 9>/root/e2e/LOCK; flock 9
echo "lock taken $(date -u)"
if qvm-ls --raw-data --fields name,state | grep -E "Transient" ; then echo "note: transient qubes listed above"; fi
dmsetup info -c -o name,attr | awk '$2 ~ /s/' | head
rpm -V qubes-gui-dom0 && echo "rpm -V qubes-gui-dom0 clean before"
rm -rf $L/qubesguidaemon.stock; cp -a $D $L/qubesguidaemon.stock
trap restore EXIT
log "START mic.py patch (qubes-gui-dom0 4.3.20, file swap), qubesd restart"
install -m 0644 $L/mic.py.fixed $D/mic.py; rm -rf $D/__pycache__/mic.*
diff -u $L/qubesguidaemon.stock/mic.py $D/mic.py | sed -n 1,30p
cmp -s $L/qubesguidaemon.stock/mic.py $D/mic.py && { echo 'patch not applied, abort'; exit 1; }
sha256sum $D/mic.py
systemctl restart qubesd; sleep 6; systemctl is-active qubesd
LABEL=fixed WAIT=15 bash $L/f1-poc.sh > $L/f1-poc-fixed.log 2>&1
echo "poc exit $?"
dmsetup info -c -o name,attr | awk '$2 ~ /s/' | head
