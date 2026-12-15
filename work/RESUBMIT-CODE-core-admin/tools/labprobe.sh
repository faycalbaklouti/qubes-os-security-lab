
echo "boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) load $(cat /proc/loadavg)"
rpm -q qubes-core-dom0 qubes-core-admin-client xen-hvm-stubdom-linux | tr '\n' ' '; echo
xl info 2>/dev/null | grep -E 'free_memory|total_memory' | tr '\n' ' '; echo
echo "prefs: default_netvm=$(qubes-prefs default_netvm) mgmt=$(qubes-prefs management_dispvm) tpl=$(qubes-prefs default_template)"
echo "lock holders: $(fuser /root/e2e/LOCK 2>/dev/null | tr -s ' ')"; tail -3 /root/e2e/SWAP.log 2>/dev/null | cut -c1-220
qvm-ls --raw-data --fields name,state,class,netvm,virt_mode 2>/dev/null | grep -v -E '\|Halted\|' | tr '\n' ' '; echo
echo "halted e2e qubes: $(qvm-ls --raw-data --fields name,state 2>/dev/null | grep -c '^e2e-')"
