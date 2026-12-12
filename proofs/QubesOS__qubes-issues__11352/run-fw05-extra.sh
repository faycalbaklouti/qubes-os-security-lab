#!/bin/bash
# dom0: extra regression for advisory 05: crash -> Restart=on-failure; rule tables after restart
echo "### extra $1 $(date -u +%FT%TZ) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) fw: $(qvm-run -p e2e-b2b-fw 'rpm -q qubes-core-agent')"
qvm-run -p -u root e2e-b2b-fw '
echo "\$ systemctl restart qubes-firewall x3; nft list chain ip qubes-firewall forward; nft list chain ip qubes-firewall qubes-forward"
for i in 1 2 3; do systemctl restart qubes-firewall; done; sleep 1
nft list chain ip qubes-firewall forward; nft list chain ip qubes-firewall qubes-forward
echo "\$ kill -9 \$(systemctl show -p MainPID --value qubes-firewall); sleep 8   (Restart=on-failure, RestartSec=5s)"
kill -9 $(systemctl show -p MainPID --value qubes-firewall); sleep 8
systemctl is-active qubes-firewall
nft list chain ip qubes-firewall forward; nft list chain ip qubes-firewall qubes-forward'
