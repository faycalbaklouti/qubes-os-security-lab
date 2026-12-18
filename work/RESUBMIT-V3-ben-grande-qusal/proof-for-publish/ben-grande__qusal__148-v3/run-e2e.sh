#!/bin/bash
# End-to-end check of ben-grande/qusal#148 on a Qubes OS 4.3.2 dom0, using the
# real files of each tree on throwaway qubes e2e-q148-* that are removed at the
# end. Trees: main, head (old PR head), new (this branch), revA/revB/revC (this
# branch with only the Endpoint, audiovm or DNS commit reverted).
#   A. qvm-wireguard: the firewall rules dom0 writes for each Endpoint line
#   B. sys-audio admin.Events policy: which audiovm events reach the audio qube
#   C. 50-sys-wireguard-var without and then with DNS= in a real net qube
# Usage: run-e2e.sh <dir with the trees>
set -u
T=${1:?tree dir}
P=e2e-q148
POL=/etc/qubes/policy.d/29-e2e-q148.policy
QUBES="$P-wg $P-aud $P-cli $P-oth $P-net"
TPL=fedora-44-xfce

cleanup() {
  rm -f "$POL" /tmp/$P-*
  for q in $QUBES; do qvm-shutdown --wait --timeout 60 "$q" >/dev/null 2>&1; done
  for q in $QUBES; do qvm-remove -q -f "$q" >/dev/null 2>&1; done
  echo
  echo "## cleanup: policy file present: $(test -e "$POL" && echo yes || echo no);" \
    "$P qubes left: $(qvm-ls --raw-list | grep -c "^$P-")"
}
trap cleanup EXIT INT TERM
run() { echo "\$ $*"; "$@"; }
mk() {
  qvm-create -q --class AppVM --template "$TPL" --label red "$1" || exit 1
  qvm-prefs "$1" memory 400; qvm-prefs "$1" maxmem 800; qvm-prefs "$1" netvm ''
}

echo "## environment"
date -u
rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 xen
xl info | grep -E '^(xen_version|free_memory)'
echo "KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "boot_id $(cat /proc/sys/kernel/random/boot_id)"
for a in main head new revA revB revC; do
  echo "$a $(cat "$T/$a/REV") tree $(cat "$T/$a/TREE" 2>/dev/null)"
done

########################################################################
echo; echo "# A. qvm-wireguard"
mk $P-wg
run qvm-start $P-wg || exit 1
qvm-run -q -u root --no-gui $P-wg 'mkdir -p /etc/wireguard'
for line in "Endpoint = vpn.example.com:51820" "Endpoint=198.51.100.7:51820" \
  "Endpoint = [2001:db8::1]:51820" "Endpoint = 0.0.0.0/0:1-65535"; do
  qvm-run -q --no-gui $P-wg "printf '[Interface]\nPrivateKey = x\nAddress = 10.64.0.2/32\n\n[Peer]\nPublicKey = y\nAllowedIPs = 0.0.0.0/0\n$line\n' > /home/user/wireguard.conf"
  for v in main head new revA; do
    qvm-firewall $P-wg reset >/dev/null
    echo; echo "## A: '$line' with qvm-wireguard from $v"
    echo "\$ qvm-wireguard $P-wg"
    timeout 300 sh "$T/$v/salt/sys-wireguard/files/admin/bin/qvm-wireguard" $P-wg > /tmp/$P-out 2>&1
    rc=$?
    # The script's last step restarts wg-quick, which the test qube lacks.
    grep -v -E 'wg-quick|network-hooks|Job for|systemctl status|journalctl -xeu' /tmp/$P-out
    echo "exit status: $rc (127 after the firewall step only means wg-quick is missing)"
    qvm-check -q --paused $P-wg 2>/dev/null && { echo "(qube left paused)"; qvm-unpause $P-wg; }
    echo "\$ qvm-firewall $P-wg list"
    qvm-firewall $P-wg list
  done
done
# A WireGuard qube that answers with several lines: an awk in the qube's
# /usr/local/bin (first in root's PATH) prints two lines whatever it is asked.
qvm-run -q -u root --no-gui $P-wg "printf '#!/bin/sh\nprintf \"198.51.100.7\\\\n0.0.0.0/0:51820\\\\n\"\n' > /usr/local/bin/awk && chmod 755 /usr/local/bin/awk"
echo; echo "## A: the qube answers with two lines:"
qvm-run -u root --no-gui -p $P-wg 'awk x /dev/null' | sed 's/^/    /'
for v in main head new revA; do
  qvm-firewall $P-wg reset >/dev/null
  echo; echo "## A: two-line answer with qvm-wireguard from $v"
  echo "\$ qvm-wireguard $P-wg"
  timeout 300 sh "$T/$v/salt/sys-wireguard/files/admin/bin/qvm-wireguard" $P-wg > /tmp/$P-out 2>&1
  rc=$?
  grep -v -E 'wg-quick|network-hooks|Job for|systemctl status|journalctl -xeu' /tmp/$P-out
  echo "exit status: $rc (127 after the firewall step only means wg-quick is missing)"
  qvm-check -q --paused $P-wg 2>/dev/null && { echo "(qube left paused)"; qvm-unpause $P-wg; }
  echo "\$ qvm-firewall $P-wg list"
  qvm-firewall $P-wg list
done
qvm-shutdown --wait --timeout 60 $P-wg; qvm-remove -q -f $P-wg

########################################################################
echo; echo "# B. sys-audio admin.Events policy (audiovm = $P-aud)"
mk $P-aud; mk $P-cli; mk $P-oth
qvm-tags $P-aud add audiovm
cat > /tmp/$P-listen.py <<PY
import socket, sys, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect("/var/run/qubesd.sock")
s.sendall(b"admin.Events $P-aud name dom0\0")
s.shutdown(socket.SHUT_WR)
s.settimeout(1)
buf, end = b"", time.time() + float(sys.argv[1])
while time.time() < end:
    try:
        d = s.recv(65536)
    except socket.timeout:
        continue
    if not d:
        break
    buf += d
for rec in buf.split(b"\0\0"):
    f = [x.decode(errors="replace") for x in rec.split(b"\0") if x]
    if any(q in f[:3] for q in ("$P-cli", "$P-oth")) and "audiovm" in " ".join(f):
        print("  event:", " ".join(f[1:]))
PY
for v in main new revB; do
  echo; echo "## B: policy from $v"
  sed -e '/^{%.*%}$/d' -e "s/{{ audiovm }}/$P-aud/g" \
    "$T/$v/salt/sys-audio/files/admin/policy/default.policy" > /tmp/$P-full.policy
  echo "\$ qubes-policy-lint (whole rendered file)"
  qubes-policy-lint /tmp/$P-full.policy && echo "lint: OK"
  # Install only the admin.Events rules, so no other qube on this host is affected.
  grep -E '^admin\.Events ' /tmp/$P-full.policy > /tmp/$P.policy
  qubes-policy-lint /tmp/$P.policy || { echo "lint failed, skipping"; continue; }
  echo "\$ grep property $POL"
  grep property /tmp/$P.policy || echo "(no audiovm property rules)"
  cp /tmp/$P.policy "$POL"; sleep 3
  qvm-prefs $P-cli audiovm dom0; qvm-prefs $P-oth audiovm dom0
  since=$(date '+%Y-%m-%d %H:%M:%S')
  python3 /tmp/$P-listen.py 24 > /tmp/$P-ev 2>&1 & lp=$!
  sleep 3
  run qvm-prefs $P-cli audiovm $P-aud; sleep 2
  run qvm-prefs -D $P-cli audiovm; sleep 2
  run qvm-prefs $P-cli audiovm $P-aud; sleep 2
  run qvm-prefs $P-cli audiovm dom0; sleep 2
  echo "\$ qvm-prefs $P-oth audiovm $P-cli   # a qube never assigned to $P-aud"
  qvm-prefs $P-oth audiovm $P-cli; qvm-prefs $P-oth audiovm dom0; sleep 2
  wait $lp
  echo "events delivered to $P-aud about $P-cli / $P-oth:"
  cat /tmp/$P-ev; test -s /tmp/$P-ev || echo "  (none)"
  echo "dom0 journal lines since $since mentioning $P / denied / traceback:"
  journalctl -q --since "$since" -o short-iso | grep -i -E "$P|denied|traceback" | grep -v -E 'pam_|sudo' | head -20
  echo "(end of journal lines)"
  rm -f "$POL"
done
qvm-remove -q -f $P-cli $P-oth $P-aud

########################################################################
echo; echo "# C. 50-sys-wireguard-var in a net qube, without and then with DNS="
mk $P-net; qvm-prefs $P-net provides_network True
mk $P-cli; qvm-prefs $P-cli netvm $P-net
run qvm-start $P-net || exit 1
run qvm-start $P-cli || exit 1
netip=$(qvm-prefs $P-cli visible_gateway)
# A dummy uplink with a default route stands in for the tunnel. Counters in
# a separate table count client packets forwarded to it, after all of the
# qubes table's chains, so the net qube's own packets are not counted.
qvm-run -q -u root --no-gui $P-net 'ip link add dummy0 type dummy && ip addr add 192.0.2.254/24 dev dummy0 && ip link set dummy0 up && ip neigh replace 192.0.2.1 lladdr 02:00:00:00:00:01 dev dummy0 nud permanent && ip route replace default via 192.0.2.1 dev dummy0; mkdir -p /etc/wireguard /var/run/wireguard
nft add table ip e2e
nft add chain ip e2e post "{ type filter hook postrouting priority 300; }"
for m in "tcp dport 443" "udp dport 53" "tcp dport 53"; do nft add rule ip e2e post iifname "vif*" oifname dummy0 $m counter; done'
fwd() {
  qvm-run -u root --no-gui -p $P-net 'nft list chain ip e2e post' |
    sed -n -E 's/.*(tcp|udp) dport ([0-9]+) counter packets ([0-9]+).*/\1\/\2 \3/p'
}
traffic() {
  before=$(fwd)
  qvm-run -q -u root --no-gui -p $P-cli 'for i in 1 2 3; do timeout 1 bash -c "echo > /dev/tcp/192.0.2.1/443"; echo q > /dev/udp/192.0.2.1/53; timeout 1 bash -c "echo > /dev/tcp/192.0.2.1/53"; done; sleep 1; true' >/dev/null 2>&1
  echo "  client packets forwarded to the uplink (3 connection attempts each):"
  printf '%s\n%s\n' "$before" "$(fwd)" |
    awk '{ if ($1 in b) printf "    %s: %d\n", $1, $2 - b[$1]; else b[$1] = $2 }'
}
counts() {
  qvm-run -u root --no-gui -p $P-net 'printf "  rules: custom-dnat ip/ip6 %s/%s, custom-forward port 53 ip/ip6 %s/%s\n" $(nft list chain ip qubes custom-dnat | grep -c -E "drop|dnat to") $(nft list chain ip6 qubes custom-dnat | grep -c -E "drop|dnat to") $(nft list chain ip qubes custom-forward | grep -c "dport 53") $(nft list chain ip6 qubes custom-forward | grep -c "dport 53")'
}
hook() { qvm-run -u root --no-gui -p $P-net 'sh /tmp/50 && nft -f /tmp/60'; }
qvm-run -q -u root --no-gui --pass-io $P-net 'cat > /tmp/55' < "$T/new/salt/sys-wireguard/files/server/qubes-firewall.d/55-sys-wireguard-tunnel"
qvm-run -q -u root --no-gui --pass-io $P-net 'cat > /tmp/60' < "$T/new/salt/sys-wireguard/files/server/qubes-firewall.d/60-sys-wireguard-nat"
for v in main head new revC; do
  echo; echo "## C: 50-sys-wireguard-var from $v"
  qvm-run -q -u root --no-gui $P-net 'for f in ip ip6; do nft delete chain $f qubes custom-dnat; nft flush chain $f qubes custom-forward; nft flush chain $f qubes custom-input; nft flush chain $f qubes output; done 2>/dev/null; printf "[Interface]\nPrivateKey = x\nAddress = 10.64.0.2/32\n" > /etc/wireguard/wireguard.conf; true'
  qvm-run -q -u root --no-gui --pass-io $P-net 'cat > /tmp/50' < "$T/$v/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var"
  echo "no DNS=, network hook (50, 60) run twice:"
  hook; hook; counts
  echo "  ping -c 2 $netip: $(qvm-run -u root --no-gui -p $P-cli "ping -c 2 -W 2 $netip" 2>&1 | grep -o '[0-9]* received')"
  traffic
  echo "no DNS=, full reload (50, 55, 60):"
  qvm-run -u root --no-gui -p $P-net 'sh /tmp/50 && nft -f /tmp/55 && nft -f /tmp/60'; counts
  traffic
  echo "DNS = 198.51.100.53 added, network hook (50, 60):"
  qvm-run -q -u root --no-gui $P-net 'echo "DNS = 198.51.100.53" >> /etc/wireguard/wireguard.conf'
  hook; counts
  traffic
done
