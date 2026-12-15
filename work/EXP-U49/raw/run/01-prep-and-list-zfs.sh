echo "### 01-prep-and-list-zfs $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

qvm-prefs sys-whonix autostart false; qvm-prefs sys-usb autostart false
qvm-shutdown --wait --timeout 120 sys-whonix sys-usb 2>&1 | tail -3
qvm-kill sys-whonix 2>/dev/null; qvm-kill sys-usb 2>/dev/null
xl list
echo "--- network check from sys-firewall"
timeout 60 qvm-run -p sys-firewall 'curl -s -o /dev/null -w "%{http_code}\n" --max-time 30 https://yum.qubes-os.org/r4.3/current/host/fc41/repodata/repomd.xml' 2>&1 | tail -2
echo "--- list zfs packages (current)"
timeout 600 qubes-dom0-update --action=list 'zfs*' 'libzfs*' 'libzpool*' 'libnvpair*' 'libuutil*' 'kmod-zfs*' 2>&1 | tail -40
echo "--- list zfs packages (current-testing + security-testing)"
timeout 600 qubes-dom0-update --enablerepo=qubes-dom0-current-testing --enablerepo=qubes-dom0-security-testing --action=list 'zfs*' 'kmod-zfs*' 2>&1 | tail -40

