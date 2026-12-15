
echo "== $(date -u +%FT%TZ)"
qvm-ls --raw-data --fields NAME,STATE | grep -v Halted | tr '\n' ' '; echo
timeout 60 qvm-run -p -u root e2e-u27v-up 'systemctl list-jobs --no-pager | head -20; echo ---; uptime; cat /proc/loadavg; echo ---; which tcpdump nft python3; rpm -q qubes-core-agent qubes-core-agent-networking nftables tcpdump systemd python3 | tr "\n" " "' 2>&1
echo "rc=$?"
tail -3 /root/completion-20261212/EXP-U27-ver/create.log
cat /proc/loadavg; xl list | awk '{print $1,$2,$3,$4,$5,$6}' | column -t
