#!/bin/bash
# Topology: ws (Whonix-Workstation 18) -> gw (Whonix-Gateway 18) -> up (Fedora 44, captures gw's uplink) -> sys-firewall
set -euo pipefail
L=/root/e2e/exp-u59-ver
mkdir -p "$L/logs"
UP=e2e-exp-u59-ver-up
GW=e2e-exp-u59-ver-gw
WS=e2e-exp-u59-ver-ws
echo "$(date -u +%FT%TZ) EXP-U59-ver START throwaway Whonix 18 verification qubes ($UP/$GW/$WS) on aws4-lab-dom0, no dom0 package change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

qvm-create -t fedora-44-xfce -l red --property netvm=sys-firewall --property provides_network=True \
  --property memory=450 --property maxmem=0 "$UP"
qvm-create -t whonix-gateway-18 -l black --property netvm="$UP" --property provides_network=True \
  --property memory=650 --property maxmem=0 "$GW"
qvm-features "$GW" servicevm 1
qvm-create -t whonix-workstation-18 -l red --property netvm="$GW" --property memory=800 --property maxmem=0 "$WS"
for v in "$UP" "$GW" "$WS"; do qvm-prefs "$v" qrexec_timeout 300; done
# The uplink enforces this drop after tcpdump on its vif has seen the probe packets, so they stay countable.
qvm-firewall "$GW" add --before 0 drop dsthost=198.51.100.0/24

{
  echo "## dom0"; hostname; cat /proc/sys/kernel/random/boot_id; cat /sys/kernel/mm/ksm/run 2>/dev/null | sed 's/^/ksm_dom0=/'
  rpm -q qubes-core-dom0 xen-hypervisor; xl info | grep -E '^xen_version'
  qvm-template list --installed
  for v in "$UP" "$GW" "$WS"; do echo "## $v"; qvm-prefs "$v" | grep -E '^(template|netvm|provides_network|memory|maxmem|ip|virt_mode|kernel) '; qvm-tags "$v" list; qvm-features "$v"; done
  echo "## qvm-firewall $GW"; qvm-firewall "$GW" list
} > "$L/logs/setup-meta.txt" 2>&1
cat "$L/logs/setup-meta.txt"
echo SETUP_DONE
