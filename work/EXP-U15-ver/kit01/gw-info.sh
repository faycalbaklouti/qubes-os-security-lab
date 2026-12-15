#!/bin/bash
echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kernel=$(uname -r) debian=$(cat /etc/debian_version)"
dpkg-query -W -f='${Package} ${Version}\n' whonix-firewall helper-scripts qubes-whonix nftables tor
sha256sum /usr/libexec/whonix-firewall/enable-firewall
sed -n '/^firewall_lockdown() {/,/^}/p' /usr/libexec/whonix-firewall/enable-firewall
sysctl net.ipv4.ip_forward net.ipv6.conf.all.forwarding
for i in /proc/sys/net/ipv4/conf/vif*/forwarding; do echo "$i = $(cat $i)"; done
python3 /run/u15/torstat.py
echo "tor's connections to relays: $(ss -Htnp state established | grep '"tor"' | awk '{print $4}' | grep -v -E '^(127\.|10\.137\.)' | sort -u | tr '\n' ' ')"
echo "whonix-firewall.service: $(systemctl is-active whonix-firewall)"
nft list ruleset | grep -E "^table|hook"
