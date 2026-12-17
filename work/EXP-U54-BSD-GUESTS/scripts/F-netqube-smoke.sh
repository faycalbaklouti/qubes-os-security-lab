#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
ON=e2e-u54-onet; CL=e2e-u54-lin; UP=e2e-u54-fw
ALLOWED=<public-ip>
OTHER=<public-ip>
fetch() { qvm-run -p $CL "curl -s -m 8 -o /dev/null -w '%{http_code}\n' --resolve www.openbsd.org:443:$ALLOWED https://www.openbsd.org/; echo \"allowed-address rc=\$?\"; curl -s -k -m 8 -o /dev/null -w '%{http_code}\n' https://$OTHER/; echo \"other-address rc=\$?\"" < /dev/null; }

say "smoke test of the net qube role the template ships (the release says this role is not part of drop 1)"
run cat /proc/sys/kernel/random/boot_id
run date -u
echo "template state: after the update run (35 base patches); no other OpenBSD qube is running"
run qvm-ls --raw-data --fields NAME,STATE openbsd-8 e2e-u54-obsd
run qvm-create --template openbsd-8 --label orange $ON
run qvm-prefs $ON memory 2048
run qvm-prefs $ON qrexec_timeout 900
run qvm-prefs $ON provides_network True
run qvm-prefs $ON netvm $UP
T0=$(date +%s); run qvm-start $ON; echo "start took $(( $(date +%s) - T0 )) s"
qvm-check -q --running $ON || { echo "ABORT: the OpenBSD net qube did not start"; xl list | grep -E "Name|$ON"; qvm-remove -f $ON < /dev/null; echo "F-RESULT abort"; exit 1; }
echo "baseline from the Linux client before it is moved (its net qube is still the Linux one):"; fetch
sleep 20
run qvm-run -p -u root $ON 'grep qubes-xnb-net /var/log/messages | tail -4; sysctl net.inet.ip.forwarding; pgrep -lf qubes-firewall-pf; pfctl -sr | head -30'
run qvm-features $ON qubes-firewall

say "a Linux client behind it, default rules (accept everything)"
run qvm-prefs $CL netvm $ON
qvm-check -q --running $CL || run qvm-start $CL
sleep 15
run qvm-firewall $CL list
fetch
run qvm-run -p -u root $ON 'ifconfig -g qubes_vif 2>/dev/null | head -3; pfctl -a "qubes-vif" -sA; pfctl -a "qubes-firewall" -sA; for a in $(pfctl -a qubes-firewall -sA 2>/dev/null); do echo "-- $a"; pfctl -a "$a" -sr; done; tail -n 5 /var/log/qubes/qubes-firewall.log'

say "restrict the client to one address and port; everything else dropped"
run qvm-firewall $CL reset
run qvm-firewall $CL del --rule-no 0
run qvm-firewall $CL add accept dsthost=$ALLOWED proto=tcp dstports=443-443
run qvm-firewall $CL add drop
run qvm-firewall $CL list
sleep 8
fetch
run qvm-run -p -u root $ON 'for a in $(pfctl -a qubes-firewall -sA 2>/dev/null); do echo "-- $a"; pfctl -a "$a" -sr; done; tail -n 4 /var/log/qubes/qubes-firewall.log'

say "the firewall agent is killed: what the client can reach right after, and after the restart"
run qvm-run -p -u root $ON 'pkill -f qubes-firewall-pf; echo killed'
fetch
sleep 12
fetch
run qvm-run -p -u root $ON 'pgrep -lf qubes-firewall-pf; grep qubes-xnb-net /var/log/messages | tail -3'

say "the uplink of the net qube is taken away and given back"
run qvm-prefs $ON netvm ''
sleep 8
run qvm-prefs $ON netvm $UP
sleep 25
fetch
run qvm-run -p -u root $ON 'ifconfig xnf0 2>&1 | head -4; route -n show -inet | grep default; pfctl -sr | head -12; for a in $(pfctl -a qubes-firewall -sA 2>/dev/null); do echo "-- $a"; pfctl -a "$a" -sr; done; grep -E "qubes-xnb-net|xnf" /var/log/messages | tail -6'

say "put the Linux qube back and remove the OpenBSD net qube"
run qvm-firewall $CL reset
run qvm-prefs $CL netvm $UP
run qvm-shutdown --wait --timeout 120 $ON
run qvm-remove -f $ON
echo "F-RESULT done"
