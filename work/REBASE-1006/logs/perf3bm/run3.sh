#!/bin/bash
# REBASE-1006 run 3: the arms run 1 did not reach (regression checks, reboot path) plus run 2's unclaimed-reservation
# check, after perf3bm was recovered from run 1's stall (logs/recovery.log). Same packages and throwaway qubes as run 1.
# Before every package swap it waits until qubesd has committed the volumes of the halted test qubes: run 1 swapped
# while those commits were running, and the rpm scriptlet's qubesd restart left the vm-pool thin pool suspended.
# Run as: flock -w 900 /root/e2e/LOCK bash /root/e2e/REBASE-1006/run3.sh
set -u
D=/root/e2e/REBASE-1006; R=$D/logs3; B=$D/bin; K=$D/pkgs; mkdir -p $R
P=e2e-rebase-1006
M="$P-m1 $P-m2 $P-m3 $P-m4"
PQ="$P-p1 $P-p2 $P-p3 $P-p4"
CONF=/etc/qubes/qmemman.conf
SITE=/usr/lib/python3.13/site-packages/qubes
declare -A RPM=(
  [rbmain]=$K/core/qubes-core-dom0-4.4.1-1.rbmain.fc41.noarch.rpm
  [rbpr]=$K/core/qubes-core-dom0-4.4.1-1.rbpr.fc41.noarch.rpm
  [rbmainfix]=$K/core/qubes-core-dom0-4.4.1-1.rbmainfix.fc41.noarch.rpm
  [rbprfix]=$K/core/qubes-core-dom0-4.4.1-1.rbprfix.fc41.noarch.rpm)
STOCK_CORE=$K/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
LVPKGS="libvirt-client libvirt-daemon libvirt-daemon-common libvirt-daemon-driver-interface libvirt-daemon-driver-libxl libvirt-daemon-driver-nodedev libvirt-daemon-lock libvirt-daemon-plugin-lockd libvirt-daemon-proxy libvirt-daemon-xen libvirt-libs python3-libvirt"

log(){ echo "[$(date -u +%H:%M:%S)] $*"; }
mono(){ python3 -c 'import time; print("%.3f" % time.monotonic())'; }
dt(){ python3 -c "print('%.1f' % ($2 - $1))"; }
cnt(){ grep -c -F -- "$1" "$2"; }
wait_qubesd(){ for i in $(seq 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; log "qubesd NOT answering"; return 1; }
dmcheck(){ local s; s=$(dmsetup info -c --noheadings --separator ' ' -o name,attr | awk '$2 ~ /s/' | tr '\n' ' '); [ -n "$s" ] && log "WARNING suspended dm devices: $s"; true; }
quiet_host(){ for i in $(seq 60); do pgrep -f 'qvm-create|qvm-clone|qvm-backup-restore|qvm-template' >/dev/null || return 0; sleep 2; done; log "WARNING another lane keeps creating qubes"; }
settle(){
  local i
  for i in $(seq 120); do
    if ! pgrep -x lvm >/dev/null && ! lvs --noheadings -o lv_name qubes_dom0 2>/dev/null | grep -q -- "$P-.*-snap"; then
      sleep 3; pgrep -x lvm >/dev/null || { log "storage settled after ${i} s"; return 0; }
    fi
    sleep 1
  done
  log "WARNING storage of the halted test qubes did not settle in 120 s"
}
swaplog(){ echo "$(date -u +%FT%TZ) REBASE-1006 $*" >> /root/e2e/SWAP.log; }
hashes(){ local f; for f in qmemman/systemstate.py tools/qmemmand.py vm/qubesvm.py; do echo -n "$(basename $f)=$(sha256sum $SITE/$f | cut -c1-12) "; done; }
versions(){
  log "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run); dom0 kernel $(uname -r); xen $(xl info | awk '/xen_version/{print $3}'); $(cat /etc/qubes-release)"
  log "$(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' ')"
  log "python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: $(python3 -c 'import libvirt; print(getattr(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", "missing"))')"
}
set_loglevel(){ cp -p $D/qmemman.conf.orig $CONF; sed -i "s/^log-level = 30$/log-level = $1/" $CONF; }
restart_qmemman(){ systemctl restart qubes-qmemman; sleep 2; log "qmemman $(systemctl is-active qubes-qmemman) pid $(systemctl show -p MainPID --value qubes-qmemman), $(grep ^log-level $CONF)"; }
halt_all(){
  local v
  for v in $M $PQ $P-s1; do qvm-check -q --running $v 2>/dev/null && qvm-shutdown -q $v; done
  for v in $M $PQ $P-s1; do qvm-check -q --running $v 2>/dev/null && { qvm-shutdown -q --wait --timeout 60 $v 2>/dev/null || qvm-kill $v; }; done
  true
}
install_core(){
  halt_all; settle; quiet_host; dmcheck
  swaplog "qubes-core-dom0 -> $(basename $1)"
  rpm -Uvh --oldpackage --replacepkgs "$1" 2>&1 | tail -1
  systemctl restart qubesd; wait_qubesd || return 1; dmcheck
  log "now: $(rpm -q qubes-core-dom0); qubesd=$(systemctl is-active qubesd); $(hashes)"
}
start_churn(){ local v; for v in $P-m1 $P-m2 $P-m3; do qvm-run -q -u user $v 'nohup python3 /home/user/churn.py >/dev/null 2>&1 & true'; done
  log "churn processes: $(for v in $P-m1 $P-m2 $P-m3; do echo -n "$v=$(qvm-run -p $v 'pgrep -fc churn.py' 2>/dev/null) "; done)"; }

restore(){
  log "--- restore"
  halt_all
  local v
  for v in $M $PQ $P-s1; do qvm-prefs --default $v allowed_reboots 2>/dev/null; qvm-prefs --default $v allowed_reboots_counter 2>/dev/null; done
  log "allowed_reboots in qubes.xml: $(grep -c allowed_reboots /var/lib/qubes/qubes.xml)"
  grep -o 'property name="[a-z_]*"' /var/lib/qubes/qubes.xml | sort -u > $D/props3.after
  log "property names that the stock qubes.xml did not have: [$(comm -13 $D/props.before $D/props3.after | tr '\n' ' ')]"
  settle; quiet_host; dmcheck
  cp -p $D/qmemman.conf.orig $CONF
  rpm -Uvh --oldpackage --replacepkgs $STOCK_CORE 2>&1 | tail -1
  rpm -Uvh --oldpackage $(for p in $LVPKGS; do echo $K/stock/$p-10.5.0-3.fc41.x86_64.rpm; done) 2>&1 | tail -1
  systemctl restart virtxend; sleep 2
  systemctl restart qubesd; wait_qubesd; dmcheck
  systemctl restart qubes-qmemman
  rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV3.after 2>&1
  if diff -q $D/rpmV.before $D/rpmV3.after >/dev/null; then RV="same as before run 1's swap ($(wc -l < $D/rpmV3.after) pre-existing lines: $(tr '\n' ';' < $D/rpmV3.after))"; else RV="DIFFERS: $(diff $D/rpmV.before $D/rpmV3.after | tr '\n' ';')"; fi
  log "rpm -V after restore: $RV"
  log "restored: $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' ') qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman) virtxend=$(systemctl is-active virtxend) conf=$(cmp -s $CONF $D/qmemman.conf.orig && echo same)"
  swaplog "END restored $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' '), rpm -V $RV"
  versions
  log "RUN3-FINISHED"
}

reg_arm(){ # $1 arm: growth with surplus, starts near the memory limit, memory pressure
  install_core ${RPM[$1]} || exit 1
  set_loglevel 30; restart_qmemman
  local S v i N AV t0 t1 out rc; S=$(date +%s)
  qvm-start -q $P-m1; sleep 15
  log "[R1 $1] m1 alone allocates 3000 MiB at once: $(qvm-run -p -u user $P-m1 'python3 /home/user/hold2.py 3000 1')"
  halt_all
  for v in $PQ; do qvm-start -q $v || log "start $v FAILED"; done
  for v in $PQ; do qvm-run -q -u user $v 'nohup python3 /home/user/hold2.py 3500 900 >/tmp/hold.log 2>&1 & true'; done
  sleep 30
  log "[R2 $1] holders: $(for v in $PQ; do echo -n "$v: $(qvm-run -p -u user $v 'cat /tmp/hold.log') | "; done)"
  AV=$(( $(cat /var/run/qubes/qmemman-avail-mem) / 1048576 ))
  log "[R2 $1] qmemman-avail-mem $AV MiB; xen free $(xl info | awk '/free_memory/{print $3}') MiB"
  N=$(( AV * 85 / 100 )); qvm-prefs $P-s1 memory 400; qvm-prefs $P-s1 maxmem $N; qvm-prefs $P-s1 memory $N
  for i in 1 2 3; do
    t0=$(mono); out=$(qvm-start $P-s1 2>&1); rc=$?; t1=$(mono)
    log "[R2 $1] start s1 with memory $N MiB (85% of qmemman-avail-mem), try $i: rc=$rc after $(dt $t0 $t1) s ${out}"
    qvm-shutdown -q --wait $P-s1 2>/dev/null; sleep 8
    log "[R2 $1] after s1 shutdown: qmemman-avail-mem $(( $(cat /var/run/qubes/qmemman-avail-mem) / 1048576 )) MiB"
  done
  N=$(( AV * 130 / 100 )); qvm-prefs $P-s1 memory 400; qvm-prefs $P-s1 maxmem $N; qvm-prefs $P-s1 memory $N
  t0=$(mono); out=$(qvm-start $P-s1 2>&1); rc=$?; t1=$(mono)
  log "[R2 $1] start s1 with memory $N MiB (130% of qmemman-avail-mem): rc=$rc after $(dt $t0 $t1) s: ${out}"
  qvm-check -q --running $P-s1 2>/dev/null && qvm-kill $P-s1
  for v in $PQ; do qvm-run -q -u user $v 'pkill -f hold2.py; true'; done; sleep 8
  python3 $B/rec.py $R/rec-R3-$1.txt 1 & local REC=$!
  t0=$(mono)
  for v in $PQ; do qvm-run -q -u user $v 'nohup python3 /home/user/hold2.py 6500 60 >/tmp/hold.log 2>&1 & true'; done
  sleep 90; t1=$(mono); kill $REC
  log "[R3 $1] memory pressure (4 qubes x 6500 MiB at once): $(python3 $B/count.py $R/rec-R3-$1.txt $t0 $t1)"
  for v in $PQ; do log "[R3 $1] $v: $(qvm-run -p -u user $v 'cat /tmp/hold.log' 2>&1 | tr '\n' ' ') oom-kills=$(qvm-run -p -u root $v 'dmesg | grep -c "Killed process"' 2>/dev/null) $(qvm-run -p $v 'grep pswpout /proc/vmstat' 2>/dev/null)"; done
  log "[R3 $1] xl list MiB: $(xl list | awk 'NR>1{printf "%s=%s ", $1, $3}')"
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-R-$1.txt
  journalctl -u qubesd -o short-monotonic --no-pager --since "@$S" > $R/qubesd-R-$1.txt
  log "[R $1] qmemman journal: $(wc -l < $R/journal-R-$1.txt) lines, tracebacks $(grep -c Traceback $R/journal-R-$1.txt); qubesd tracebacks $(grep -c Traceback $R/qubesd-R-$1.txt)"
  halt_all
}

reboot_arm(){ # $1 arm: m4 reboots itself (allowed_reboots 1) while m1-m3 churn
  install_core ${RPM[$1]} || exit 1
  set_loglevel 10; restart_qmemman
  local v i x S T0 T1 OLD NEW=""
  for v in $M; do qvm-start -q $v || log "start $v FAILED"; done
  start_churn
  qvm-prefs $P-m4 allowed_reboots 1
  sleep 20
  OLD=$(qvm-prefs $P-m4 xid); S=$(date +%s)
  python3 $B/rec.py $R/rec-B-$1.txt 0.5 & local REC=$!
  sleep 2; T0=$(mono)
  log "[B $1] m4 (xid $OLD, allowed_reboots $(qvm-prefs $P-m4 allowed_reboots)) runs 'reboot now' as root"
  qvm-run -q -u root $P-m4 'reboot now'; log "[B $1] qvm-run returned $?"
  for i in $(seq 120); do
    x=$(qvm-prefs $P-m4 xid 2>/dev/null)
    if qvm-check -q --running $P-m4 2>/dev/null && [ -n "$x" ] && [ "$x" != "$OLD" ] && [ "$x" != "-1" ]; then NEW=$x; break; fi
    sleep 0.5
  done
  T1=$(mono)
  log "[B $1] after $(dt $T0 $T1) s: m4 $(qvm-ls --raw-data --fields STATE $P-m4) xid=$(qvm-prefs $P-m4 xid) ${NEW:+restarted as xid $NEW}${NEW:-not restarted}"
  log "[B $1] old domain $OLD in Xen: $(xl list $OLD 2>&1 | tail -1)"
  sleep 8; kill $REC
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-B-$1.txt
  journalctl -u qubesd -o short-monotonic --no-pager --since "@$S" > $R/qubesd-B-$1.txt
  local Q=$R/qubesd-B-$1.txt J=$R/journal-B-$1.txt
  log "[B $1] qubesd: 'Reboot requested'=$(cnt 'Reboot requested, allowed to start: True' $Q) AttributeError=$(cnt AttributeError $Q) '_check_reboot_counter'=$(cnt _check_reboot_counter $Q) 'Starting domain after domain stop'=$(cnt 'Starting domain after domain stop' $Q) 'Couldn't send'=$(cnt "Couldn't send" $Q) tracebacks=$(cnt Traceback $Q)"
  log "[B $1] qmemman: save requests=$(cnt "data=b'save" $J) claim requests=$(cnt "data=b'claim" $J) 'holds'=$(cnt "' holds " $J) 'deletion as it will reboot'=$(cnt 'deletion as it will reboot' $J) 'removed before saving memory'=$(cnt 'removed before saving memory' $J) OK responses=$(cnt "resp=b'OK" $J) FAIL responses=$(cnt "resp=b'FAIL" $J) tracebacks=$(cnt Traceback $J)"
  if xl list $OLD >/dev/null 2>&1; then log "[B $1] destroying domain $OLD left behind by the reboot handler"; xl destroy $OLD; sleep 2; fi
  qvm-prefs --default $P-m4 allowed_reboots
  halt_all
}

expiry_test(){ # $1 arm, $2 load, $3 repeat: qmemman saves m4's memory, m4 is killed and never started again
  local tag=$1-$2-$3 X S
  qvm-check -q --running $P-m4 || qvm-start -q $P-m4
  sleep 20
  X=$(qvm-prefs $P-m4 xid); S=$(date +%s)
  python3 $B/rec.py $R/rec-X-$tag.txt 1 & local REC=$!
  sleep 3
  log "[X $tag] m4 xid $X; xen free $(xl info | awk '/free_memory/{print $3}') MiB; sending 'save $X' as qubesd does on a reboot: $(python3 $B/save.py $X)"
  qvm-kill $P-m4 >/dev/null 2>&1; log "[X $tag] m4 killed (no restart, so no claim)"
  sleep 75
  kill $REC
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-X-$tag.txt
  python3 $B/expiry.py $R/journal-X-$tag.txt $R/rec-X-$tag.txt $X | sed "s/^/[X $tag] /"
  log "[X $tag] tracebacks in the qmemman journal: $(cnt Traceback $R/journal-X-$tag.txt); logging errors: $(cnt 'Logging error' $R/journal-X-$tag.txt)"
}

idle_reboot(){ # $1 arm: m4 reboots itself (allowed_reboots 1) while the other qubes are idle
  local i x OLD NEW="" S T0 T1
  qvm-check -q --running $P-m4 || qvm-start -q $P-m4
  qvm-prefs $P-m4 allowed_reboots 1; sleep 20
  OLD=$(qvm-prefs $P-m4 xid); S=$(date +%s)
  python3 $B/rec.py $R/rec-B-$1-idle.txt 0.5 & local REC=$!
  sleep 2; T0=$(mono)
  qvm-run -q -u root $P-m4 'reboot now'
  for i in $(seq 120); do
    x=$(qvm-prefs $P-m4 xid 2>/dev/null)
    if qvm-check -q --running $P-m4 2>/dev/null && [ -n "$x" ] && [ "$x" != "$OLD" ] && [ "$x" != "-1" ]; then NEW=$x; break; fi
    sleep 0.5
  done
  T1=$(mono)
  log "[B $1 idle] after $(dt $T0 $T1) s: m4 $(qvm-ls --raw-data --fields STATE $P-m4) xid=$(qvm-prefs $P-m4 xid) ${NEW:+restarted as xid $NEW}${NEW:-not restarted}; old domain $OLD in Xen: $(xl list $OLD 2>&1 | tail -1)"
  sleep 8; kill $REC
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-B-$1-idle.txt
  journalctl -u qubesd -o short-monotonic --no-pager --since "@$S" > $R/qubesd-B-$1-idle.txt
  local Q=$R/qubesd-B-$1-idle.txt J=$R/journal-B-$1-idle.txt
  log "[B $1 idle] qubesd: 'Reboot requested'=$(cnt 'Reboot requested, allowed to start: True' $Q) restarted=$(cnt 'Starting domain after domain stop' $Q) tracebacks=$(cnt Traceback $Q); qmemman: save=$(cnt "data=b'save" $J) claim=$(cnt "data=b'claim" $J) 'holds'=$(cnt "' holds " $J) OK=$(cnt "resp=b'OK" $J) FAIL=$(cnt "resp=b'FAIL" $J) tracebacks=$(cnt Traceback $J)"
  if xl list $OLD >/dev/null 2>&1; then log "[B $1 idle] destroying domain $OLD left behind"; xl destroy $OLD; sleep 2; fi
  qvm-prefs --default $P-m4 allowed_reboots
}

x_arm(){ # $1 arm
  install_core ${RPM[$1]} || exit 1
  set_loglevel 10; restart_qmemman
  local v; for v in $M; do qvm-start -q $v || log "start $v FAILED"; done
  log "[$1] all four test qubes running and idle; settling 60 s"; sleep 60
  expiry_test $1 idle 1
  expiry_test $1 idle 2
  idle_reboot $1
  start_churn; sleep 10
  expiry_test $1 churn 1
  halt_all
}

log "=== REBASE-1006 run 3; lock held by pid $$"
versions
log "left installed by run 1: $(rpm -q qubes-core-dom0 python3-libvirt | tr '\n' ' ')"
dmcheck
swaplog "CONTINUE run 3: run 1 stalled at 06:52 (vm-pool thin pool left suspended after the rpm scriptlet restarted qubesd during volume commits; resumed 09:59, logs/recovery.log); now regression checks, reboot path, unclaimed reservation with the same packages; boot_id $(cat /proc/sys/kernel/random/boot_id)"
trap restore EXIT
trap 'exit 1' INT TERM HUP
for a in rbmain rbpr; do log "##### regression checks: $a"; reg_arm $a; done
for a in rbmain rbpr rbmainfix rbprfix; do log "##### reboot path: $a"; reboot_arm $a; done
for a in rbmainfix rbprfix; do log "##### unclaimed reservation and idle reboot: $a"; x_arm $a; done
