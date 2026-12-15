#!/bin/bash
# Runs in the firewall qube: one snapshot of the two services, forwarding and tables.
echo "--- $(date -u +%T.%3N) boot_id $(cat /proc/sys/kernel/random/boot_id) uptime $(cut -d' ' -f1 /proc/uptime) s"
echo "qubes-firewall: $(systemctl is-active qubes-firewall) [$(systemctl show -p SubState,Result,NRestarts qubes-firewall | tr '\n' ' ')]"
echo "qubes-network:  $(systemctl is-active qubes-network) [$(systemctl show -p SubState,Result,NRestarts qubes-network | tr '\n' ' ')]"
echo "ip_forward: $(cat /proc/sys/net/ipv4/ip_forward)"
echo "nft tables: $(nft list tables | tr '\n' ';')"
echo "qubes-firewall forward chain: $(nft list chain ip qubes-firewall forward 2>&1 | tr -s ' \t\n' ' ')"
echo "service flag /var/run/qubes-service/qubes-firewall: $([ -e /var/run/qubes-service/qubes-firewall ] && echo present || echo absent)"
sha256sum /usr/lib/systemd/system/qubes-network.service /usr/lib/systemd/system/qubes-firewall.service /usr/lib/qubes/init/network-proxy-setup.sh
echo "rpm -V qubes-core-agent-networking: [$(rpm -V qubes-core-agent-networking | tr '\n' ' ')]"
systemctl show -p Requires,Restart,RestartUSec qubes-network | tr '\n' ' '; echo
echo "journal (qubes-firewall, qubes-network; last 16 lines):"
journalctl -b -o short-precise --no-pager -u qubes-firewall -u qubes-network | tail -n 16 | cut -c1-230
