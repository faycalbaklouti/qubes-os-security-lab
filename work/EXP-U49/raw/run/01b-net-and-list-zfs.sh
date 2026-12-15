echo "### 01b-net-and-list-zfs $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

qvm-run -u root -p sys-net 'ethtool -K eth0 sg off; ethtool -k eth0 | grep scatter-gather:'
echo "--- network check from sys-firewall"
timeout 90 qvm-run -p sys-firewall 'curl -s -o /dev/null -w "%{http_code}\n" --max-time 60 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>&1 | tail -2
echo "--- list zfs packages (current)"
timeout 500 qubes-dom0-update --action=list 'zfs*' 'libzfs*' 'kmod-zfs*' 2>&1 | tail -30

