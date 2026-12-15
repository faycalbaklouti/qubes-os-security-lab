#!/bin/bash
# core-admin#1006 qmemman: arms base (main e27c86b6), new (PR head 8b194aea), old (first PR head 221dc04, raised-max case only)
set -u
cd /root/e2e/L1; source ./lib.sh; Q=/root/e2e/L1/qm; R=/root/e2e/L1/logs/1006; mkdir -p $R
P=pkgs/rpms
declare -A RPM=([base]=$P/l1e27c86b6/qubes-core-dom0-4.4.1-1.l1e27c86b6.fc41.noarch.rpm [old]=$P/l1old1006/qubes-core-dom0-4.4.1-1.l1old1006.fc41.noarch.rpm [new]=$P/l1pr1006/qubes-core-dom0-4.4.1-1.l1pr1006.fc41.noarch.rpm)
mono(){ python3 -c 'import time; print("%.3f" % time.monotonic())'; }
VMS="e2e-l1-m1 e2e-l1-m2 e2e-l1-m3 e2e-l1-m4"
log "=== core-admin#1006 run; lock held by pid $$"; versions
trap 'log "--- restore (trap)"; for v in $VMS; do qvm-kill $v >/dev/null 2>&1; done; qvm-prefs e2e-l1-m4 maxmem 2000; restore_core; systemctl restart qubes-qmemman; log "qmemman restarted: $(systemctl is-active qubes-qmemman), systemstate.py $(sha256sum /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py | cut -c1-16)"; versions' EXIT
N=0
for arm in ${ARMS:-base new base new old}; do
  N=$((N+1)); TAG=$arm$N
  log "##### ARM $arm: ${RPM[$arm]}"
  install_core ${RPM[$arm]}; systemctl restart qubes-qmemman; sleep 2
  log "qmemman: $(systemctl is-active qubes-qmemman) pid $(systemctl show -p MainPID --value qubes-qmemman); systemstate.py $(sha256sum /usr/lib/python3.13/site-packages/qubes/qmemman/systemstate.py | cut -c1-16) qmemmand.py $(sha256sum /usr/lib/python3.13/site-packages/qubes/tools/qmemmand.py | cut -c1-16)"
  for v in $VMS; do qvm-start $v; done
  log "running qubes: $(qvm-ls --running --raw-list | wc -l); xen free $(xl info | awk '/free_memory/{print $3}') MiB"
  for v in e2e-l1-m1 e2e-l1-m2 e2e-l1-m3; do qvm-run -q -u user $v 'nohup python3 /home/user/churn.py >/dev/null 2>&1 & true'; done
  log "churn processes: $(for v in e2e-l1-m1 e2e-l1-m2 e2e-l1-m3; do echo -n "$v=$(qvm-run -p $v 'pgrep -fc churn.py' 2>/dev/null) "; done)"
  log "churn running in m1-m3 (+-85 MiB each second); warm-up 30 s"
  sleep 30
  if [ $arm != old ]; then
    python3 $Q/rec.py $R/rec-$TAG.txt 1 & REC=$!
    S=$(date +%s); T0=$(mono); sleep 240; T1=$(mono); kill $REC
    log "[$arm] core window: $(python3 $Q/count.py $R/rec-$TAG.txt $T0 $T1)"
    journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-$TAG.txt
    log "[$arm] qmemman journal lines in window: $(wc -l < $R/journal-$TAG.txt); tracebacks: $(grep -c Traceback $R/journal-$TAG.txt); 'too small' errors: $(grep -c 'too small' $R/journal-$TAG.txt)"
  fi
  log "[$arm] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while churn runs"
  qvm-run -q -u user e2e-l1-m4 'nohup python3 /home/user/hold.py 1900 120 >/tmp/hold.log 2>&1 & true'
  sleep 12
  python3 $Q/raise.py e2e-l1-m4 4000 2>&1 | sed 's/^/      /'
  sleep 5
  log "[$arm] m4 after raise: $(qvm-run -p e2e-l1-m4 'cat /tmp/hold.log; free -m | awk "/Mem/{print \"MemTotal \"\$2\" MiB\"}"; grep pswpout /proc/vmstat' | tr '\n' ' ')"
  for v in $VMS; do qvm-shutdown $v; done; for v in $VMS; do qvm-shutdown --wait $v 2>/dev/null; done
  qvm-prefs e2e-l1-m4 maxmem 2000
  log "##### ARM $arm done"
done
