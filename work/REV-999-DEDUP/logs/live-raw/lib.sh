# Functions of run.sh (everything before its arm() function), for hold.sh. Generated, do not edit.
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

