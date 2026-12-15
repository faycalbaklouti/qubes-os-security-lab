#!/bin/bash
# REBASE-1006 run 2: memory saved for a rebooting qube that never claims it (released after 15 s on main), and a reboot
# with idle qubes. Arms: main e4f81ba1 and the rebased PR 2b7c0adc, both with the same test-only fix that lets main's
# reboot path reach qmemman. Run as: flock -w 3600 /root/e2e/LOCK bash /root/e2e/REBASE-1006/run2.sh
set -u
D=/root/e2e/REBASE-1006; R=$D/logs2; B=$D/bin; K=$D/pkgs; mkdir -p $R
P=e2e-rebase-1006
M="$P-m1 $P-m2 $P-m3 $P-m4"
CONF=/etc/qubes/qmemman.conf
SITE=/usr/lib/python3.13/site-packages/qubes
declare -A RPM=(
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
  for v in $M; do qvm-check -q --running $v 2>/dev/null && qvm-shutdown -q $v; done
  for v in $M; do qvm-check -q --running $v 2>/dev/null && { qvm-shutdown -q --wait --timeout 60 $v 2>/dev/null || qvm-kill $v; }; done
  true
}
start_churn(){ local v; for v in $P-m1 $P-m2 $P-m3; do qvm-run -q -u user $v 'nohup python3 /home/user/churn.py >/dev/null 2>&1 & true'; done
  log "churn processes: $(for v in $P-m1 $P-m2 $P-m3; do echo -n "$v=$(qvm-run -p $v 'pgrep -fc churn.py' 2>/dev/null) "; done)"; }

restore(){
  log "--- restore"
  halt_all
  qvm-prefs --default $P-m4 allowed_reboots 2>/dev/null; qvm-prefs --default $P-m4 allowed_reboots_counter 2>/dev/null
  log "allowed_reboots in qubes.xml: $(grep -c allowed_reboots /var/lib/qubes/qubes.xml)"
  grep -o 'property name="[a-z_]*"' /var/lib/qubes/qubes.xml | sort -u > $D/props2.after
  log "property names that the stock qubes.xml did not have: [$(comm -13 $D/props.before $D/props2.after | tr '\n' ' ')]"
  quiet_host; dmcheck
  cp -p $D/qmemman.conf.orig $CONF
  rpm -Uvh --oldpackage --replacepkgs $STOCK_CORE 2>&1 | tail -1
  rpm -Uvh --oldpackage $(for p in $LVPKGS; do echo $K/stock/$p-10.5.0-3.fc41.x86_64.rpm; done) 2>&1 | tail -1
  systemctl restart virtxend; sleep 2
  systemctl restart qubesd; wait_qubesd; dmcheck
  systemctl restart qubes-qmemman
  rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV2.after 2>&1
  if diff -q $D/rpmV2.before $D/rpmV2.after >/dev/null; then RV="same as before the swap ($(wc -l < $D/rpmV2.after) pre-existing lines: $(tr '\n' ';' < $D/rpmV2.after))"; else RV="DIFFERS: $(diff $D/rpmV2.before $D/rpmV2.after | tr '\n' ';')"; fi
  log "rpm -V after restore: $RV"
  log "restored: $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' ') qubesd=$(systemctl is-active qubesd) qmemman=$(systemctl is-active qubes-qmemman) virtxend=$(systemctl is-active virtxend) conf=$(cmp -s $CONF $D/qmemman.conf.orig && echo same)"
  swaplog "END run 2 restored $(rpm -q qubes-core-dom0 libvirt-daemon-driver-libxl python3-libvirt | tr '\n' ' '), rpm -V $RV"
  versions
  log "RUN2-FINISHED"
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
  log "[X $tag] tracebacks in the qmemman journal: $(grep -c Traceback $R/journal-X-$tag.txt) (main logs 'releasing reserved domain %d' with a str domid, which prints a logging error)"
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
  log "[B $1 idle] qubesd: $(grep -E -o "Reboot requested, allowed to start: [A-Za-z]*|AttributeError: .*|Couldn't send [a-z_]* qmemman request" $R/qubesd-B-$1-idle.txt | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
  log "[B $1 idle] qmemman: $(grep -E -o "data=b'(save|claim)[^']*'|resp=b'[A-Z]*\\\\n'|domain '[0-9]+' holds [0-9,]+|skipping domain '[0-9]+' deletion as it will reboot|domain was removed before saving memory|Traceback" $R/journal-B-$1-idle.txt | sort | uniq -c | tr -s ' ' | tr '\n' ';')"
  if xl list $OLD >/dev/null 2>&1; then log "[B $1 idle] destroying domain $OLD left behind"; xl destroy $OLD; sleep 2; fi
  qvm-prefs --default $P-m4 allowed_reboots
}

arm(){ # $1 arm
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

log "=== REBASE-1006 run 2; lock held by pid $$"
versions
fuser /root/e2e/LOCK.display >/dev/null 2>&1 && log "note: LOCK.display is held by another lane (no screen use here)"
cmp -s $CONF $D/qmemman.conf.orig && log "qmemman.conf matches the copy saved before run 1" || { log "qmemman.conf differs from the saved copy; stopping"; exit 1; }
rpm -V qubes-core-dom0 $LVPKGS > $D/rpmV2.before 2>&1
log "rpm -V before the swap: $(wc -l < $D/rpmV2.before) lines: $(tr '\n' ';' < $D/rpmV2.before)"
swaplog "START run 2: libvirt 10.5.0-3 -> 10.5.0-3.rb1006 and qubes-core-dom0 4.3.53 -> 4.4.1 rbmainfix/rbprfix (unclaimed reboot reservation, idle reboot); boot_id $(cat /proc/sys/kernel/random/boot_id)"
trap restore EXIT
trap 'exit 1' INT TERM HUP
halt_all
quiet_host; dmcheck
rpm -Uvh $(for p in $LVPKGS; do echo $K/libvirt-rb/$p-10.5.0-3.rb1006.fc41.x86_64.rpm; done) 2>&1 | tail -1
systemctl restart virtxend; sleep 2
log "virtxend $(systemctl is-active virtxend)"
versions
for a in rbmainfix rbprfix; do log "##### unclaimed reservation and idle reboot: $a"; arm $a; done
