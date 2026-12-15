
D=/root/completion-20261212/EXP-U27-ver; mkdir -p $D/runs $D/tools
{
echo "== $(date -u +%FT%TZ) dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (lab u27v on aws3; nested lab, KSM on at L0)"
cat /etc/qubes-release
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 qubes-db-dom0 xen-runtime xen-hypervisor python3 systemd | tr '\n' ' '; echo
uname -r; xl info | grep -E "xen_version|xen_extra|total_memory|free_memory|nr_cpus"
sha256sum /usr/lib/python3.13/site-packages/qubes/firewall.py /usr/lib/python3.13/site-packages/qubes/api/internal.py
rpm -V qubes-core-dom0 | grep -v "__pycache__" ; echo "rpm -V qubes-core-dom0 (without __pycache__ lines) rc=$?"
qubes-prefs | grep -E "default_netvm|updatevm|clockvm|default_template|default_kernel"
cat /sys/power/mem_sleep; cat /sys/power/state
} 2>&1 | tee $D/env-dom0.txt
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,VIRT_MODE | grep -v Halted | tr '|' '\t'
