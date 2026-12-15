#!/bin/bash
# QubesOS/qubes-core-admin#1000: a disposable keeps the firewall rules it inherits from its disposable template
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
LABEL=$1
UP=e2e-rcca-up FW=e2e-rcca-fw DT=e2e-rcca-dvm N=e2e-rcca-named D0=e2e-rcca-dvm0 N0=e2e-rcca-named0 DX=e2e-rcca-dvmx
L=$D/logs/s1000-$LABEL; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
START=$(date '+%Y-%m-%d %H:%M:%S')
bed() {
  qvm-check -q $UP 2>/dev/null || mk $UP -C AppVM -t $T --prop provides_network=True --prop netvm=
  qvm-check -q $FW 2>/dev/null || { mk $FW -C AppVM -t $T --prop provides_network=True --prop netvm=$UP; qvm-service $FW qubes-firewall on; }
  qvm-check -q --running $UP || startq $UP
  qvm-check -q --running $FW || startq $FW
  r $FW 'nft list table inet rcca' >/dev/null 2>&1 || r $FW 'nft add table inet rcca; nft add counter inet rcca pings; nft add chain inet rcca post "{ type filter hook postrouting priority 300; policy accept; }"; nft add rule inet rcca post oifname eth0 icmp type echo-request counter name pings'
  UPIP=$(qvm-prefs $FW visible_gateway)
}
probe() {
  local b a out
  b=$(r $FW "nft list counter inet rcca pings" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  out=$(r $1 "ping -c 3 -i 0.5 -W 1 $UPIP | grep -o '[0-9]* received'")
  a=$(r $FW "nft list counter inet rcca pings" | sed -n 's/.*packets \([0-9]*\).*/\1/p')
  printf '    PROBE %s -> upstream %s: %s; echo requests that left the firewall qube: %s\n' "$1" "$UPIP" "${out:-0 received}" $((a - b))
}
fwxml() { local f=/var/lib/qubes/appvms/$1/firewall.xml; [ -e $f ] && echo "    $1: firewall.xml present ($(stat -c %s $f) bytes)" || echo "    $1: no firewall.xml"; }
qdbfw() { local ip; ip=$(qvm-prefs $1 ip); echo "    QubesDB of $FW for $1 (/qubes-firewall/$ip/):"; r $FW "qubesdb-multiread /qubes-firewall/$ip/ | sed 's/^/      /'"; }
unnamed() { local i u; ( qvm-run -q --no-gui --dispvm=$1 'sleep 1200' >/dev/null 2>&1 & ); sleep 5
  for i in $(seq 1 120); do u=$(qvm-ls --raw-data -O name,template | awk -F'|' -v d=$1 '$2==d && $1 ~ /^disp[0-9]+$/ {print $1}' | head -1); [ -n "$u" ] && qvm-check -q --running $u 2>/dev/null && break; sleep 5; done; echo $u; }
restart_qubesd() { say "restart qubesd"; quiet_for_qubesd; systemctl restart qubesd; waitqubesd; echo "    qubesd $(systemctl is-active qubesd)"; }

say "run $LABEL"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0 qubes-core-admin-client xen-runtime; uname -r
P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))')
echo "installed qubes/vm/dispvm.py sha256 $(sha256sum $P/vm/dispvm.py | cut -d' ' -f1); domain-create-on-disk handler lines: $(grep -c 'def on_domain_create_on_disk' $P/vm/dispvm.py)"
bed
echo "firewall qube $FW: $(r $FW 'rpm -q qubes-core-agent-networking'); upstream address $UPIP"

say "side-effect check, started first: disposable template $DX with a temporary rule (accept icmp, ends in 240 s), then drop"
mk $DX -C AppVM -t $T --prop netvm=$FW --prop template_for_dispvms=True
qvm-firewall $DX add action=accept proto=icmp expire=+240; qvm-firewall $DX add action=drop; qvm-firewall $DX del --rule-no 0
XEND=$(( $(date +%s) + 240 ))
qvm-firewall $DX list
timeout 900 qvm-run -q --no-gui --dispvm=$DX true; echo "    qvm-run --dispvm=$DX true: exit $? (the disposable is removed when the command ends)"

say "disposable template $DT with the single rule drop"
mk $DT -C AppVM -t $T --prop netvm=$FW --prop template_for_dispvms=True
qvm-firewall $DT add action=drop; qvm-firewall $DT del --rule-no 0; qvm-firewall $DT list
say "named disposable $N right after creation"
mk $N -C DispVM -t $DT --prop netvm=$FW
qvm-firewall $N list; fwxml $N
say "disposable started with qvm-run --dispvm=$DT"
U=$(unnamed $DT); echo "    $U running"; fwxml $U; probe $U
restart_qubesd
say "after the qubesd restart"
echo "  $N:"; qvm-firewall $N list; echo "  $U:"; qvm-firewall $U list
say "start $N and check what its firewall qube enforces"
startq $N; qdbfw $N; probe $N

say "must keep working: disposable template $D0 with the default rules"
mk $D0 -C AppVM -t $T --prop netvm=$FW --prop template_for_dispvms=True
mk $N0 -C DispVM -t $D0 --prop netvm=$FW
fwxml $D0; fwxml $N0
U0=$(unnamed $D0); echo "    $U0 running"; fwxml $U0; probe $U0
startq $N0; probe $N0
say "must keep working: a disposable's own rule changes are kept"
qvm-firewall $N0 add --before 0 action=drop; qvm-firewall $N0 list; fwxml $N0; probe $N0

say "backup and restore of $N, then a qubesd restart"
BK=/var/tmp/e2e-rcca-bk; PW=/var/tmp/e2e-rcca-bk.pass
rm -rf $BK; mkdir -p $BK; echo rcca-test > $PW
qvm-shutdown --wait -q $N
qvm-backup --yes --no-compress --passphrase-file $PW $BK $N 2>&1 | tail -2; echo "    backup exit ${PIPESTATUS[0]}; firewall.xml in the backup: $(tar tf $BK/qubes-* 2>/dev/null | grep -c firewall.xml || true)"
qvm-remove -f $N >/dev/null; echo "    removed: $(qvm-check $N 2>&1)"
yes | qvm-backup-restore -p $PW $BK/qubes-* 2>&1 | tail -3; echo "    restore exit ${PIPESTATUS[1]}"
fwxml $N; echo "  $N after the restore:"; qvm-firewall $N list
restart_qubesd
echo "  $N after the restore and a qubesd restart:"; qvm-firewall $N list
rm -rf $BK $PW

say "side-effect check: qubesd log since the start of this run, after the temporary rule's end"
while [ $(date +%s) -lt $((XEND + 30)) ]; do sleep 5; done
journalctl -u qubesd --since "$START" --no-pager -o cat | grep -E 'firewall save error|Exception in callback|Traceback' | head -8
echo "    (lines found: $(journalctl -u qubesd --since "$START" --no-pager -o cat | grep -c -E 'firewall save error|Exception in callback|Traceback'))"

say "cleanup of this run's disposables and templates"
for vm in $U $U0; do qvm-kill $vm >/dev/null 2>&1; done; sleep 5
for vm in $N0 $N $D0 $DT $DX; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
qvm-ls --raw-list | grep e2e-rcca | tr '\n' ' '; echo
say "end $LABEL"
