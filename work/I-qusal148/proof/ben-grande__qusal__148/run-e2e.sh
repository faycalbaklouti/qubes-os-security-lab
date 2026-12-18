#!/bin/bash
# End-to-end check of ben-grande/qusal#148 on a Qubes OS 4.3.2 dom0.
# Compares qusal main (ec65bd82) with the PR head (5d329b7a) using the real
# files from both trees, on throwaway qubes e2e-I-* that are removed at the end.
#   A. qvm-wireguard: firewall rules dom0 writes for various Endpoint lines
#   B. sys-audio admin.Events policy: which audiovm events reach the audio qube
#   C. 50-sys-wireguard-var without DNS=: rules loaded in a real netvm qube
# Usage: run-e2e.sh <dir with main/ and pr/ trees>
set -u
T=${1:?tree dir}
POL=/etc/qubes/policy.d/29-e2e-i.policy
QUBES="e2e-I-wg e2e-I-aud e2e-I-cli e2e-I-net"
TPL=fedora-44-xfce

cleanup() {
  rm -f "$POL"
  for q in $QUBES; do qvm-shutdown --wait --timeout 60 "$q" >/dev/null 2>&1; done
  for q in $QUBES; do qvm-remove -q -f "$q" >/dev/null 2>&1; done
  echo
  echo "## cleanup: policy file present: $(test -e "$POL" && echo yes || echo no);" \
    "e2e-I qubes left: $(qvm-ls --raw-list | grep -c '^e2e-I-')"
}
trap cleanup EXIT INT TERM
run() { echo "\$ $*"; "$@"; }
mk() { # name [extra prefs...]
  qvm-create -q --class AppVM --template "$TPL" --label red "$1" || exit 1
  qvm-prefs "$1" memory 400; qvm-prefs "$1" maxmem 800; qvm-prefs "$1" netvm ''
}

echo "## environment"
date -u
rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 xen
xl info | grep -E '^(xen_version|free_memory)'
echo "KSM run=$(cat /sys/kernel/mm/ksm/run)"
sha256sum "$T"/main/salt/sys-wireguard/files/admin/bin/qvm-wireguard \
  "$T"/pr/salt/sys-wireguard/files/admin/bin/qvm-wireguard \
  "$T"/main/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var \
  "$T"/pr/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var \
  "$T"/main/salt/sys-audio/files/admin/policy/default.policy \
  "$T"/pr/salt/sys-audio/files/admin/policy/default.policy

########################################################################
echo; echo "# A. qvm-wireguard"
mk e2e-I-wg
run qvm-start e2e-I-wg || exit 1
qvm-run -q -u root --no-gui e2e-I-wg 'mkdir -p /etc/wireguard'
for ep in "vpn.example.com:51820" "Endpoint=198.51.100.7:51820" "[2001:db8::1]:51820" "0.0.0.0/0:1-65535"; do
  case "$ep" in
    Endpoint=*) line="$ep";;
    *) line="Endpoint = $ep";;
  esac
  qvm-run -q --no-gui e2e-I-wg "printf '[Interface]\nPrivateKey = x\nAddress = 10.64.0.2/32\n\n[Peer]\nPublicKey = y\nAllowedIPs = 0.0.0.0/0\n$line\n' > /home/user/wireguard.conf"
  for v in main pr; do
    qvm-firewall e2e-I-wg reset >/dev/null
    echo; echo "## A: '$line' with qvm-wireguard from $v"
    echo "\$ qvm-wireguard e2e-I-wg"
    timeout 300 sh "$T/$v/salt/sys-wireguard/files/admin/bin/qvm-wireguard" e2e-I-wg > /tmp/e2e-I-out 2>&1
    rc=$?
    # The last step restarts wg-quick, which this test qube doesn't have.
    grep -v -E 'wg-quick|network-hooks|Job for|systemctl status|journalctl -xeu' /tmp/e2e-I-out
    echo "exit status: $rc (non-zero after the firewall step only means wg-quick is missing)"
    qvm-check -q --paused e2e-I-wg 2>/dev/null && { echo "(qube left paused)"; qvm-unpause e2e-I-wg; }
    echo "\$ qvm-firewall e2e-I-wg list"
    qvm-firewall e2e-I-wg list
  done
done
rm -f /tmp/e2e-I-out
qvm-shutdown --wait --timeout 60 e2e-I-wg; qvm-remove -q -f e2e-I-wg

########################################################################
echo; echo "# B. sys-audio admin.Events policy (audiovm = e2e-I-aud)"
mk e2e-I-aud
mk e2e-I-cli
qvm-tags e2e-I-aud add audiovm
qvm-tags e2e-I-cli add audiovm-e2e-I-aud
cat > /tmp/e2e-I-listen.py <<'PY'
import socket, sys, time
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect("/var/run/qubesd.sock")
s.sendall(b"admin.Events e2e-I-aud name dom0\0")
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
    if "e2e-I-cli" in f[:3] and "audiovm" in " ".join(f):
        print("  event:", " ".join(f[1:]))
PY
for v in main pr; do
  echo; echo "## B: policy from $v"
  # Render the real policy file for audiovm e2e-I-aud and keep only its
  # admin.Events rules, so no other qube on this host is affected.
  sed -e '/^{%.*%}$/d' -e 's/{{ audiovm }}/e2e-I-aud/g' \
    "$T/$v/salt/sys-audio/files/admin/policy/default.policy" \
    | grep -E '^admin\.Events ' > /tmp/e2e-I.policy
  echo "\$ qubes-policy-lint (full rendered file)"
  sed -e '/^{%.*%}$/d' -e 's/{{ audiovm }}/e2e-I-aud/g' \
    "$T/$v/salt/sys-audio/files/admin/policy/default.policy" > /tmp/e2e-I-full.policy
  qubes-policy-lint /tmp/e2e-I-full.policy && echo "lint: OK"
  echo "\$ cat $POL"
  cat /tmp/e2e-I.policy
  qubes-policy-lint /tmp/e2e-I.policy || { echo "lint failed, skipping"; continue; }
  cp /tmp/e2e-I.policy "$POL"; sleep 3
  since=$(date '+%Y-%m-%d %H:%M:%S')
  python3 /tmp/e2e-I-listen.py 14 > /tmp/e2e-I-ev 2>&1 & lp=$!
  sleep 3
  echo "\$ qvm-prefs e2e-I-cli audiovm e2e-I-aud   # qube joins the audio qube"
  qvm-prefs e2e-I-cli audiovm e2e-I-aud; sleep 2
  echo "\$ qvm-prefs e2e-I-cli audiovm dom0        # qube leaves the audio qube"
  qvm-prefs e2e-I-cli audiovm dom0; sleep 2
  echo "\$ qvm-prefs -D e2e-I-cli audiovm"
  qvm-prefs -D e2e-I-cli audiovm
  wait $lp
  echo "events delivered to e2e-I-aud about e2e-I-cli:"
  cat /tmp/e2e-I-ev; test -s /tmp/e2e-I-ev || echo "  (none)"
  echo "dom0 journal lines since $since mentioning e2e-I / denied / error / traceback:"
  journalctl -q --since "$since" -o short-iso | grep -i -E 'e2e-I|denied|error|traceback' | grep -v -E 'pam_|sudo' | head -20
  echo "(end of journal lines)"
  rm -f "$POL"
done
rm -f /tmp/e2e-I.policy /tmp/e2e-I-full.policy /tmp/e2e-I-ev /tmp/e2e-I-listen.py
qvm-remove -q -f e2e-I-cli e2e-I-aud

########################################################################
echo; echo "# C. 50-sys-wireguard-var without DNS=, applied by 60-sys-wireguard-nat, in a netvm qube"
mk e2e-I-net; qvm-prefs e2e-I-net provides_network True
mk e2e-I-cli; qvm-prefs e2e-I-cli netvm e2e-I-net
run qvm-start e2e-I-net || exit 1
run qvm-start e2e-I-cli || exit 1
netip=$(qvm-prefs e2e-I-cli visible_gateway)
# Stand-in for the tunnel: a dummy uplink with a default route, so forwarded
# packets that are not dropped are counted as TX on dummy0.
qvm-run -q -u root --no-gui e2e-I-net 'ip link add dummy0 type dummy && ip addr add 192.0.2.254/24 dev dummy0 && ip link set dummy0 up && ip neigh replace 192.0.2.1 lladdr 02:00:00:00:00:01 dev dummy0 nud permanent && ip route replace default via 192.0.2.1 dev dummy0; mkdir -p /etc/wireguard; printf "[Interface]\nPrivateKey = x\nAddress = 10.64.0.2/32\n" > /etc/wireguard/wireguard.conf'
qvm-run -q -u root --no-gui --pass-io e2e-I-net 'cat > /tmp/60-nat' < "$T/pr/salt/sys-wireguard/files/server/qubes-firewall.d/60-sys-wireguard-nat"
tx() { qvm-run -u root --no-gui -p e2e-I-net 'cat /sys/class/net/dummy0/statistics/tx_packets'; }
for v in main pr; do
  echo; echo "## C: 50-sys-wireguard-var from $v (wireguard.conf has no DNS=)"
  qvm-run -q -u root --no-gui e2e-I-net 'nft delete chain ip qubes custom-dnat 2>/dev/null; nft delete chain ip6 qubes custom-dnat 2>/dev/null; nft flush chain ip qubes custom-forward; nft flush chain ip6 qubes custom-forward; true'
  qvm-run -q -u root --no-gui --pass-io e2e-I-net 'cat > /tmp/50-var' < "$T/$v/salt/sys-wireguard/files/server/qubes-firewall.d/50-sys-wireguard-var"
  echo "\$ sh 50-sys-wireguard-var && nft -f 60-sys-wireguard-nat"
  qvm-run -u root --no-gui -p e2e-I-net 'sh /tmp/50-var && cat /var/run/wireguard/dnat.nft && nft -f /tmp/60-nat && echo "nft -f 60-sys-wireguard-nat: OK"; nft list chain ip qubes custom-dnat; nft list chain ip qubes custom-forward'
  echo "\$ (in e2e-I-cli) ping -c 2 -W 2 $netip"
  qvm-run -u root --no-gui -p e2e-I-cli "ping -c 2 -W 2 $netip 2>&1 | grep -E 'packets transmitted'"
  t0=$(tx)
  echo "\$ (in e2e-I-cli) 3x TCP connect to 192.0.2.1:443 (normal traffic leaving through the uplink)"
  qvm-run -q -u root --no-gui -p e2e-I-cli 'for i in 1 2 3; do timeout 1 bash -c "echo > /dev/tcp/192.0.2.1/443" 2>/dev/null; done; true'
  t1=$(tx)
  echo "\$ (in e2e-I-cli) 3x UDP DNS query to 192.0.2.1:53"
  qvm-run -q -u root --no-gui -p e2e-I-cli 'for i in 1 2 3; do echo q > /dev/udp/192.0.2.1/53; sleep 0.3; done; true'
  t2=$(tx)
  echo "packets leaving e2e-I-net through dummy0: TCP/443: $((t1 - t0)), UDP/53: $((t2 - t1))"
done
