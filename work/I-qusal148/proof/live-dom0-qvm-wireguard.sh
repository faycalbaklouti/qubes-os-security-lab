#!/bin/bash
# Lane I end-to-end: run upstream main and PR qvm-wireguard in the lab dom0
# against a throwaway qube whose wireguard.conf has a given Endpoint, and show
# the resulting qvm-firewall rules.
set -u
Q=lanei-wg
W=/tmp/lanei-wg
cleanup() {
  qvm-shutdown --wait --timeout 60 "$Q" >/dev/null 2>&1
  qvm-remove -q -f "$Q" >/dev/null 2>&1
  rm -rf "$W"
  echo "cleanup: qubes left: $(qvm-ls --raw-list | grep -c "^$Q\$")"
}
trap cleanup EXIT INT TERM
mkdir -p "$W"
echo "__MAIN_B64__" | base64 -d > "$W/qvm-wireguard.main"
echo "__NEW_B64__" | base64 -d > "$W/qvm-wireguard.new"
chmod +x "$W"/qvm-wireguard.*
sha256sum "$W"/qvm-wireguard.*
rpm -q qubes-core-dom0 qubes-core-admin-client
qvm-remove -q -f "$Q" >/dev/null 2>&1
qvm-create -q --class AppVM --label red "$Q" || exit 1
qvm-prefs "$Q" netvm ''
qvm-prefs "$Q" qrexec_timeout 600
timeout 700 qvm-start -q "$Q" || { echo "start failed"; exit 1; }
timeout 300 qvm-run -q -u root --no-gui "$Q" 'mkdir -p /etc/wireguard' || { echo 'qvm-run failed'; exit 1; }

for ep in "vpn.example.com:51820" "0.0.0.0/0:1-65535" "[<public-ip>]:51820"; do
  timeout 180 qvm-run -q --no-gui "$Q" "printf '[Interface]\nPrivateKey = x\n\n[Peer]\nPublicKey = y\nEndpoint = $ep\n' > /home/user/wireguard.conf"
  for v in main new; do
    qvm-firewall "$Q" reset >/dev/null
    echo "===== Endpoint = $ep, qvm-wireguard $v"
    timeout 300 "$W/qvm-wireguard.$v" "$Q" 2>&1 | grep -v -i 'wg-quick\|network-hooks\|systemctl\|No such file' | tail -n 8
    echo "rc=${PIPESTATUS[0]}  state=$(qvm-ls --raw-data -O STATE "$Q" | tail -1)"
    qvm-check -q --paused "$Q" 2>/dev/null && { echo "(qube left paused; unpausing)"; qvm-unpause "$Q"; }
    echo "-- qvm-firewall $Q list:"
    qvm-firewall "$Q" list
  done
done
