
echo "== $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr '\n' ' '; echo
timeout 120 qvm-run -p -u root e2e-u27v-up 'systemd-analyze time; systemd-analyze blame | head -15; systemctl is-system-running; systemctl --failed --no-legend | head; uptime; which tcpdump nft python3; rpm -q qubes-core-agent qubes-core-agent-networking nftables tcpdump systemd python3; nproc; free -m | sed -n 2p' 2>&1
xl list
