#!/bin/bash
# REBASE-1006: core-admin#1006 rebased on main e4f81ba1, end-to-end rerun on a bare-metal Qubes OS 4.3.2 dom0.
# Run as: flock -w 600 /root/e2e/LOCK bash /root/e2e/REBASE-1006/run.sh
# main's qubesd needs VIR_DOMAIN_EVENT_STOPPED_REBOOT, so R4.3's libvirt 10.5.0-3 is swapped for the same
# package plus qubes-core-libvirt patch 0020 for the whole run; the EXIT trap restores the stock packages.
set -u
D=/root/e2e/REBASE-1006; R=$D/logs; B=$D/bin; K=$D/pkgs; mkdir -p $R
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
wait_qubesd(){ for i in $(seq 90); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; log "qubesd NOT answering"; return 1; }
dmcheck(){ local s; s=$(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/'); [ -n "$s" ] && log "WARNING suspended dm devices: $s"; true; }
quiet_host(){ for i in $(seq 60); do pgrep -f 'qvm-create|qvm-clone|qvm-backup-restore|qvm-template' >/dev/null || return 0; sleep 2; done; log "WARNING another lane keeps creating qubes"; }
swaplog(){ echo "$(date -u +%FT%TZ) REBASE-1006 $*" >> /root/e2e/SWAP.log; }
hashes(){ local f; for f in qmemman/systemstate.py tools/qmemmand.py vm/qubesvm.py; do echo -n "$(basename $f)=$(sha256sum $SITE/$f | cut -c1-12) "; done; }
versions(){
  log "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run); dom0 kernel $(uname -r); xen $(xl info | awk '/xen_version/{print $3}'); $(cat /etc/qubes-release)"
  log "$(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' ')"
  log "python3-libvirt VIR_DOMAIN_EVENT_STOPPED_REBOOT: $(python3 -c 'import libvirt; print(getattr(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", "missing"))')"
}
set_loglevel(){ cp -p $D/qmemman.conf.orig $CONF; sed -i "s/^log-level = 30$/log-level = $1/" $CONF; }
restart_qmemman(){ systemctl restart qubes-qmemman; sleep 2; log "qmemman $(systemctl is-active qubes-qmemman) pid $(systemctl show -p MainPID --value qubes-qmemman), $(grep ^log-level $CONF)"; }
install_core(){
  quiet_host; dmcheck
  swaplog "qubes-core-dom0 -> $(basename $1)"
  rpm -Uvh --oldpackage --replacepkgs "$1" 2>&1 | tail -1
  systemctl restart qubesd; wait_qubesd || return 1; dmcheck
  log "now: $(rpm -q qubes-core-dom0); qubesd=$(systemctl is-active qubesd); $(hashes)"
}
halt_all(){
  local v
  for v in $M $PQ $P-s1; do qvm-check -q --running $v 2>/dev/null && qvm-shutdown -q $v; done
  for v in $M $PQ $P-s1; do qvm-check -q --running $v 2>/dev/null && { qvm-shutdown -q --wait --timeout 60 $v 2>/dev/null || qvm-kill $v; }; done
  true
}
start_churn(){ local v; for v in $P-m1 $P-m2 $P-m3; do qvm-run -q -u user $v 'nohup python3 /home/user/churn.py >/dev/null 2>&1 & true'; done
  log "churn processes: $(for v in $P-m1 $P-m2 $P-m3; do echo -n "$v=$(qvm-run -p $v 'pgrep -fc churn.py' 2>/dev/null) "; done)"; }

restore(){
  log "--- restore"
  halt_all
  local v
  for v in $M $PQ $P-s1; do qvm-prefs --default $v allowed_reboots 2>/dev/null; qvm-prefs --default $v allowed_reboots_counter 2>/dev/null; done
  log "allowed_reboots in qubes.xml: $(grep -c allowed_reboots /var/lib/qubes/qubes.xml)"
  grep -o 'property name="[a-z_]*"' /var/lib/qubes/qubes.xml | sort -u > $D/props.after
  log "property names that the stock qubes.xml did not have: [$(comm -13 $D/props.before $D/props.after | tr '\n' ' ')]"
  quiet_host; dmcheck
  cp -p $D/qmemman.conf.orig $CONF
  rpm -Uvh --oldpackage --replacepkgs $STOCK_CORE 2>&1 | tail -1
  rpm -Uvh --oldpackage $(for p in $LVPKGS; do echo $K/stock/$p-10.5.0-3.fc41.x86_64.rpm; done) 2>&1 | tail -1
  systemctl restart virtxend; sleep 2
  systemctl restart qubesd; wait_qubesd; dmcheck
  systemctl restart qubes-qmemman
  rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV.after 2>&1
  if diff -q $D/rpmV.before $D/rpmV.after >/dev/null; then RV="same as before the swap ($(wc -l < $D/rpmV.after) pre-existing lines: $(tr '\n' ';' < $D/rpmV.after))"; else RV="DIFFERS: $(diff $D/rpmV.before $D/rpmV.after | tr '\n' ';')"; fi
  log "rpm -V after restore: $RV"
  log "restored: $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' ') qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman) virtxend=$(systemctl is-active virtxend) conf=$(cmp -s $CONF $D/qmemman.conf.orig && echo same)"
  swaplog "END restored $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' '), rpm -V $RV"
  versions
  log "RUN-FINISHED"
}

count_round(){ # $1 arm, $2 tag: 240 s of churn, count memory/target writes; one maxmem raise
  install_core ${RPM[$1]} || exit 1
  set_loglevel 30; restart_qmemman
  local v; for v in $M; do qvm-start -q $v || log "start $v FAILED"; done
  log "running qubes: $(qvm-ls --running --raw-list | wc -l); xen free $(xl info | awk '/free_memory/{print $3}') MiB"
  start_churn; log "warm-up 30 s"; sleep 30
  python3 $B/rec.py $R/rec-C-$2.txt 1 & local REC=$!
  local S T0 T1; S=$(date +%s); T0=$(mono); sleep 240; T1=$(mono); kill $REC
  log "[$2 $1] core window: $(python3 $B/count.py $R/rec-C-$2.txt $T0 $T1)"
  log "[$2 $1] meminfo updates in window: $(awk -v a=$T0 -v b=$T1 '$1=="E" && $2>=a && $2<=b && $3 ~ /memory\/meminfo$/' $R/rec-C-$2.txt | wc -l)"
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-C-$2.txt
  log "[$2 $1] qmemman journal lines: $(wc -l < $R/journal-C-$2.txt); tracebacks: $(grep -c Traceback $R/journal-C-$2.txt); 'too small': $(grep -c 'too small' $R/journal-C-$2.txt)"
  log "[$2 $1] raised maximum: m4 (maxmem 2000) holds 1900 MiB, then dom0 raises maxmem to 4000 while the churn runs"
  qvm-run -q -u user $P-m4 'nohup python3 /home/user/hold.py 1900 120 >/tmp/hold.log 2>&1 & true'
  sleep 12
  python3 $B/raise.py $P-m4 4000 2>&1 | sed 's/^/      /'
  halt_all; qvm-prefs $P-m4 maxmem 2000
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
  local v i x st S T0 T1 OLD NEW=""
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
  log "[B $1] qubesd: $(grep -E -o "Reboot requested, allowed to start: [A-Za-z]*|AttributeError: .*|Starting domain after domain stop|Couldn't send [a-z_]* qmemman request" $R/qubesd-B-$1.txt | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
  log "[B $1] qmemman: $(grep -E -o "data=b'(save|claim)[^']*'|resp=b'[A-Z]*\\\\n'|save_mem\(domid='[0-9]+'\)|claim_mem\(old_domid='[0-9]+', mem_size=[0-9,]+\)|domain '[0-9]+' holds [0-9,]+|skipping domain '[0-9]+' deletion as it will reboot|domain was removed before saving memory|Traceback" $R/journal-B-$1.txt | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
  if xl list $OLD >/dev/null 2>&1; then log "[B $1] destroying domain $OLD left behind by the reboot handler"; xl destroy $OLD; sleep 2; fi
  qvm-prefs --default $P-m4 allowed_reboots
  halt_all
}

log "=== REBASE-1006 run; lock held by pid $$"
versions
fuser /root/e2e/LOCK.display >/dev/null 2>&1 && log "note: LOCK.display is held by another lane (no screen use here)"
cp -p $CONF $D/qmemman.conf.orig
grep -o 'property name="[a-z_]*"' /var/lib/qubes/qubes.xml | sort -u > $D/props.before
cp -p /var/lib/qubes/qubes.xml $D/qubes.xml.before
rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV.before 2>&1
log "rpm -V before the swap: $(wc -l < $D/rpmV.before) lines: $(tr '\n' ';' < $D/rpmV.before)"
swaplog "START libvirt 10.5.0-3 -> 10.5.0-3.rb1006 (+qubes-core-libvirt patch 0020) and qubes-core-dom0 4.3.53 -> 4.4.1 builds rbmain/rbpr/rbmainfix/rbprfix; boot_id $(cat /proc/sys/kernel/random/boot_id)"
trap restore EXIT
trap 'exit 1' INT TERM HUP
halt_all
quiet_host; dmcheck
rpm -Uvh $(for p in $LVPKGS; do echo $K/libvirt-rb/$p-10.5.0-3.rb1006.fc41.x86_64.rpm; done) 2>&1 | tail -1
systemctl restart virtxend; sleep 2
log "virtxend $(systemctl is-active virtxend)"
versions
for a in "rbmain C1" "rbpr C2" "rbmain C3" "rbpr C4"; do set -- $a; log "##### count round $2: $1"; count_round $1 $2; done
for a in rbmain rbpr; do log "##### regression checks: $a"; reg_arm $a; done
for a in rbmain rbpr rbmainfix rbprfix; do log "##### reboot path: $a"; reboot_arm $a; done
