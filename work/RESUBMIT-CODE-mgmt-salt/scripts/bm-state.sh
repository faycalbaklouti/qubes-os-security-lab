hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ; uptime
echo "--- LOCK"
ls -la /root/e2e/LOCK 2>&1; cat /root/e2e/LOCK 2>&1 | head -5
echo "--- SWAP.log tail"
tail -n 25 /root/e2e/SWAP.log | cut -c1-300
echo "--- installed"
rpm -q qubes-mgmt-salt-admin-tools qubes-mgmt-salt qubes-mgmt-salt-dom0 qubes-core-dom0 qubes-core-admin-client 2>&1
rpm -V qubes-mgmt-salt-admin-tools; echo "rpm -V exit $?"
echo "--- prefs"
qubes-prefs | grep -E '^(management_dispvm|default_dispvm) '
echo "--- my processes"
pgrep -af 'RESUBMIT-CODE-mgmt-salt|qubesctl|qvm-backup-restore' | cut -c1-240
echo "--- my qubes"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -E '^(disp-mgmt-|disp-backup-restore|e2e-rcms)' 
echo "--- all disp-mgmt and all qubes count"
qvm-ls --raw-list | wc -l
echo "--- policy files"
ls -la /run/qubes/policy.d/ /etc/qubes/policy.d/ 2>&1 | grep -i -E 'salt|rcms|total' 
echo "--- lane dir"
ls -la /root/e2e/RESUBMIT-CODE-mgmt-salt/ /root/e2e/RESUBMIT-CODE-mgmt-salt/logs 2>&1 | cut -c1-200
echo "--- chain outs"
for f in /root/e2e/RESUBMIT-CODE-mgmt-salt/logs/chain-*.out; do echo "## $f"; cut -c1-300 "$f" | tail -n 60; done
echo "--- free"
free -h | head -2; df -h / | tail -1; xl info 2>/dev/null | grep -E 'free_memory|total_memory'
