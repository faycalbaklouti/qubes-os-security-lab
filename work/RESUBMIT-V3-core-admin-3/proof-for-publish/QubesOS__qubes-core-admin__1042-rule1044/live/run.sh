#!/bin/bash
# Live run for QubesOS/qubes-core-admin#1042 in dom0, under /root/e2e/LOCK.
# N1: default_netvm A -> B with two running clients. N2: the same with one client paused, then unpaused.
# F1: the same change while libvirt can't be reached, after a failed kill of a qube that has the first
# client's address (manually set). L1 (stock and this revision only): qubesd starts with a netvm loop
# between the two running net qubes in qubes.xml. Packages: stock 4.3.53-1, the previous revision
# (.setb), this revision (NEW-NAME), stock again. Restores the stock package, the unset default,
# qubes.xml if L1 was interrupted, and the libvirt units.
set -u
. /root/e2e/RESUBMIT-V3-core-admin-3/r1044d/lib.sh
exec > >(tee -a $R/logs/run.log) 2>&1

PINNED=
L1_BAK=
restore() {
  echo "[restore] $(ts)"
  local u q
  for u in $SOCKETS; do systemctl is-active -q $u || systemctl start $u; done
  if [ -n "$L1_BAK" ]; then
    echo "  L1 was interrupted: restoring qubes.xml from $L1_BAK"
    systemctl stop qubesd; cp -a $L1_BAK /var/lib/qubes/qubes.xml
  fi
  systemctl is-active -q qubesd || systemctl start qubesd
  waitqubesd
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
  echo "[restore] $(ts) $(rpm -q qubes-core-dom0); $(default_state); test qubes left: $(qvm-ls --raw-list | grep -c "^$P-"); libvirt units: $(systemctl is-active $SOCKETS virtxend.service | tr '\n' ' ')"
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
rpm -K $STOCK
echo "libvirt units before: $(systemctl is-active $SOCKETS virtxend.service | tr '\n' ' '); enabled: $(systemctl is-enabled $SOCKETS | tr '\n' ' ')"
followers | sed 's/^/  follows default_netvm: /'
PINNED=$(followers | awk -F'|' '$2 != "TemplateVM" {print $1}' | tr '\n' ' ')
trap 'echo "[exit] $(ts)"; restore; rpmv > $R/logs/rpmv-after.txt; swaplog "END: qubes-core-dom0 $(rpm -q qubes-core-dom0) (rpm -V $(diff -q $R/logs/rpmv-before.txt $R/logs/rpmv-after.txt >/dev/null && echo same as before || echo DIFFERS)), default_netvm $(qubes-prefs | awk "\$1==\"default_netvm\"{print \$2, \$3}"), netvm of [$PINNED] back to the default, libvirt units $(systemctl is-active $SOCKETS | tr "\n" " "), test qubes $P-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left), LOCK released (boot_id $BOOT)"; flock -u 9' EXIT
rpmv > $R/logs/rpmv-before.txt
swaplog "START: QubesOS/qubes-core-admin#1042 live run of default_netvm changes: qubes-core-dom0 4.3.53-1 -> 4.3.53-2.setb -> $(basename $NEW .noarch.rpm) -> 4.3.53-1; throwaway qubes $P-*; default_netvm set to $A/$B during the arms and unset again at the end; netvm of [$PINNED] set to none (its current value) meanwhile, so it doesn't follow the test default; libvirt (virtxend and its sockets) stopped for a few seconds in each F1 step; qubesd restarted with a netvm loop between the two test net qubes in qubes.xml in two L1 steps (backup kept); holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
for q in $PINNED; do qvm-prefs $q netvm ''; echo "  $q netvm set to none: [$(qvm-prefs $q | awk '$1=="netvm"{print $2, $3}')]"; done
qubesd-query --help 2>&1 | head -3

say "setup: net qubes $A $B (running, qubes-firewall on), clients $C1 $C2 (default netvm), $S (netvm $A, address of $C1, halted)"
for q in $(qvm-ls --raw-list | grep "^$P-"); do echo "  removing leftover $q"; qvm-kill $q 2>/dev/null; qvm-remove -f $q >/dev/null 2>&1; done
for n in $A $B; do
  qvm-create --class AppVM --template $T --label red --prop provides_network=True --prop netvm='' --prop memory=400 --prop maxmem=400 $n
  qvm-features $n service.network-manager ''
  qvm-service $n qubes-firewall on
done
qvm-start $A; qvm-start $B
testip $A $A_IP; testip $B $B_IP
for n in $A $B; do echo "  $n: qubes-firewall $(timeout 60 qvm-run --no-gui -p -u root $n 'systemctl is-active qubes-firewall' < /dev/null 2>&1)"; done
qubes-prefs default_netvm $A
for q in $C1 $C2; do
  qvm-create --class AppVM --template $T --label orange --prop memory=400 --prop maxmem=400 $q
  qvm-start $q
done
qvm-create --class AppVM --template $T --label orange --prop memory=400 --prop maxmem=400 --prop netvm=$A $S
qvm-prefs $S ip $(ipof $C1)
guard
state "setup done"

n1() {
  say "$1 N1: default_netvm $A -> $B with $C1 and $C2 running"
  reset_to_a
  state "$1 N1 before"
  switch "$1 N1" qubes-prefs default_netvm $B
  state "$1 N1 after"
  ping1 $C1 $B_IP; ping1 $C2 $B_IP
}
n2() {
  say "$1 N2: default_netvm $A -> $B with $C1 paused, then unpaused"
  reset_to_a
  qvm-pause $C1
  state "$1 N2 before ($C1 paused)"
  switch "$1 N2" qubes-prefs default_netvm $B
  state "$1 N2 after the change, $C1 still paused"
  qvm-unpause $C1; sleep 8
  state "$1 N2 after unpausing $C1"
  ping1 $C1 $B_IP
}
f1() {
  local i t0 d0 sip
  say "$1 F1: default_netvm $A -> $B while libvirt can't be reached, after a failed kill of $S ($C1's address)"
  reset_to_a
  qvm-shutdown --wait --timeout 90 $C1 $C2
  qvm-shutdown --wait --timeout 90 $A && qvm-start $A
  testip $A $A_IP
  qvm-start $S
  guard
  sip=$(ipof $S)
  state "$1 F1 before"
  echo "  $A QubesDB for $S ($sip): $(qdbfw $A $sip)"
  for i in $(seq 1 20); do busy >/dev/null || break; busy; sleep 30; done
  if busy >/dev/null; then echo "F1-SKIPPED ($1): other lanes are busy on this host"; qvm-kill $S; return; fi
  t0=$(date +%s); d0=$(date +%s.%N)
  systemctl stop $SOCKETS virtxend.service
  echo "### $(hm) libvirt stopped: $(systemctl is-active $SOCKETS virtxend.service | tr '\n' ' ')"
  echo "### $(hm) $1 F1 kill: qubesd-query -e --fail dom0 admin.vm.Kill $S"
  qubesd-query -e --fail dom0 admin.vm.Kill $S 2>&1 | tr '\0' ' ' | sed 's/^/  | /'; echo "  exit code ${PIPESTATUS[0]}"
  echo "### $(hm) $1 F1 change: qubesd-query --fail dom0 admin.property.Set dom0 default_netvm <<< $B (the call qubes-prefs makes)"
  printf '%s' "$B" | qubesd-query --fail dom0 admin.property.Set dom0 default_netvm 2>&1 | tr '\0' ' ' | sed 's/^/  | /'; echo "  exit code ${PIPESTATUS[1]}"
  systemctl start $SOCKETS
  echo "### $(hm) libvirt started again after $(awk "BEGIN{printf \"%.1f\", $(date +%s.%N) - $d0}") s: $(systemctl is-active $SOCKETS | tr '\n' ' ')"
  waitqubesd
  sleep 2
  echo "  journal:"; journal_since $t0 | sed 's/^/  j /'
  state "$1 F1 after"
  echo "  $A QubesDB for $S ($sip): $(qdbfw $A $sip)"
  qvm-kill $S 2>&1 | sed 's/^/  cleanup | /'
  qvm-check -q --running $S 2>/dev/null && echo "  WARN: $S still running"
}

l1() {
  local q rc d0 t0
  say "$1 L1: qubesd starts with a netvm loop between the running net qubes $A and $B in qubes.xml"
  for q in $C1 $C2 $S; do qvm-check -q --running $q 2>/dev/null && qvm-shutdown --wait --timeout 90 $q; done
  qubes-prefs -D default_netvm
  qvm-prefs $B netvm $A
  echo "  $A: netvm=[$(qvm-prefs $A netvm)] state=$(qvm-ls --raw-data --fields STATE $A); $B: netvm=[$(qvm-prefs $B netvm)] state=$(qvm-ls --raw-data --fields STATE $B) vifs=[$(vifs $B)]"
  for i in $(seq 1 20); do busy >/dev/null || break; busy; sleep 30; done
  if busy >/dev/null; then echo "L1-SKIPPED ($1): other lanes are busy on this host"; qvm-prefs $B netvm ''; return; fi
  systemctl stop qubesd
  L1_BAK=$R/logs/qubes.xml.before-l1-$1
  cp -a /var/lib/qubes/qubes.xml $L1_BAK
  python3 $R/setnetvm.py /var/lib/qubes/qubes.xml $A $B
  t0=$(date +%s); d0=$(date +%s.%N)
  timeout 150 systemctl start qubesd; rc=$?
  echo "### $(hm) $1 L1: systemctl start qubesd exit $rc after $(awk "BEGIN{printf \"%.1f\", $(date +%s.%N) - $d0}") s"
  if [ $rc != 0 ] || ! waitqubesd; then
    echo "L1-HANG ($1): qubesd didn't come up; restoring qubes.xml"
    systemctl stop qubesd; cp -a $L1_BAK /var/lib/qubes/qubes.xml; systemctl start qubesd; waitqubesd
  fi
  L1_BAK=
  echo "  journal:"; journal_since $t0 | sed 's/^/  j /'
  echo "  after the start: $A netvm=[$(qvm-prefs $A netvm)] state=$(qvm-ls --raw-data --fields STATE $A); $B netvm=[$(qvm-prefs $B netvm)] state=$(qvm-ls --raw-data --fields STATE $B) vifs=[$(vifs $B)]"
  qvm-prefs $A netvm ''; qvm-prefs $B netvm ''
  echo "  netvm of $A and $B set to none again: [$(qvm-prefs $A netvm)] [$(qvm-prefs $B netvm)], vifs of $B=[$(vifs $B)]"
}

say "ARM 1: stock $(rpm -q qubes-core-dom0)"
header arm-stock
n1 stock; n2 stock; f1 stock; l1 stock

say "ARM 2: the previous revision (4.3.53-2.setb)"
swap_core $PREV
header arm-prev
n1 prev; n2 prev; f1 prev

say "ARM 3: this revision ($(basename $NEW))"
swap_core $NEW
header arm-new
n1 new; n2 new; f1 new; l1 new

say "ARM 4: stock again"
swap_core $STOCK
header arm-stock-again
n1 stock-again; n2 stock-again

say "done"
echo "RUN-DONE $(ts)"
