#!/bin/bash
## usage (inside the CI container): ws-modes.sh <tree name>
## Generates the workstation ruleset in each firewall mode with --dry-run and checks it with nft --check.
set -o errexit -o nounset -o pipefail
name="$1"; out="/out/modes-$name"; mkdir -p "$out"
rm -rf /w && cp -a "/trees/$name" /w && cd /w
cp -a usr/bin/whonix_firewall usr/bin/whonix-workstation-firewall /usr/bin/
mkdir -p /usr/libexec/whonix-firewall /etc/whonix_firewall.d /var/lib/whonix-firewall /run/whonix_firewall /usr/share/anon-ws-base-files
cp -a usr/libexec/whonix-firewall/firewall-common /usr/libexec/whonix-firewall/
touch /usr/share/anon-ws-base-files/workstation
for u in clearnet tunnel notunnel systemcheck sdwdate updatesproxycheck; do
  id -- "$u" >/dev/null 2>&1 || adduser --home "/run/$u" --no-create-home --quiet --system --group --shell /bin/false "$u"
done
run_mode() {
  mode="$1"; conf="$2"
  rm -f /etc/whonix_firewall.d/*.conf /var/lib/whonix-firewall/firewall.nft
  rm -rf /run/sdwdate
  printf '%s\n' "$conf" > /etc/whonix_firewall.d/50_test.conf
  whonix-workstation-firewall --dry-run >/dev/null 2>&1
  cp /var/lib/whonix-firewall/firewall.nft "$out/$mode.nft"
  if nft --check --file "$out/$mode.nft"; then echo "$name $mode: nft --check ok"; else echo "$name $mode: nft --check FAILED"; fi
}
run_mode full 'firewall_mode=full'
run_mode allow-udp 'firewall_mode=full
firewall_allow_udp=true'
run_mode timesync 'firewall_mode=timesync-fail-closed'
run_mode ip-list 'firewall_mode=full
outgoing_allow_ip_list="198.51.100.1 203.0.113.5"'
run_mode tunnel 'firewall_mode=full
TUNNEL_FIREWALL_ENABLE=true'
