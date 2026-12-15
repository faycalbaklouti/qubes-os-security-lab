
tail -3 /root/completion-20261212/EXP-U27/dom0-update.log
qvm-run -p -u root sys-firewall 'rpm -q qubes-core-agent qubes-core-agent-networking nftables kernel 2>&1; uname -r; F=$(python3 -c "import qubesagent.firewall as f; print(f.__file__)"); echo $F; md5sum $F; wc -l $F; for u in qubes-firewall qubes-network qubes-iptables qubes-qrexec-agent qubes-network-uplink@ ; do echo "=== $u"; systemctl cat $u 2>/dev/null | grep -v "^#" | grep -E "After|Before|Wants|Requires|Type|ExecStart|ExecStop|Restart|Condition|WantedBy|Kill" ; done'
