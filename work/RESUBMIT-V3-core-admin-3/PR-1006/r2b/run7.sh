#!/bin/bash
# RESUBMIT-V3-core-admin-3: QubesOS/qubes-core-admin#1006 rewrite (branch r1006v5, tree c53cff10478168e675457a65edd6973b2a0c1967) against main fb2b66d8 and the stock package
# on a KSM-free bare-metal Qubes OS 4.3.2 host. Functions from REBASE-1006 run 4. Run as: flock -w 3600 /root/e2e/LOCK bash run7.sh
set -u
D=/root/e2e/RV3CA3-1006; R=$D/logs7; B=$D/bin; K=$D/pkgs; mkdir -p $R
P=e2e-rv3ca3-1006
M="$P-m1 $P-m2 $P-m3 $P-m4"
PQ="$P-p1 $P-p2 $P-p3 $P-p4"
CONF=/etc/qubes/qmemman.conf
SITE=/usr/lib/python3.13/site-packages/qubes
declare -A RPM=(
  [stock]=$K/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
  [main]=$K/core/qubes-core-dom0-4.4.1-1.rv4main.fc41.noarch.rpm
  [pr]=$K/core/qubes-core-dom0-4.4.1-1.rv7pr.fc41.noarch.rpm)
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
swaplog(){ echo "$(date -u +%FT%TZ) RESUBMIT-V3-core-admin-3 $*" >> /root/e2e/SWAP.log; }
hashes(){ local f; for f in qmemman/systemstate.py qmemman/algo.py tools/qmemmand.py; do echo -n "$(basename $f)=$(sha256sum $SITE/$f | cut -c1-12) "; done; }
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
  settle; quiet_host; dmcheck
  cp -p $D/qmemman.conf.orig $CONF
  rpm -Uvh --oldpackage --replacepkgs $STOCK_CORE 2>&1 | tail -1
  systemctl restart qubesd; wait_qubesd; dmcheck
  systemctl restart qubes-qmemman
  rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV7.after 2>&1
  if diff -q $D/rpmV.before $D/rpmV7.after >/dev/null; then RV="same as before the swaps ($(wc -l < $D/rpmV7.after) pre-existing lines: $(tr '\n' ';' < $D/rpmV7.after))"; else RV="DIFFERS: $(diff $D/rpmV.before $D/rpmV7.after | tr '\n' ';')"; fi
  log "rpm -V after restore: $RV"
  log "restored: $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl | tr '\n' ' ') qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman) conf=$(cmp -s $CONF $D/qmemman.conf.orig && echo same)"
  swaplog "END run 7: restored $(rpm -q qubes-core-dom0 | tr '\n' ' '), rpm -V $RV; throwaway qubes $P-* stay until cleanup.sh"
  versions
  log "RUN7-FINISHED"
}

reg_arm(){ # $1 arm: growth with surplus, starts near the memory limit, memory pressure
  install_core ${RPM[$1]} || exit 1
  set_loglevel 30; restart_qmemman
  local S v i N AV t0 t1 out rc; S=$(date +%s)
  qvm-start -q $P-m1; sleep 15
  log "[R1 $1] m1 alone allocates 3000 MiB at once: $(qvm-run -p -u user $P-m1 'python3 /home/user/hold2.py 3000 1')"
  halt_all
  for v in $PQ; do qvm-start -q $v || log "start $v FAILED"; done
  AV0=$(( $(cat /var/run/qubes/qmemman-avail-mem) / 1048576 )); H=$(( AV0 / 8 > 3500 ? 3500 : AV0 / 8 / 64 * 64 )); log "[R2 $1] qmemman-avail-mem before holders $AV0 MiB; each holder takes $H MiB"
  for v in $PQ; do qvm-run -q -u user $v "nohup python3 /home/user/hold2.py $H 900 >/tmp/hold.log 2>&1 & true"; done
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
  AV0=$(( $(cat /var/run/qubes/qmemman-avail-mem) / 1048576 )); H=$(( AV0 * 13 / 40 / 64 * 64 )); log "[R3 $1] qmemman-avail-mem $AV0 MiB; 4 holders take $H MiB each (130% in all)"
  t0=$(mono)
  for v in $PQ; do qvm-run -q -u user $v "nohup python3 /home/user/hold2.py $H 60 >/tmp/hold.log 2>&1 & true"; done
  sleep 90; t1=$(mono); kill $REC
  log "[R3 $1] memory pressure (4 qubes x $H MiB at once): $(python3 $B/count.py $R/rec-R3-$1.txt $t0 $t1)"
  for v in $PQ; do log "[R3 $1] $v: $(qvm-run -p -u user $v 'cat /tmp/hold.log' 2>&1 | tr '\n' ' ') oom-kills=$(qvm-run -p -u root $v 'dmesg | grep -c "Killed process"' 2>/dev/null) $(qvm-run -p $v 'grep pswpout /proc/vmstat' 2>/dev/null)"; done
  log "[R3 $1] xl list MiB: $(xl list | awk 'NR>1{printf "%s=%s ", $1, $3}')"
  journalctl -u qubes-qmemman -o short-monotonic --no-pager --since "@$S" > $R/journal-R-$1.txt
  journalctl -u qubesd -o short-monotonic --no-pager --since "@$S" > $R/qubesd-R-$1.txt
  log "[R $1] qmemman journal: $(wc -l < $R/journal-R-$1.txt) lines, tracebacks $(grep -c Traceback $R/journal-R-$1.txt); qubesd tracebacks $(grep -c Traceback $R/qubesd-R-$1.txt)"
  halt_all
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


growth_arm(){ # $1 arm: m1-m3 churn; m4 holds 1900 of maxmem 2000 MiB, dom0 raises maxmem to 4000 and m4 at once allocates 1500 MiB more; swap reset before each trial
  install_core ${RPM[$1]} || exit 1
  set_loglevel 30; restart_qmemman
  local v i out
  for v in $P-m1 $P-m2 $P-m3; do qvm-start -q $v || log "start $v FAILED"; done
  start_churn; sleep 20
  for i in 1 2 3 4; do
    qvm-prefs $P-m4 maxmem 2000
    qvm-start -q $P-m4; sleep 15
    qvm-run -q -u root $P-m4 'swapoff -a && swapon -a'
    qvm-run -q -u user $P-m4 'nohup python3 /home/user/hold.py 1900 60 >/tmp/hold.log 2>&1 & true'; sleep 12
    python3 $B/raise.py $P-m4 4000 > $R/raise-G-$1-$i.txt 2>&1 & local RP=$!
    out=$(qvm-run -p -u user $P-m4 'python3 /home/user/hold2.py 1536 1' 2>&1)
    wait $RP
    log "[G $1 $i] $(tail -1 $R/raise-G-$1-$i.txt); grow: $out; $(qvm-run -p $P-m4 'grep -E "^(SwapTotal|SwapFree)" /proc/meminfo' | tr -s ' \n' ' '); oom-kills=$(qvm-run -p -u root $P-m4 'dmesg | grep -c "Killed process"' 2>/dev/null)"
    qvm-shutdown -q --wait --timeout 60 $P-m4 2>/dev/null || qvm-kill $P-m4
  done
  qvm-prefs $P-m4 maxmem 2000
  halt_all
}


log "=== RESUBMIT-V3-core-admin-3 run 7; lock held by pid $$"
versions
dmcheck
rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV7.before 2>&1
diff -q $D/rpmV.before $D/rpmV7.before >/dev/null && log "rpm -V before the swaps: same as before run 5 ($(wc -l < $D/rpmV7.before) lines)" || { log "rpm -V before the swaps differs from run 5's record: $(cat $D/rpmV7.before | tr '\n' ';')"; cp $D/rpmV7.before $D/rpmV.before; }
swaplog "START run 7: qubes-core-dom0 4.3.53 -> stock/rv4main/rv7pr (#1006 rewrite, tree c53cff10), libvirt unchanged; boot_id $(cat /proc/sys/kernel/random/boot_id); KSM run=$(cat /sys/kernel/mm/ksm/run)"
trap restore EXIT
trap 'exit 1' INT TERM HUP
halt_all; settle; quiet_host
log "##### count round C0: stock"; count_round stock C0
log "##### count round C1: main"; count_round main C1
log "##### count round C2: pr"; count_round pr C2
log "##### count round C3: main"; count_round main C3
log "##### count round C4: pr"; count_round pr C4
log "##### raise then grow: pr"; growth_arm pr
log "##### raise then grow: main"; growth_arm main
log "##### regression checks: pr"; reg_arm pr
log "##### regression checks: main"; reg_arm main
