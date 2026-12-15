#!/bin/bash
# L4 lane: live scenarios for the qubes-core-admin firewall PRs (#999 #1000 #1011 #1015).
# Bed: e2e-u34-up (server, provides network) <- e2e-u34-fw (stock agent, runs qubes-firewall)
# The qube under test sits behind e2e-u34-fw; "probe" pings e2e-u34-up and also counts
# echo requests leaving e2e-u34-fw's uplink.
# usage: sadmin.sh <label> <999|1000|1011|1015>
set -u
source /root/completion-20261212/EXP-U34/admin/lib.sh
LABEL=$1 CASE=$2
BASET=${BASET:-debian-13-xfce} UP=e2e-u34-up FW=${FW:-e2e-u34-fws}
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
mk() { # name, extra args...
  local n=$1; shift
  qvm-kill $n >/dev/null 2>&1; qvm-remove -f $n >/dev/null 2>&1
  qvm-create -q -l red --prop qrexec_timeout=1800 --prop memory=400 --prop maxmem=400 "$@" $n
}
bed() {
  if ! qvm-check -q --running $UP 2>/dev/null || ! qvm-check -q --running $FW 2>/dev/null; then
    qvm-check -q $UP 2>/dev/null || mk $UP -C AppVM -t $BASET --prop provides_network=True --prop netvm=
    qvm-check -q $FW 2>/dev/null || { mk $FW -C AppVM -t fedora-44-xfce --prop provides_network=True --prop netvm=$UP; qvm-service $FW qubes-firewall on; }
    qvm-check -q --running $UP || qvm-start -q $UP || { echo BED_START_FAILED; exit 1; }
    qvm-check -q --running $FW || qvm-start -q $FW || { echo BED_START_FAILED; exit 1; }
  fi
  if ! r $FW 'nft list table inet e2el4a' >/dev/null 2>&1; then
    r $FW 'nft add table inet e2el4a; nft add counter inet e2el4a cicmp; nft add chain inet e2el4a post "{ type filter hook postrouting priority 300; policy accept; }"; nft add rule inet e2el4a post oifname eth0 icmp type echo-request counter name cicmp'
  fi
  UPIP=$(qvm-prefs $FW visible_gateway)
}
probe() { # $1 vm ; prints replies and echo requests that left the fw uplink
  local b a out
  b=$(r $FW "nft list counter inet e2el4a cicmp" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  out=$(r $1 "ping -c 3 -i 0.5 -W 1 $UPIP | grep -o '[0-9]* received'")
  a=$(r $FW "nft list counter inet e2el4a cicmp" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  printf '    PROBE %s -> %s: %s, echo requests leaving %s: %s\n' "$1" "$UPIP" "${out:-0 received}" "$FW" $((a - b))
}
qdbfw() { # $1 vm: firewall rules for it in the netvm's QubesDB
  local ip; ip=$(qvm-prefs $1 ip)
  echo "    QubesDB in $FW /qubes-firewall/$ip/:"; r $FW "qubesdb-multiread /qubes-firewall/$ip/ | sed 's/^/      /'"
}
restart_qubesd() { say "restart qubesd"; qrestart; for i in $(seq 1 60); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 2; done; systemctl is-active qubesd; }
hdr() { say "run $LABEL case $CASE"; rpm -q qubes-core-dom0 xen-runtime qubes-core-admin-client; xl info | grep xen_version; uname -r
  P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))'); sha256sum $P/firewall.py $P/vm/mix/net.py $P/vm/dispvm.py $P/vm/mix/dvmtemplate.py $P/app.py | sed "s|$P/||"
  r $FW 'rpm -q qubes-core-agent-networking'; echo "server ip $UPIP"; }

case $CASE in
999)
  bed; hdr
  C=e2e-u34-c9 D=e2e-u34-d9 N=e2e-u34-n9
  mk $C -C AppVM -t $BASET --prop netvm=$FW
  mk $D -C AppVM -t $BASET --prop netvm=$FW --prop template_for_dispvms=True
  qvm-start -q $C
  say "A: running qube, rules: accept icmp expire=+75 s, then drop"
  qvm-firewall $C add action=accept proto=icmp expire=+75; qvm-firewall $C add action=drop; qvm-firewall $C del --rule-no 0
  T0=$(date +%s); qvm-firewall $C list; probe $C
  sleep 5; restart_qubesd
  say "B: disposable template with accept icmp expire=+75 s, then drop; named disposable created from it"
  qvm-firewall $D add action=accept proto=icmp expire=+75; qvm-firewall $D add action=drop; qvm-firewall $D del --rule-no 0
  T1=$(date +%s)
  mk $N -C DispVM -t $D --prop netvm=$FW
  qvm-start -q $N; qvm-firewall $N list; probe $N
  while [ $(( $(date +%s) - T1 )) -lt 105 ]; do sleep 5; done
  say "A after expiry ($(( $(date +%s) - T0 )) s after the rule was added, qubesd restarted in between)"
  qvm-firewall $C list; qdbfw $C; probe $C
  say "B after expiry ($(( $(date +%s) - T1 )) s after the template rule was added)"
  echo "  template:"; qvm-firewall $D list; echo "  disposable:"; qvm-firewall $N list; qdbfw $N; probe $N
  say "regression: non-expiring rules, list/reset, start/stop"
  qvm-firewall $C reset; qvm-firewall $C add --before 0 action=drop proto=icmp; qvm-firewall $C list; probe $C
  qvm-firewall $C reset; probe $C
  qvm-shutdown --wait -q $C; qvm-start -q $C && echo "restart of $C ok"; probe $C
  journalctl -u qubesd --since "-10min" --no-pager -o cat | grep -iE "traceback|error" | head -5; echo "(qubesd journal errors end)"
  for vm in $N $C $D; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
  ;;
1000)
  bed; hdr
  D=e2e-u34-d10 N=e2e-u34-n10 D0=e2e-u34-d10z N0=e2e-u34-n10z
  mk $D -C AppVM -t $BASET --prop netvm=$FW --prop template_for_dispvms=True
  say "disposable template $D with the single rule drop"
  qvm-firewall $D add action=drop; qvm-firewall $D del --rule-no 0; qvm-firewall $D list
  mk $N -C DispVM -t $D --prop netvm=$FW
  say "named disposable $N right after creation"
  qvm-firewall $N list; ls -l /var/lib/qubes/appvms/$N/firewall.xml 2>&1 | sed 's/^/    /'
  say "unnamed disposable from $D (qvm-run --dispvm), running"
  ( qvm-run -q --no-gui --dispvm=$D 'sleep 900' >/dev/null 2>&1 & ); sleep 3
  for i in $(seq 1 120); do U=$(qvm-ls --raw-data -O name,template | awk -F'|' -v d=$D '$2==d && $1 ~ /^disp[0-9]+$/ {print $1}' | head -1); [ -n "$U" ] && qvm-check -q --running $U 2>/dev/null && break; sleep 5; done
  echo "    unnamed: $U"; ls -l /var/lib/qubes/appvms/$U/firewall.xml 2>&1 | sed 's/^/    /'; probe $U
  restart_qubesd
  say "after qubesd restart"
  echo "  $N:"; qvm-firewall $N list; echo "  $U:"; qvm-firewall $U list
  say "start the named disposable and check enforcement"
  qvm-start -q $N; qdbfw $N; probe $N
  say "regression: unfirewalled disposable template -> no firewall.xml for its named disposable"
  mk $D0 -C AppVM -t $BASET --prop netvm=$FW --prop template_for_dispvms=True
  mk $N0 -C DispVM -t $D0 --prop netvm=$FW
  ls /var/lib/qubes/appvms/$D0/ /var/lib/qubes/appvms/$N0/ | sed 's/^/    /'
  qvm-start -q $N0 && probe $N0
  say "regression: backup + restore of the named disposable"
  rm -rf /root/completion-20261212/EXP-U34/admin/bk; mkdir -p /root/completion-20261212/EXP-U34/admin/bk
  qvm-shutdown --wait -q $N
  qvm-backup -q --yes --no-compress --passphrase-file <(echo l4test) /root/completion-20261212/EXP-U34/admin/bk $N >/dev/null 2>&1; echo "backup rc=$?"
  qvm-remove -f $N >/dev/null
  qvm-backup-restore -q --yes --passphrase-file <(echo l4test) /root/completion-20261212/EXP-U34/admin/bk/qubes-backup-* >/dev/null 2>&1; echo "restore rc=$?"
  echo "  restored $N:"; qvm-firewall $N list
  rm -rf /root/completion-20261212/EXP-U34/admin/bk
  journalctl -u qubesd --since "-15min" --no-pager -o cat | grep -iE "traceback" | head -5; echo "(qubesd journal tracebacks end)"
  qvm-kill $U >/dev/null 2>&1; sleep 5
  for vm in $N0 $D0 $N $U $D; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
  ;;
1011)
  bed; hdr
  A=e2e-u34-a11 B=e2e-u34-b11
  mk $A -C AppVM -t $BASET --prop netvm=$FW --prop ip=10.137.0.250
  qvm-firewall $A add action=drop; qvm-firewall $A del --rule-no 0
  qvm-start -q $A
  say "A $A: manually set IP 10.137.0.250, single rule drop, running"
  qvm-firewall $A list; qdbfw $A; probe $A
  say "qvm-clone $A -> $B (copies the manually set IP), set $B firewall to accept"
  qvm-remove -f $B >/dev/null 2>&1
  qvm-clone -q $A $B; echo "clone rc=$?"; echo "    $B ip: $(qvm-prefs $B ip)"
  qvm-firewall $B reset; qvm-firewall $B list
  say "start $B while $A is running"
  qvm-start $B 2>&1 | tail -2; echo "start rc=${PIPESTATUS[0]}"; qvm-ls --raw-data -O name,state,ip $A $B
  say "is $A still firewalled?"
  qdbfw $A; probe $A
  say "regression: halt $A, then $B starts and has accept"
  qvm-kill $B >/dev/null 2>&1; qvm-shutdown --wait -q $A; sleep 2
  qvm-start -q $B; echo "start rc=$?"; qdbfw $B; probe $B
  say "regression: normal qube clone+start (auto IP)"
  qvm-kill $B >/dev/null 2>&1
  mk e2e-u34-c11 -C AppVM -t $BASET --prop netvm=$FW; qvm-clone -q e2e-u34-c11 e2e-u34-c11b; qvm-start -q e2e-u34-c11 && qvm-start -q e2e-u34-c11b && echo "both started"; qvm-ls --raw-data -O name,state,ip e2e-u34-c11 e2e-u34-c11b
  journalctl -u qubesd --since "-15min" --no-pager -o cat | grep -iE "traceback" | head -5; echo "(qubesd journal tracebacks end)"
  for vm in e2e-u34-c11b e2e-u34-c11 $B $A; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
  ;;
1015)
  bed; hdr
  D=e2e-u34-d15
  mk $D -C AppVM -t $BASET --prop netvm=$FW --prop template_for_dispvms=True
  qvm-features $D preload-dispvm-max 1
  say "waiting for one preloaded disposable of $D"
  for i in $(seq 1 120); do P1=$(qvm-features $D preload-dispvm 2>/dev/null); [ -n "$P1" ] && qvm-check -q --running $P1 2>/dev/null && break; sleep 5; done
  sleep 20; P1=$(qvm-features $D preload-dispvm); echo "    preloaded: $P1"; qvm-firewall $P1 list; qvm-tags $P1 list
  say "change the disposable template: firewall drop + tag l4tag"
  qvm-firewall $D add --before 0 action=drop; qvm-tags $D add l4tag; qvm-firewall $D list
  sleep 30
  for i in $(seq 1 60); do P2=$(qvm-features $D preload-dispvm 2>/dev/null); [ -n "$P2" ] && qvm-check -q --running $P2 2>/dev/null && break; sleep 5; done
  echo "    preloaded now: $P2 (was $P1)"; qvm-firewall $P2 list; qvm-tags $P2 list
  say "use the preloaded disposable: qvm-run --dispvm=$D ping"
  b=$(r $FW "nft list counter inet e2el4a cicmp" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  out=$(timeout 600 qvm-run -p --no-gui --dispvm=$D "echo running in \$(hostname); ping -c 3 -i 0.5 -W 1 $UPIP | grep -o '[0-9]* received'" 2>&1)
  a=$(r $FW "nft list counter inet e2el4a cicmp" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  echo "    $out" | tr '\n' ' '; echo; echo "    echo requests leaving $FW: $((a - b))"
  say "regression: preload refills after use"
  sleep 60; echo "    preloaded: $(qvm-features $D preload-dispvm)"
  journalctl -u qubesd --since "-20min" --no-pager -o cat | grep -iE "traceback" | head -5; echo "(qubesd journal tracebacks end)"
  qvm-features --unset $D preload-dispvm-max; sleep 10
  for vm in $(qvm-ls --raw-data -O name,template | awk -F'|' -v d=$D '$2==d {print $1}') $D; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
  ;;
esac
say "end $LABEL $CASE"
