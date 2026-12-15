
echo "== $(date -u +%FT%TZ) dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-db-dom0 xen-runtime xen-hypervisor python3 systemd | tr '\n' ' '; echo
uname -r; xl info | grep -E "xen_version|xen_extra|total_memory|free_memory|nr_cpus"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,MEMORY,VIRT_MODE | tr '|' '\t'
qubes-prefs | grep -E "default_netvm|updatevm|clockvm|default_template|default_dispvm|default_kernel"
ls /var/lib/qubes/vm-kernels/
df -h / | tail -1; free -m | head -2
dnf repolist --all 2>/dev/null | grep -i qubes | head; ls /etc/yum.repos.d/
sha256sum /usr/lib/python3.13/site-packages/qubes/firewall.py /usr/lib/python3.13/site-packages/qubes/api/internal.py
rpm -V qubes-core-dom0 && echo RPM_V_CLEAN_qubes-core-dom0
systemctl is-active qubesd; cat /sys/power/mem_sleep 2>/dev/null; cat /sys/power/state
