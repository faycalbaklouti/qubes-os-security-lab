#!/bin/bash
# F1v for QubesOS/qubes-core-admin#1042 in dom0, under /root/e2e/LOCK: a default_netvm change while
# libvirt raises an error for one qube. qubes-core-dom0 4.3.53 doesn't cache the running state, so a
# libvirt outage fails every package in qubesd's own pre-set check (run.sh, F1). Here the qube that
# has the first client's manually set address loses its libvirt domain behind qubesd's back
# (virsh undefine, then destroy): 4.3.53 still reports it Halted, but is_running() raises
# libvirtError for it, while libvirt answers for every other qube. Packages: stock 4.3.53-1, the
# previous revision (.setb), this revision (NEW-NAME), then stock again.
set -u
. /root/e2e/RESUBMIT-V3-core-admin-3/r1044d/lib.sh
exec > >(tee -a $R/logs/run-f1v.log) 2>&1

PINNED=
restore() {
  echo "[restore] $(ts)"
  local q
  systemctl restart qubesd; waitqubesd
  if [ "$(rpm -q qubes-core-dom0)" != qubes-core-dom0-4.3.53-1.fc41.noarch ]; then swap_core $STOCK; fi
  qubes-prefs | grep -q -E '^default_netvm +D ' || qubes-prefs -D default_netvm
  for q in $C1 $C2 $S $A $B; do
    qvm-check -q $q 2>/dev/null || continue
    qvm-check -q --running $q 2>/dev/null && qvm-kill $q 2>/dev/null
  done
  sleep 3
  for q in $C1 $C2 $S $A $B; do
    qvm-check -q $q 2>/dev/null || continue
    qvm-remove -f $q >/dev/null 2>&1 || echo "  WARN: qvm-remove $q failed"
  done
  for q in $PINNED; do
    qvm-prefs -D $q netvm
    echo "  $q netvm back to the default: [$(qvm-prefs $q | awk '$1=="netvm"{print $2, $3}')]"
  done
  echo "[restore] $(ts) $(rpm -q qubes-core-dom0); $(default_state); test qubes left: $(qvm-ls --raw-list | grep -c "^$P-")"
}

exec 9>/root/e2e/LOCK
echo "waiting for a quiet host and a free LOCK $(ts)"
got=
for i in $(seq 1 240); do
  if ! busy >/dev/null && flock -n 9; then
    busy && flock -u 9 || { got=1; break; }
  fi
  [ $((i % 10)) = 1 ] && { busy || echo "  $(hm) LOCK held by another lane"; }
  sleep 60
done
[ -n "$got" ] || { echo "no quiet window in 4 hours $(ts)"; exit 1; }
echo "LOCK taken on a quiet host $(ts)"
BOOT=$(boot)
header start
if [ "$(rpm -q qubes-core-dom0)" != qubes-core-dom0-4.3.53-1.fc41.noarch ]; then
  echo "ABORT: qubes-core-dom0 is $(rpm -q qubes-core-dom0), not the stock 4.3.53-1"; flock -u 9; exit 2
fi
default_state
if ! qubes-prefs | grep -q -E '^default_netvm +D '; then echo "ABORT: default_netvm is set on this host"; flock -u 9; exit 2; fi
for f in $STOCK $PREV $NEW; do [ -f $f ] || { echo "ABORT: missing $f"; flock -u 9; exit 2; }; done
sha256sum $STOCK $PREV $NEW
followers | sed 's/^/  follows default_netvm: /'
PINNED=$(followers | awk -F'|' '$2 != "TemplateVM" {print $1}' | tr '\n' ' ')
trap 'echo "[exit] $(ts)"; restore; rpmv > $R/logs/rpmv-after-f1v.txt; swaplog "END (F1v): qubes-core-dom0 $(rpm -q qubes-core-dom0) (rpm -V $(diff -q $R/logs/rpmv-before-f1v.txt $R/logs/rpmv-after-f1v.txt >/dev/null && echo same as before || echo DIFFERS)), default_netvm $(qubes-prefs | awk "\$1==\"default_netvm\"{print \$2, \$3}"), netvm of [$PINNED] back to the default, test qubes $P-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left), LOCK released (boot_id $BOOT)"; flock -u 9' EXIT
rpmv > $R/logs/rpmv-before-f1v.txt
swaplog "START (F1v): QubesOS/qubes-core-admin#1042, a default_netvm change while libvirt raises an error for one throwaway qube: qubes-core-dom0 4.3.53-1 -> 4.3.53-2.setb -> $(basename $NEW .noarch.rpm) -> 4.3.53-1; throwaway qubes $P-*; the libvirt domain of $S is undefined and destroyed in each step, then qubesd is restarted; default_netvm set to $A/$B during the steps and unset at the end; netvm of [$PINNED] set to none (its current value) meanwhile; holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
for q in $PINNED; do qvm-prefs $q netvm ''; echo "  $q netvm set to none: [$(qvm-prefs $q | awk '$1=="netvm"{print $2, $3}')]"; done

say "setup: net qubes $A $B (running, qubes-firewall on), clients $C1 $C2 (default netvm), $S (netvm $A, address of $C1)"
for q in $(qvm-ls --raw-list | grep "^$P-"); do echo "  removing leftover $q"; qvm-kill $q 2>/dev/null; qvm-remove -f $q >/dev/null 2>&1; done
for n in $A $B; do
  qvm-create --class AppVM --template $T --label red --prop provides_network=True --prop netvm='' --prop memory=400 --prop maxmem=400 $n
  qvm-features $n service.network-manager ''
  qvm-service $n qubes-firewall on
done
qvm-start $A; qvm-start $B
testip $A $A_IP; testip $B $B_IP
qubes-prefs default_netvm $A
for q in $C1 $C2; do
  qvm-create --class AppVM --template $T --label orange --prop memory=400 --prop maxmem=400 $q
  qvm-start $q
done
qvm-create --class AppVM --template $T --label orange --prop memory=400 --prop maxmem=400 --prop netvm=$A $S
qvm-prefs $S ip $(ipof $C1)
guard
state "setup done"

f1v() {
  local t0 sip i
  say "$1 F1v: default_netvm $A -> $B while libvirt raises an error for $S ($C1's address)"
  reset_to_a
  qvm-shutdown --wait --timeout 90 $C1 $C2
  qvm-shutdown --wait --timeout 90 $A && qvm-start $A
  testip $A $A_IP
  qvm-start $S
  guard
  sip=$(ipof $S)
  state "$1 F1v before"
  echo "  $A QubesDB for $S ($sip): $(qdbfw $A $sip)"
  for i in $(seq 1 20); do busy >/dev/null || break; busy; sleep 30; done
  if busy >/dev/null; then echo "F1V-SKIPPED ($1): other lanes are busy on this host"; return; fi
  t0=$(date +%s)
  echo "### $(hm) $1 F1v: virsh undefine $S, then virsh destroy $S"
  virsh -c xen:/// undefine $S 2>&1 | sed 's/^/  | /'
  virsh -c xen:/// destroy $S 2>&1 | sed 's/^/  | /'
  sleep 6
  echo "  $S as qubesd reports it: state=$(qvm-ls --raw-data --fields STATE $S 2>&1) libvirt: $(virsh -c xen:/// domstate $S 2>&1 | head -1)"
  echo "  journal:"; journal_since $t0 | sed 's/^/  j /'
  state "$1 F1v after $S lost its libvirt domain"
  t0=$(date +%s)
  switch "$1 F1v change" qubes-prefs default_netvm $B
  echo "  traceback frames:"; journalctl -u qubesd --since "@$t0" --no-pager -o cat 2>/dev/null | grep -E 'File .*/(mix/net|qubesvm|app)\.py|libvirtError|Cannot block traffic|unhandled exception' | cut -c1-200 | head -20 | sed 's/^/  t /'
  state "$1 F1v after"
  echo "  restarting qubesd to drop the stale libvirt domain object of $S"
  systemctl restart qubesd; waitqubesd
  echo "  $S after the restart: state=$(qvm-ls --raw-data --fields STATE $S)"
  state "$1 F1v after the qubesd restart"
}

say "ARM 1: stock $(rpm -q qubes-core-dom0)"
header arm-stock
f1v stock

say "ARM 2: the previous revision (4.3.53-2.setb)"
swap_core $PREV
header arm-prev
f1v prev

say "ARM 3: this revision ($(basename $NEW))"
swap_core $NEW
header arm-new
f1v new

say "done"
echo "RUN-F1V-DONE $(ts)"
