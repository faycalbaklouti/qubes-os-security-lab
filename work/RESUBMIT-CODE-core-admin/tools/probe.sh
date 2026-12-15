
hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ
rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin qubes-core-qrexec-dom0 xen-hypervisor xen-hvm-stubdom-linux 2>&1 | tr '\n' ' '; echo
uname -r; cat /sys/kernel/mm/ksm/run 2>/dev/null
xl info 2>/dev/null | grep -E 'free_memory|total_memory|xen_version'
echo "--- LOCK"; ls -la /root/e2e/ 2>/dev/null | head -20; fuser -v /root/e2e/LOCK 2>&1 | tail -5; ps -eo pid,etime,cmd | grep -E '[f]lock' | cut -c1-150
echo "--- SWAP.log tail"; tail -12 /root/e2e/SWAP.log 2>/dev/null
echo "--- qubes"; qvm-ls --raw-data --fields name,state,class,template,netvm,virt_mode,memory 2>/dev/null | sed 's/|/ /g' | column -t | head -60
echo "--- prefs"; qubes-prefs default_netvm; qubes-prefs default_template; qubes-prefs management_dispvm; qubes-prefs default_dispvm
echo "--- rpm -V"; rpm -V qubes-core-dom0 | head -5; echo "rpmV rc=$?"
echo "--- stock rpms kept"; find /root /var/cache -maxdepth 6 -name 'qubes-core-dom0-4.3.5*.rpm' 2>/dev/null | head
