#!/bin/bash
## usage (dom0): timesync.sh LABEL  -- opt the running workstation into firewall_mode=timesync-fail-closed, check that
## sdwdate succeeds under that ruleset and the restarter then loads full mode, then remove the setting again.
set -u
L=$1; WS=rv3wfw-ws
exec > >(tee "/root/kit-rv3wfw/$L-timesync.log") 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
r() { echo "[ws:root]\$ $*"; qvm-run --no-gui -p -u root $WS "$*" < /dev/null 2>&1; echo "[rc=$?]"; }
r 'sha256sum /usr/bin/whonix-workstation-firewall'
say "opt in to timesync-fail-closed, remove the sdwdate success files, restart the firewall"
r 'mkdir -p /usr/local/etc/whonix_firewall.d; echo firewall_mode=timesync-fail-closed > /usr/local/etc/whonix_firewall.d/40_kit_timesync.conf; rm -f /run/sdwdate/first_success /run/sdwdate/success; systemctl restart whonix-firewall; systemctl is-active whonix-firewall; journalctl -u whonix-firewall --no-pager -q -n 40 | grep -E "Running in|Whonix firewall loaded" | tail -2'
r 'nft list chain inet filter output | grep -E "skuid|l4proto|ip protocol|icmpv6" | head -16'
say "restart sdwdate: it must succeed, then the restarter must load full mode"
r 'systemctl restart sdwdate; for i in $(seq 1 90); do [ -e /run/sdwdate/first_success ] && break; sleep 4; done; ls -la --time-style=full-iso /run/sdwdate/first_success; for i in $(seq 1 30); do journalctl -u whonix-firewall --no-pager -q -n 40 | grep -q "Running in full mode" && break; sleep 2; done; journalctl -u whonix-firewall --no-pager -q -n 40 | grep -E "Running in|Whonix firewall loaded" | tail -2'
say "remove the opt-in setting, default full mode again"
r 'rm -f /usr/local/etc/whonix_firewall.d/40_kit_timesync.conf; systemctl restart whonix-firewall; journalctl -u whonix-firewall --no-pager -q -n 30 | grep -E "Running in" | tail -1'
say "done"
