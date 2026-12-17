#!/bin/bash
# EXP-U28-ver finding 05 (QubesOS/qubes-issues#8892): what a qube limited in Settings > Firewall rules can still send.
# Rules are written by the Settings dialog's own model code (fw_tab_apply.py); packets are captured on sys-net's uplink.
set -u
. /root/u28v/lib.sh
Q=e2e-u28v-fw
ALLOWED=example.com
echo "== F05 dom0 hostname=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-manager qubes-core-dom0 python3-qubesadmin
echo "--- the note the Firewall rules tab itself shows (ui_settingsdlg.py):"
grep -h -o 'NOTE:  To block all network access.*qvm-firewall' /usr/lib/python3*/site-packages/qubesmanager/ui_settingsdlg.py | sed -e 's/\\//g'
echo "--- what the tab adds when connections are limited (firewall.py, write_firewall_conf):"
grep -n -A20 'def write_firewall_conf' /usr/lib/python3*/site-packages/qubesmanager/firewall.py | grep -E "specialtarget|proto=|action='drop'|action='accept'\)\)" | sed -e 's/^/    /'

qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label yellow --prop memory=1000 --prop maxmem=0 --prop qrexec_timeout=1500 $Q
qvm-prefs $Q netvm sys-firewall
qvm-firewall $Q reset
ready $Q || { echo "ABORT: $Q not ready"; exit 3; }
for f in dnsq.py; do timeout 300 qvm-run -p --no-gui $Q "cat > /tmp/$f" < /root/u28v/$f; done
timeout 300 qvm-run -p --no-gui $Q 'rpm -q qubes-core-agent; ip -4 -o addr show eth0 | cut -c1-70; grep nameserver /etc/resolv.conf' </dev/null 2>&1
timeout 300 qvm-run -p --no-gui -u root sys-net 'command -v tcpdump; ip -4 -o addr show eth0 | cut -c1-70' </dev/null 2>&1

probe() {
  local label=$1 tag=$RANDOM
  local n1=u28v-a$tag.example.org n2=u28v-b$tag.example.org
  timeout 300 qvm-run -p --no-gui -u root sys-net "pkill tcpdump; rm -f /tmp/u28v-cap.txt; (setsid timeout 300 tcpdump -n -l -i eth0 'icmp or port 53' </dev/null >/tmp/u28v-cap.txt 2>&1 &); sleep 3" </dev/null >/dev/null 2>&1
  local ip; ip=$(timeout 300 qvm-run -p --no-gui sys-firewall "getent ahostsv4 $ALLOWED | awk 'NR==1{print \$1}'" </dev/null 2>/dev/null)
  echo "--- [$label] in the qube (the firewall qube resolved $ALLOWED to $ip):"
  timeout 600 qvm-run -p --no-gui $Q "
    curl -s -o /dev/null -m 15 --resolve $ALLOWED:443:$ip -w 'https://$ALLOWED/ (the allowed address)   -> HTTP %{http_code}\n' https://$ALLOWED/
    curl -s -o /dev/null -m 10 -w 'https://www.fsf.org/ (not in the list)        -> HTTP %{http_code}\n' https://www.fsf.org/
    getent hosts $n1 >/dev/null 2>&1; echo \"lookup of $n1 through the qube's resolver   -> exit \$?\"
    python3 /tmp/dnsq.py <public-ip> $n2
    ping -c 2 -W 2 192.0.2.77 >/dev/null 2>&1; echo \"ping -c 2 192.0.2.77                              -> exit \$?\"
  " </dev/null 2>&1
  sleep 4
  echo "--- [$label] seen leaving sys-net on its uplink (tcpdump -n -i eth0 'icmp or port 53'):"
  timeout 300 qvm-run -p --no-gui -u root sys-net "pkill tcpdump; sleep 1; grep -E 'ICMP echo request|$n1|$n2' /tmp/u28v-cap.txt | grep -v -E 'AAAA\?' | cut -c1-150 | sed -e 's/^/    /'; echo \"    [\$(grep -c -E 'A\? $n1' /tmp/u28v-cap.txt) query packet(s) for $n1, \$(grep -c -E '$n2' /tmp/u28v-cap.txt) for $n2, \$(grep -c 'ICMP echo request' /tmp/u28v-cap.txt) ICMP echo request(s)]\"" </dev/null 2>&1
}

hdr "0. control: default rules (allow all)"
qvm-firewall $Q list
probe "allow all"

hdr "1. Settings > Firewall rules: 'Limit outgoing connections to ...' with one address, $ALLOWED (as in issue 8892)"
python3 /root/u28v/fw_tab_apply.py $Q $ALLOWED
qvm-firewall $Q list
sleep 8
probe "limited in the Settings tab"

hdr "2. the two extra rules removed with qvm-firewall"
qvm-firewall $Q del accept specialtarget=dns; echo "[del dns rc=$?]"
qvm-firewall $Q del accept proto=icmp; echo "[del icmp rc=$?]"
qvm-firewall $Q list
sleep 8
probe "DNS and ICMP rules removed"
echo "--- what the Settings tab's model says about the edited rule set (the page: 'Firewall has been modified manually'):"
python3 - <<'PY'
import qubesadmin
from PyQt6 import QtCore
import qubesmanager.firewall as m
app = QtCore.QCoreApplication([])
try:
    m.QubesFirewallRulesModel().set_vm(qubesadmin.Qubes().domains['e2e-u28v-fw'])
    print('    model loads the rules without complaint')
except m.FirewallModifiedOutsideError as e:
    print('    FirewallModifiedOutsideError:', e)
PY

hdr "3. rules put back the way the Settings tab writes them (extra rules present again)"
qvm-firewall $Q reset; python3 /root/u28v/fw_tab_apply.py $Q $ALLOWED; qvm-firewall $Q list
sleep 8
probe "limited in the Settings tab, again"

hdr "cleanup"
qvm-shutdown --wait --timeout 120 $Q; qvm-remove -f $Q; echo "[removed rc=$?]"
echo "[[F05-END $(date -u +%FT%TZ)]]"
