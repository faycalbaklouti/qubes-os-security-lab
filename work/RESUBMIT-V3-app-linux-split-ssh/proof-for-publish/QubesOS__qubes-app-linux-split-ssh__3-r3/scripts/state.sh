echo "dom0: $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-dom0-linux python3-qubesadmin xen-hypervisor kernel | tail -8; uname -r
xl info | grep -E 'xen_version|total_memory|free_memory|nr_cpus'
xl list
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM,MEMORY,MAXMEM | grep -v Halted
qubes-prefs | grep -E 'default_netvm|default_template|default_qrexec_timeout|clockvm|updatevm|default_dispvm|qrexec'
qvm-ls --raw-data --fields NAME,STATE | grep -c Halted
cat /sys/kernel/mm/ksm/run 2>/dev/null
ls /etc/qubes/policy.d/
vgs; lvs 2>/dev/null | grep -E 'pool|root' | head -5
python3 -c 'import qubes.tests.run, qubes.tests.extra; print("qubes.tests ok")'
systemctl is-active qubesd qubes-qrexec-policy-daemon libvirtd
