#!/bin/bash
# L1-1006: trace why a raised maxmem reaches memory/target later with core-admin#1006.
# Run inside: flock /root/e2e/LOCK bash run.sh
set -u
D=/root/e2e/L1-1006; R=$D/${LOGS:-logs}; mkdir -p $R
P=$D/pkgs
declare -A RPM=([base]=$P/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm [new]=$P/qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm [fix]=$P/qubes-core-dom0-4.4.1-1.l1fix1006.fc41.noarch.rpm)
STOCK=$P/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
CONF=/etc/qubes/qmemman.conf
log(){ echo "[$(date -u +%H:%M:%S)] $*"; }
mono(){ python3 -c 'import time; print("%.3f" % time.monotonic())'; }
wait_qubesd(){ for i in $(seq 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; log "qubesd NOT answering"; return 1; }
dmcheck(){ local s; s=$(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/'); [ -n "$s" ] && log "WARNING suspended dm devices: $s"; true; }
install_core(){
  dmcheck
  cp -p $D/qmemman.conf.orig $CONF
  echo "$(date -u +%FT%TZ) L1-1006 swap qubes-core-dom0 -> $(basename $1) (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
  rpm -Uvh --oldpackage --replacepkgs "$1" 2>&1 | grep -v "^\s*$" | tail -1
  systemctl restart qubesd; wait_qubesd; dmcheck
  log "now: $(rpm -q qubes-core-dom0); qubesd=$(systemctl is-active qubesd)"
}
versions(){
  log "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); KSM in dom0: run=$(cat /sys/kernel/mm/ksm/run); uname -r: $(uname -r); xen: $(xl info | awk '/xen_version/{print $3}'); $(cat /etc/qubes-release)"
  rpm -q qubes-core-dom0 xen | tr '\n' ' '; echo
}
VMS="e2e-l11006-m1 e2e-l11006-m2 e2e-l11006-m3 e2e-l11006-m4"
cp -p $CONF $D/qmemman.conf.orig
log "=== L1-1006 run; lock held by pid $$"; versions
restore(){
  log "--- restore"
  for v in $VMS; do qvm-kill $v >/dev/null 2>&1; done
  qvm-prefs e2e-l11006-m4 maxmem 2000
  cp -p $D/qmemman.conf.orig $CONF
  install_core $STOCK
  systemctl restart qubes-qmemman
  if rpm -V qubes-core-dom0 | grep -v " /var/run/qubes$"; then log "rpm -V qubes-core-dom0: DIFFERENCES above"; else log "rpm -V qubes-core-dom0: clean (only the pre-existing /var/run/qubes mode note)"; fi
  echo "$(date -u +%FT%TZ) L1-1006 restored stock $(rpm -q qubes-core-dom0), rpm -V clean, qmemman.conf restored" >> /root/e2e/SWAP.log
  log "restored: $(rpm -q qubes-core-dom0) qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman) conf=$(cmp -s $CONF $D/qmemman.conf.orig && echo same)"
  versions
}
trap restore EXIT
raise_once(){ # $1 tag
  qvm-run -q -u user e2e-l11006-m4 'nohup python3 /home/user/hold.py 1900 120 >/tmp/hold.log 2>&1 & true'
  sleep 12
  python3 $D/rec.py $R/rec-$1.txt 0 & REC=$!
  sleep 1
  local S; S=$(date +%s)
  log "[$1] raise at mono $(mono)"
  python3 $D/raise.py e2e-l11006-m4 4000 2>&1 | sed 's/^/      /'
  sleep 5; kill $REC
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$((S-3))" > $R/journal-$1.txt
  log "[$1] journal lines: $(wc -l < $R/journal-$1.txt); tracebacks: $(grep -c Traceback $R/journal-$1.txt)"
}
N=0
for arm in ${ARMS:-base new base new}; do
  N=$((N+1))
  log "##### ARM $arm: ${RPM[$arm]}"
  install_core ${RPM[$arm]}
  cp -p $D/qmemman.conf.orig $CONF; sed -i 's/^log-level = 30$/log-level = 10/' $CONF
  systemctl restart qubes-qmemman; sleep 2
  log "qmemman: $(systemctl is-active qubes-qmemman); log-level $(grep ^log-level $CONF); systemstate.py $(sha256sum /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py | cut -c1-16)"
  for v in $VMS; do qvm-start -q $v; done
  log "running qubes: $(qvm-ls --running --raw-list | wc -l); xen free $(xl info | awk '/free_memory/{print $3}') MiB"
  if [ -z "${NOCHURN:-}" ]; then for v in e2e-l11006-m1 e2e-l11006-m2 e2e-l11006-m3; do qvm-run -q -u user $v 'nohup python3 /home/user/churn.py >/dev/null 2>&1 & true'; done; else log "no churn: m1-m3 idle"; fi
  sleep 30
  raise_once $arm$N-a
  qvm-shutdown -q --wait e2e-l11006-m4; qvm-prefs e2e-l11006-m4 maxmem 2000; qvm-start -q e2e-l11006-m4; sleep 15
  raise_once $arm$N-b
  for v in $VMS; do qvm-shutdown -q $v; done; for v in $VMS; do qvm-shutdown -q --wait $v 2>/dev/null; done
  qvm-prefs e2e-l11006-m4 maxmem 2000
  log "##### ARM $arm done"
done
