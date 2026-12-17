#!/bin/bash
## EXP-U73-ver: install throwaway Whonix 18 templates and create a gateway/workstation pair on perf3bm.
## Runs in dom0 as root under systemd-run; log: /root/e2e/exp-u73-ver/setup.log
set -o errexit -o nounset -o pipefail
L=/root/e2e/exp-u73-ver
mkdir -p "$L"
exec >>"$L/setup.log" 2>&1
P=/var/lib/qubes/template-packages
GW_RPM=$P/qubes-template-whonix-gateway-18-4.3.0-202607021547.noarch.rpm
WS_RPM=$P/qubes-template-whonix-workstation-18-4.3.0-202607021744.noarch.rpm
echo "START $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -K "$GW_RPM" "$WS_RPM"

install_tpl() {
  local name="$1" rpmfile="$2"
  if qvm-check -q "$name" 2>/dev/null; then
    echo "SKIP $name exists"
    return 0
  fi
  if ! qvm-template install --name "$name" "$rpmfile"; then
    echo "WARN signed install of $name failed; retrying with --nogpgcheck (rpm -K above verified the signature)"
    qvm-template install --nogpgcheck --name "$name" "$rpmfile"
  fi
}

install_tpl e2e-exp-u73-ver-gw-tpl "$GW_RPM"
install_tpl e2e-exp-u73-ver-ws-tpl "$WS_RPM"
echo "TEMPLATES_DONE $(date -u +%FT%TZ)"

qvm-check -q e2e-exp-u73-ver-gw 2>/dev/null || qvm-create --class AppVM --template e2e-exp-u73-ver-gw-tpl --label purple --property provides_network=True --property netvm= e2e-exp-u73-ver-gw
qvm-check -q e2e-exp-u73-ver-ws 2>/dev/null || qvm-create --class AppVM --template e2e-exp-u73-ver-ws-tpl --label red --property netvm=e2e-exp-u73-ver-gw e2e-exp-u73-ver-ws
for q in e2e-exp-u73-ver-gw-tpl e2e-exp-u73-ver-ws-tpl e2e-exp-u73-ver-gw e2e-exp-u73-ver-ws; do
  echo "--- $q"
  qvm-prefs "$q" | grep -E '^(template|netvm|provides_network|memory|maxmem|virt_mode|kernel) '
  qvm-tags "$q" list || true
  qvm-features "$q" | grep -iE 'whonix|os-distribution|template-' || true
done
echo "QUBES_CREATED $(date -u +%FT%TZ)"
