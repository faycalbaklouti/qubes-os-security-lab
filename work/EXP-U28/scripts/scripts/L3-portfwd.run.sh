set +e
export LC_ALL=C
mkdir -p /root/completion-20261212/EXP-U28/logs; cd /root/completion-20261212/EXP-U28
qvm-run() { timeout ${QTMO:-300} /usr/bin/qvm-run "$@"; }
qvm-start() { timeout 600 /usr/bin/qvm-start "$@"; }
qvm-shutdown() { timeout 300 /usr/bin/qvm-shutdown "$@"; }
ready() { for q in "$@"; do qvm-start --skip-if-running $q; QTMO=400 qvm-run -p $q 'echo "$(hostname) ready, boot_id=$(cat /proc/sys/kernel/random/boot_id), $(free -m | awk "/Mem/{print \$2}") MiB"' < /dev/null || echo "NOT READY: $q"; done; }

exec > >(tee logs/L3-portfwd.log) 2>&1
echo "== L3 firewall.rst 'Port forwarding to a qube from the outside world' $(date -u +%FT%TZ) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
D=e2e-u28-dest
for q in $D untrusted; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange $q; qvm-prefs $q maxmem 0; qvm-prefs $q memory 800; qvm-prefs $q qrexec_timeout 600; done; ready $D untrusted
IPD=$(qvm-prefs $D ip); IPFW=$(qvm-prefs sys-firewall ip); IPU=$(qvm-prefs untrusted ip); echo "qubeDEST=$IPD sys-firewall=$IPFW untrusted=$IPU"
qvm-run -p sys-net 'echo sys-net boot_id=$(cat /proc/sys/kernel/random/boot_id); ip -4 -br a' < /dev/null
echo "-- simulated LAN on interface ens6 in sys-net: peer 192.168.77.10 (allowed /24) and 192.168.78.10 (outside it)"
qvm-run -p -u root sys-net 'ip link add ens6 type veth peer name lanpeer && ip netns add lan && ip link set lanpeer netns lan && ip addr add 192.168.77.1/24 dev ens6 && ip addr add 192.168.78.1/24 dev ens6 && ip link set ens6 up && ip netns exec lan ip addr add 192.168.77.10/24 dev lanpeer && ip netns exec lan ip addr add 192.168.78.10/24 dev lanpeer && ip netns exec lan ip link set lanpeer up && ip netns exec lan ip link set lo up && ip netns exec lan ip route add default via 192.168.77.1 && echo LAN_READY' < /dev/null
qvm-run -u root $D 'mkdir -p /srv/w && echo "DEST-443 web service in $(hostname)" > /srv/w/index.html; (setsid python3 -m http.server 443 --directory /srv/w >/tmp/w.log 2>&1 &)' < /dev/null
sleep 2
probe() {
  for src in 192.168.77.10 192.168.78.10; do
    r=$(qvm-run -p -u root sys-net "ip netns exec lan curl -sS -m 6 --interface $src http://192.168.77.1:443/ 2>&1 | head -1" < /dev/null)
    printf '   LAN %-14s -> sys-net 192.168.77.1:443 : %s\n' "$src" "$r"
  done
  r=$(qvm-run -p untrusted "curl -sS -m 6 http://$IPD:443/ 2>&1 | head -1" < /dev/null); printf '   %-18s -> qubeDEST %s:443 : %s\n' "untrusted" "$IPD" "$r"
  r=$(qvm-run -p untrusted "curl -sS -m 6 http://$IPFW:443/ 2>&1 | head -1" < /dev/null); printf '   %-18s -> sys-firewall %s:443 : %s\n' "untrusted" "$IPFW" "$r"
}
echo; echo "######## BEFORE (no rules)"; probe
echo; echo "######## page step 2 in sys-net (x.y -> 77, x.n -> 1, 10.137.1.z -> $IPFW)"
qvm-run -p -u root sys-net "nft add chain qubes custom-dnat-qubeDEST '{ type nat hook prerouting priority filter +1 ; policy accept; }' && nft add rule qubes custom-dnat-qubeDEST iifname ens6 ip saddr 192.168.77.0/24 tcp dport 443 ct state new,established,related counter dnat $IPFW && nft add rule qubes custom-forward iifname ens6 ip saddr 192.168.77.0/24 ip daddr $IPFW tcp dport 443 ct state new,established,related counter accept && echo SYSNET_RULES_OK" < /dev/null
echo "######## page step 3 in sys-firewall"
qvm-run -p -u root sys-firewall "nft add chain qubes custom-dnat-qubeDEST '{ type nat hook prerouting priority filter +1 ; policy accept; }' && nft add rule qubes custom-dnat-qubeDEST iifgroup 1 ip saddr 192.168.77.0/24 tcp dport 443 ct state new,established,related counter dnat $IPD && nft add rule qubes custom-forward iifgroup 1 ip saddr 192.168.77.0/24 ip daddr $IPD tcp dport 443 ct state new,established,related counter accept && echo SYSFW_RULES_OK" < /dev/null
echo "######## page step 4 in qubeDEST"
qvm-run -p -u root $D "nft add rule qubes custom-input tcp dport 443 ip daddr $IPD ct state new,established,related counter accept && echo DEST_RULE_OK" < /dev/null
echo; echo "######## AFTER the page's rules"; probe
qvm-run -p -u root sys-net 'nft list chain ip qubes custom-forward; nft list chain ip qubes custom-dnat-qubeDEST' < /dev/null
echo; echo "######## page's persistent sys-firewall variant (DNAT rule without the source restriction)"
qvm-run -p -u root sys-firewall "nft flush chain ip qubes custom-dnat-qubeDEST && nft add rule qubes custom-dnat-qubeDEST iifgroup 1 tcp dport 443 ct state new,established,related counter dnat $IPD && echo VARIANT_OK" < /dev/null
probe
echo; echo "######## UNDO (chains deleted / flushed in all three qubes)"
qvm-run -p -u root sys-net 'nft delete chain ip qubes custom-dnat-qubeDEST; nft flush chain ip qubes custom-forward; echo undone' < /dev/null
qvm-run -p -u root sys-firewall 'nft delete chain ip qubes custom-dnat-qubeDEST; nft flush chain ip qubes custom-forward; echo undone' < /dev/null
qvm-run -p -u root $D 'nft flush chain ip qubes custom-input; echo undone' < /dev/null
probe
qvm-run -p -u root sys-net 'ip netns del lan; ip link del ens6 2>/dev/null; echo LAN_REMOVED' < /dev/null

echo '[[SCRIPT-END L3-portfwd]]'
