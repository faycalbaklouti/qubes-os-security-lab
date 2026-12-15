echo "### 02-check-updates $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

echo "--- zfs in security-testing / current-testing"
timeout 300 qubes-dom0-update --enablerepo=qubes-dom0-security-testing --action=list zfs zfs-dkms 2>&1 | grep -E "^zfs|No match|Error" 
timeout 300 qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=list zfs zfs-dkms qubes-core-dom0 qubes-core-dom0-linux 2>&1 | grep -E "^zfs|^qubes-core|No match|Error"
echo "--- pending updates with current + security-testing"
timeout 600 qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only 2>&1 | tail -60

