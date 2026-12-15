#!/bin/bash
# dom0 (bare-metal-lab): advisory 24 run. Usage: run-fw24.sh <label>
L=$1; D6=2001:db8::77
echo "### run $L  $(date -u +%FT%TZ)  host=$(hostname) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "### xen $(xl info | awk '/xen_version/{print $3}')  dom0 kernel $(uname -r)  qubes-core-dom0 $(rpm -q qubes-core-dom0)"
echo '$ qvm-features e2e-b2b-net ipv6'; qvm-features e2e-b2b-net ipv6
for vm in e2e-b2b-net e2e-b2b-fw e2e-b2b-cli; do qvm-start --skip-if-running $vm; done
qvm-run -q --pass-io e2e-b2b-cli 'cat > /tmp/send.py' < /root/e2e/B2B/send.py
echo "### fw template: $(qvm-prefs e2e-b2b-fw template); in fw: $(qvm-run -p e2e-b2b-fw 'rpm -q qubes-core-agent; md5sum /usr/lib/python3.14/site-packages/qubesagent/firewall.py; cat /proc/sys/kernel/random/boot_id' | tr '\n' ' ')"
echo "### cli: $(qvm-run -p e2e-b2b-cli 'ip -6 addr show scope global | grep inet6; ip -6 route show default' | tr '\n' ' ')"
cap() { qvm-run -q -u root e2e-b2b-net "rm -f /tmp/cap.txt /tmp/cap.err; systemd-run -q --collect sh -c 'timeout 8 tcpdump -n -l -v -i any ip6 and host $D6 > /tmp/cap.txt 2>/tmp/cap.err'"
  sleep 2; qvm-run -p -u root e2e-b2b-cli "python3 /tmp/send.py 2 0.5 $D6"; sleep 7
  echo "--- capture in e2e-b2b-net (upstream of e2e-b2b-fw): $1"
  qvm-run -p -u root e2e-b2b-net 'cat /tmp/cap.txt; grep captured /tmp/cap.err'; }
fwset() { qvm-firewall e2e-b2b-cli reset; qvm-firewall e2e-b2b-cli del accept; for r in "$@"; do qvm-firewall e2e-b2b-cli add $r; done; sleep 3
  echo '$ qvm-firewall e2e-b2b-cli list'; qvm-firewall e2e-b2b-cli list
  echo '$ (in e2e-b2b-fw) nft list chain ip6 qubes-firewall <client chain>'
  qvm-run -p -u root e2e-b2b-fw 'nft list table ip6 qubes-firewall | sed -n "/chain qbs-/,/}/p"'; }
echo; echo "## A. blacklist rules: drop proto=udp, drop proto=tcp dstports=80, accept"
echo "##    client sends to $D6: plain UDP + TCP:80, and the same with an 8-byte PadN Destination Options header"
fwset "drop proto=udp" "drop proto=tcp dstports=80" "accept"
echo '$ (in e2e-b2b-cli, as user) python3 -c "...setsockopt(IPPROTO_IPV6, IPV6_DSTOPTS, PadN)"'
qvm-run -p e2e-b2b-cli "python3 -c 'import socket; s=socket.socket(socket.AF_INET6, socket.SOCK_DGRAM); s.setsockopt(socket.IPPROTO_IPV6, socket.IPV6_DSTOPTS, bytes([0,0,1,4,0,0,0,0]))'" 2>&1 | tail -1
echo "##    so the sender below runs as root in e2e-b2b-cli (qvm-run -u root; same as passwordless sudo in a default AppVM)"
cap "A"
echo; echo "## B. regression: whitelist rules: accept proto=tcp dstports=443, drop"
fwset "accept proto=tcp dstports=443" "drop"
cap "B (nothing should pass)"
echo; echo "## C. regression: accept proto=udp dstports=53531, drop (plain and PadN UDP should pass, TCP:80 not)"
fwset "accept proto=udp dstports=53531" "drop"
cap "C"
qvm-firewall e2e-b2b-cli reset >/dev/null
echo "### end $L $(date -u +%FT%TZ)"
