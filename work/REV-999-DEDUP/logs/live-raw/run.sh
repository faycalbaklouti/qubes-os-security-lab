#!/bin/bash
# Live check of qubes-core-admin#999 (revised) on a bare-metal Qubes OS 4.3.2 dom0.
# Three arms: stock package, package with the commit, stock package again.
# usage: run.sh            (as root in dom0; takes /root/e2e/LOCK for the swap and for each qubesd restart)
set -u
D=/root/e2e/REV-999-DEDUP; L=$D/logs; mkdir -p $L
P=e2e-rev999
UP=$P-up FW=$P-fw WORK=$P-work DVM=$P-dvm DISP=$P-disp GONE=$P-gone GONE2=$P-gone2 BAD=$P-bad
TPL=fedora-44-xfce
STOCK=$D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
PATCHED=$D/rpms/qubes-core-dom0-4.3.53-1.pr999.fc41.noarch.rpm
SITE=$(python3 -c 'import qubes, os; print(os.path.dirname(qubes.__file__))')
A_TTL=100 B_TTL=150 LOCKD=0 SWAPPED=0

ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
note() { printf '    %s\n' "$*"; }
wait_qubesd() { local i; for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; echo "qubesd NOT answering"; return 1; }
dmcheck() { local s; s=$(dmsetup info -c --noheadings -o name,attr 2>/dev/null | awk '$2 ~ /s/'); [ -n "$s" ] && echo "WARNING suspended dm devices: $s"; true; }
quiet_host() { local i; for i in $(seq 60); do pgrep -af '(qvm-create|qvm-clone|qvm-backup-restore|qvm-template|qvm-start|qvm-remove)( |$)' | grep -v "$P" | grep -q . || return 0; sleep 2; done; echo "WARNING another lane keeps creating qubes"; }
swaplog() { echo "$(ts) REV-999-DEDUP $*" >> /root/e2e/SWAP.log; }
lock() { if [ $LOCKD = 0 ]; then exec 9</root/e2e/LOCK; flock -w 1800 9 || { echo "LOCK TIMEOUT"; exit 1; }; fi; LOCKD=$((LOCKD + 1)); }
unlock() { LOCKD=$((LOCKD - 1)); if [ $LOCKD = 0 ]; then flock -u 9; exec 9<&-; fi; }
r() { local vm=$1; shift; timeout 120 qvm-run -q -p --no-gui -u root "$vm" "$*"; }
hashes() { ( cd $SITE && sha256sum firewall.py vm/mix/net.py vm/dispvm.py app.py ) | sed 's/^/    /'; }
pyhashes() { ( cd $SITE && find . -name '*.py' | sort | xargs sha256sum ); }

restart_qubesd() {
  say "restart qubesd"
  lock; quiet_host; dmcheck
  swaplog "qubesd restart for the core-admin#999 live check, arm $ARM"
  systemctl restart qubesd; wait_qubesd; dmcheck
  echo "    qubesd: $(systemctl is-active qubesd), started $(systemctl show qubesd -p ActiveEnterTimestamp --value)"
  unlock
}

mk() { local n=$1; shift
  qvm-kill $n >/dev/null 2>&1; qvm-remove -f $n >/dev/null 2>&1
  qvm-create -q -l red --property qrexec_timeout=300 --property memory=400 --property maxmem=400 "$@" $n
}
start() { local vm=$1 i
  qvm-check -q --running $vm 2>/dev/null || qvm-start -q $vm || { echo "START FAILED: $vm"; return 1; }
  for i in $(seq 60); do r $vm true >/dev/null 2>&1 && return 0; sleep 2; done; echo "qrexec not answering: $vm"; return 1
}
bed() {
  say "test bed: $UP (server, provides network) <- $FW (runs qubes-firewall) <- $WORK, $DVM (disposable template)"
  qvm-check -q $UP 2>/dev/null || mk $UP -C AppVM -t $TPL --property provides_network=True --property netvm=
  qvm-check -q $FW 2>/dev/null || { mk $FW -C AppVM -t $TPL --property provides_network=True --property netvm=$UP; qvm-service $FW qubes-firewall on; }
  qvm-check -q $WORK 2>/dev/null || mk $WORK -C AppVM -t $TPL --property netvm=$FW
  qvm-check -q $DVM 2>/dev/null || mk $DVM -C AppVM -t $TPL --property netvm=$FW --property template_for_dispvms=True
  start $UP && start $FW && start $WORK || { echo BED_FAILED; exit 1; }
  r $FW 'nft list table inet e2ecnt' >/dev/null 2>&1 || r $FW 'nft add table inet e2ecnt; nft add counter inet e2ecnt cicmp; nft add chain inet e2ecnt post "{ type filter hook postrouting priority 300; policy accept; }"; nft add rule inet e2ecnt post oifname eth0 icmp type echo-request counter name cicmp'
  UPIP=$(qvm-prefs $FW visible_gateway)
  note "server ip $UPIP; $FW: $(r $FW 'rpm -q qubes-core-agent-networking; systemctl is-active qubes-firewall' | tr '\n' ' ')"
}
probe() { local b a out
  b=$(r $FW "nft list counter inet e2ecnt cicmp" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  out=$(r $1 "ping -c 3 -i 0.5 -W 1 $UPIP | grep -o '[0-9]* received'")
  a=$(r $FW "nft list counter inet e2ecnt cicmp" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  printf '    PING %s -> %s: 3 sent, %s, echo requests that left %s: %s\n' "$1" "$UPIP" "${out:-0 received}" "$FW" $((a - b))
}
qdbfw() { local ip; ip=$(qvm-prefs $1 ip)
  echo "    QubesDB of $FW, /qubes-firewall/$ip/ (read in $FW):"; r $FW "qubesdb-multiread /qubes-firewall/$ip/" | sed 's/^/      /'
}
list() { echo "    \$ qvm-firewall $1 list"; qvm-firewall $1 list 2>&1 | sed 's/^/    /'; }
expiry_of() { qvm-firewall --raw $1 list | sed -n 's/.*expire=\([0-9]*\).*/\1/p' | head -1; }
rules_expiring() { # vm, ttl: accept icmp for ttl seconds, then drop
  qvm-firewall $1 reset
  qvm-firewall $1 add action=accept proto=icmp expire=+$2; qvm-firewall $1 add action=drop; qvm-firewall $1 del --rule-no 0
}
sleep_until() { local d=$(( $1 - $(date +%s) )); [ $d -gt 0 ] && sleep $d; true; }
watch_qdb() { # label, vm, expiry epoch: poll the net qube's QubesDB from dom0, from 10 s before to 25 s after expiry
  local f=$L/watch-$ARM-$1.txt ip; ip=$(qvm-prefs $2 ip)
  ( sleep_until $(( $3 - 10 ))
    while [ $(date +%s) -lt $(( $3 + 25 )) ]; do
      printf '%s %s\n' "$(date +%s.%3N)" "$(qubesdb-multiread -d $FW /qubes-firewall/$ip/ 2>&1 | tr '\n' ';')"; sleep 0.2
    done ) > $f 2>&1 9<&- &
}
watch_result() { # label, expiry epoch
  python3 - $L/watch-$ARM-$1.txt $2 <<'PY'
import sys
exp = int(sys.argv[2]); rows = [l.split(" ", 1) for l in open(sys.argv[1]) if " " in l]
seen = [(float(t), "action=accept" in r) for t, r in rows]
if not seen:
    print("    no samples"); sys.exit()
last_with = max((t for t, a in seen if a), default=None)
first_without = min((t for t, a in seen if not a and (last_with is None or t > last_with)), default=None)
print("    %d samples from %+.1f s to %+.1f s around the expiry time" % (len(seen), seen[0][0] - exp, seen[-1][0] - exp))
if first_without is None:
    print("    accept rule STILL in the net qube's QubesDB at the last sample, %+.1f s after its expiry time" % (seen[-1][0] - exp))
else:
    print("    accept rule last seen %+.2f s, first gone %+.2f s relative to its expiry time" % (last_with - exp if last_with else float("nan"), first_without - exp))
PY
}
header() {
  say "arm $ARM"
  note "host $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run), $(cat /etc/qubes-release), xen $(xl info | awk '/xen_version/{print $3}'), dom0 kernel $(uname -r)"
  note "$(rpm -q qubes-core-dom0 qubes-core-admin-client python3 | tr '\n' ' ')"
  hashes
}
journal_since() { journalctl -u qubesd --since "@$1" -o short-iso --no-pager 2>/dev/null; }

arm() {
  ARM=$1; local EXPA EXPB J0 TR; J0=$(date +%s)
  header
  qvm-firewall $WORK reset; qvm-firewall $DVM reset

  lock; quiet_host
  say "A: running qube, rules: accept icmp for $A_TTL s, then drop"
  rules_expiring $WORK $A_TTL; EXPA=$(expiry_of $WORK)
  [ -n "$EXPA" ] || { echo "cannot read the expiry time of $WORK"; unlock; return 1; }
  list $WORK; qdbfw $WORK; probe $WORK
  watch_qdb A $WORK $EXPA
  restart_qubesd; TR=$(date +%s)
  unlock
  [ $(( EXPA - TR )) -ge 30 ] || echo "ARM INVALID: qubesd was restarted only $(( EXPA - TR )) s before the expiry"
  say "A: after the restart, $(( EXPA - TR )) s before the rule expires (it must still apply)"
  list $WORK; qdbfw $WORK; probe $WORK

  say "B: disposable template with accept icmp for $B_TTL s, then drop; a named disposable is created from it"
  rules_expiring $DVM $B_TTL; EXPB=$(expiry_of $DVM)
  [ -n "$EXPB" ] || { echo "cannot read the expiry time of $DVM"; return 1; }
  mk $DISP -C DispVM -t $DVM --property netvm=$FW
  list $DISP
  start $DISP; note "disposable running, $(( EXPB - $(date +%s) )) s before the rule expires"
  qdbfw $DISP; probe $DISP
  watch_qdb B $DISP $EXPB

  sleep_until $(( EXPA + 8 ))
  say "A: $(( $(date +%s) - EXPA )) s after the rule expired (qubesd was restarted $(( EXPA - TR )) s before that)"
  list $WORK; qdbfw $WORK; probe $WORK

  sleep_until $(( EXPB + 8 ))
  say "B: $(( $(date +%s) - EXPB )) s after the rule expired"
  echo "  disposable template:"; list $DVM
  echo "  disposable:"; list $DISP; qdbfw $DISP; probe $DISP
  sleep_until $(( EXPB + 26 ))
  say "when the accept rule left the net qube's QubesDB (polled from dom0 every 0.2 s)"
  echo "  A ($WORK, expiry $(date -u -d @$EXPA +%T)):"; watch_result A $EXPA
  echo "  B ($DISP, expiry $(date -u -d @$EXPB +%T)):"; watch_result B $EXPB

  say "still works 1: a temporary rule without any restart ends on time (accept icmp for 20 s, then drop)"
  rules_expiring $WORK 20; local E; E=$(expiry_of $WORK); probe $WORK
  sleep_until $(( E + 6 )); note "$(( $(date +%s) - E )) s after expiry:"; qdbfw $WORK; probe $WORK

  say "still works 2: permanent rules apply at once (drop icmp first, then reset to the default accept)"
  qvm-firewall $WORK reset; qvm-firewall $WORK add --before 0 action=drop proto=icmp; list $WORK; probe $WORK
  qvm-firewall $WORK reset; probe $WORK

  say "still works 3: a qube gets its rules when it starts (drop icmp, accept; qube restarted)"
  qvm-firewall $WORK add --before 0 action=drop proto=icmp
  qvm-shutdown -q --wait --timeout 90 $WORK; start $WORK && note "restarted $WORK"; qdbfw $WORK; probe $WORK
  qvm-firewall $WORK reset

  say "still works 4: qubes removed while a temporary rule is pending (25 s): one plain qube, one disposable"
  mk $GONE -C AppVM -t $TPL --property netvm=$FW; rules_expiring $GONE 25
  rules_expiring $DVM 25; mk $GONE2 -C DispVM -t $DVM --property netvm=$FW
  local G; G=$(date +%s); qvm-remove -f $GONE $GONE2 && note "removed $GONE and $GONE2"
  sleep 32
  note "qubesd journal since the removal: 'Exception in callback' lines: $(journal_since $G | grep -c 'Exception in callback')"
  journal_since $G | grep -E "Exception in callback|firewall save error|Error" | cut -c1-200 | head -6 | sed 's/^/      /'
  qvm-firewall $DVM reset

  say "still works 5: qubesd starts with a qube whose firewall.xml it cannot load"
  mk $BAD -C AppVM -t $TPL --property netvm=$FW
  echo '<firewall version="3"/>' > /var/lib/qubes/appvms/$BAD/firewall.xml
  local B0; B0=$(date +%s)
  restart_qubesd
  note "qvm-ls answers: $(qvm-ls --raw-list | wc -l) qubes listed"
  echo "    \$ qvm-firewall $BAD list"; qvm-firewall $BAD list 2>&1 | tail -2 | cut -c1-200 | sed 's/^/    /'; note "exit code ${PIPESTATUS[0]}"
  note "journal since the restart, lines about the firewall of $BAD:"
  journal_since $B0 | grep -E "$BAD" | grep -iE "firewall" | cut -c1-220 | head -4 | sed 's/^/      /'
  list $WORK; probe $WORK
  qvm-remove -f $BAD >/dev/null 2>&1; qvm-kill $DISP >/dev/null 2>&1; qvm-remove -f $DISP >/dev/null 2>&1

  say "qubesd journal of this arm"
  journal_since $J0 > $L/journal-$ARM.txt
  note "$(wc -l < $L/journal-$ARM.txt) lines; Traceback: $(grep -c Traceback $L/journal-$ARM.txt); 'Exception in callback': $(grep -c 'Exception in callback' $L/journal-$ARM.txt); 'Task was destroyed': $(grep -c 'Task was destroyed' $L/journal-$ARM.txt); 'firewall save error': $(grep -c 'firewall save error' $L/journal-$ARM.txt); 'Cannot load firewall': $(grep -c 'Cannot load firewall' $L/journal-$ARM.txt)"
  note "package at the end of the arm: $(rpm -q qubes-core-dom0)"
  say "end of arm $ARM"
}

_swap() {
  quiet_host; dmcheck
  echo "[swap] $(ts) before: $(rpm -q qubes-core-dom0)"
  rpm -K "$1" | sed 's/^/[swap] /'
  rpm -Uvh --oldpackage --replacepkgs "$1" 2>&1 | tail -1 | sed 's/^/[swap] /'
  systemctl restart qubesd; wait_qubesd; dmcheck
  echo "[swap] $(ts) after:  $(rpm -q qubes-core-dom0), qubesd $(systemctl is-active qubesd)"
}
restore_stock() {
  lock
  _swap $STOCK
  pyhashes > $D/py.after; rpm -V qubes-core-dom0 > $D/rpmV.after 2>&1
  if cmp -s $D/py.before $D/py.after; then echo "[swap] all $(wc -l < $D/py.after) Python files of the package are the stock ones again"; else echo "[swap] PYTHON FILES DIFFER FROM STOCK"; diff $D/py.before $D/py.after | head; fi
  if diff -q $D/rpmV.before $D/rpmV.after >/dev/null; then RV="same as before the swap ($(wc -l < $D/rpmV.after) lines)"; else RV="DIFFERS: $(diff $D/rpmV.before $D/rpmV.after | tr '\n' ';')"; fi
  echo "[swap] rpm -V qubes-core-dom0: $RV"
  swaplog "SWAP END restored $(rpm -q qubes-core-dom0); rpm -V $RV"
  SWAPPED=0
  unlock
}
patched_arm() {
  lock
  SWAPPED=1
  swaplog "SWAP START qubes-core-dom0 4.3.53-1.fc41 -> 4.3.53-1.pr999.fc41 -> 4.3.53-1.fc41 (core-admin#999 live check, boot_id $(cat /proc/sys/kernel/random/boot_id))"
  _swap $PATCHED
  pyhashes > $D/py.patched
  echo "[swap] Python files that differ from the stock package:"; diff $D/py.before $D/py.patched | awk '/^>/ {print "[swap]   " $3}'
  arm patched > $L/arm-patched.log 2>&1
  restore_stock
  unlock
}
trap 'exit 143' TERM INT HUP
trap '[ $SWAPPED = 0 ] || restore_stock' EXIT

exec > >(tee -a $L/run.log) 2>&1
echo "=== run start $(ts) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
[ "$(rpm -q qubes-core-dom0)" = qubes-core-dom0-4.3.53-1.fc41.noarch ] || { echo "dom0 does not run the stock package: $(rpm -q qubes-core-dom0)"; exit 1; }
rpm -K $STOCK $PATCHED; sha256sum $STOCK $PATCHED
pyhashes > $D/py.before; rpm -V qubes-core-dom0 > $D/rpmV.before 2>&1; echo "rpm -V before: $(wc -l < $D/rpmV.before) lines: $(tr '\n' ';' < $D/rpmV.before)"
bed
arm stock-before > $L/arm-stock-before.log 2>&1; echo "arm stock-before done $(ts)"
patched_arm; echo "arm patched done $(ts)"
arm stock-after > $L/arm-stock-after.log 2>&1; echo "arm stock-after done $(ts)"
say "cleanup"
for vm in $DISP $GONE $GONE2 $BAD $WORK $DVM $FW $UP; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
echo "qubes left: $(qvm-ls --raw-list | grep -c "^$P" )"; echo "package: $(rpm -q qubes-core-dom0); qubesd $(systemctl is-active qubesd)"
echo "=== RUN-FINISHED $(ts)"
