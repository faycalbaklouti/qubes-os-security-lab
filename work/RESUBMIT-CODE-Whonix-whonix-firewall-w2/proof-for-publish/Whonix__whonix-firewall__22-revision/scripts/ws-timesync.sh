#!/bin/bash
## usage (dom0): ws-timesync.sh LABEL  -- opt the running test-ws into firewall_mode=timesync-fail-closed (the default is full),
## check that sdwdate succeeds under that ruleset and that the restarter then loads full mode, and remove the setting again.
## Log in /root/kit/LABEL/timesync.log
set -u
L=$1
OUT=/root/kit/$L
mkdir -p "$OUT"
exec > >(tee "$OUT/timesync.log") 2>&1
say() { echo; echo "##### [$(date -u +%FT%T.%3NZ)] $*"; }
r() { local vm=$1 user=$2; shift 2; echo "[$vm:$user]\$ $*"; qvm-run --no-gui -p -u "$user" "$vm" "$*" < /dev/null 2>&1; echo "[rc=$?]"; }
say "installed workstation script"
r test-ws root 'sha256sum /usr/bin/whonix-workstation-firewall'
say "opt in to timesync-fail-closed, remove the sdwdate success files, restart the firewall: it must load timesync-fail-closed"
r test-ws root 'mkdir -p /usr/local/etc/whonix_firewall.d; printf "%s\n" "firewall_mode=timesync-fail-closed" > /usr/local/etc/whonix_firewall.d/40_kit_timesync.conf; rm -f /run/sdwdate/first_success /run/sdwdate/success; systemctl restart whonix-firewall; systemctl is-active whonix-firewall; journalctl -u whonix-firewall --no-pager -q -n 40 | grep -E "Running in|OK: Whonix firewall loaded" | tail -2'
r test-ws root 'nft list chain inet filter output | grep -E "skuid|l4proto|ip protocol|icmpv6" | head -20'
say "restart sdwdate: it must succeed through the gateway, and the restarter must load full mode"
r test-ws root 'systemctl restart sdwdate; for i in $(seq 1 90); do [ -e /run/sdwdate/first_success ] && break; sleep 4; done; ls -la --time-style=full-iso /run/sdwdate/first_success; for i in $(seq 1 30); do journalctl -u whonix-firewall --no-pager -q -n 40 | grep -q "Running in full mode" && break; sleep 2; done; journalctl -u whonix-firewall --no-pager -q -n 40 | grep -E "Running in|OK: Whonix firewall loaded" | tail -2; nft list chain inet filter output | tail -4'
say "remove the opt-in setting and restart the firewall (default full mode again)"
r test-ws root 'rm -f /usr/local/etc/whonix_firewall.d/40_kit_timesync.conf; systemctl restart whonix-firewall; systemctl is-active whonix-firewall; journalctl -u whonix-firewall --no-pager -q -n 30 | grep -E "Running in" | tail -1'
say "done"
