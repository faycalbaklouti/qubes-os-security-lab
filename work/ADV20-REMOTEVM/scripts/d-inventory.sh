echo "boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
rpm -q qubes-core-qrexec qubes-core-qrexec-dom0 qubes-core-qrexec-libs qubes-core-dom0 qubes-core-admin-client python3-qubesadmin qubes-desktop-linux-manager qubes-gui-daemon xen-hypervisor kernel-latest 2>&1 | head -20
rpm -qa 'kernel*' | sort | head; uname -r; xl info | grep -E 'xen_version|xen_extra|total_memory|free_memory'
rpm -qf /usr/lib/python3*/site-packages/qrexec/policy/parser.py
sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
echo "--- qvm-ls"
qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE,NETVM,MEMORY,LABEL 2>&1 | column -t -s '|'
echo "--- global prefs"
qubes-prefs | grep -E 'default_template|default_dispvm|default_netvm|updatevm|clockvm|default_guivm|default_qrexec_timeout'
echo "--- GUI session"
loginctl list-sessions 2>&1 | head; pgrep -af 'qrexec-policy-agent|xfce4-session|lightdm|Xorg' | cut -c1-150
ls -la /var/run/qubes/policy-agent.sock /run/qubes/policy.sock 2>&1
systemctl is-active qubes-qrexec-policy-daemon qubesd
echo "--- policy.d"
ls -la /etc/qubes/policy.d/ /etc/qubes/policy.d/include 2>&1
echo "--- repos enabled"
grep -l 'enabled *= *1' /etc/yum.repos.d/*.repo 2>/dev/null; grep -A6 'security-testing' /etc/yum.repos.d/qubes-dom0.repo | grep -E '^\[|enabled'
