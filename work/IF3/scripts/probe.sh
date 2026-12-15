set -u
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
uname -r
rpm -q qubes-desktop-linux-manager qubes-manager qubes-core-qrexec qubes-core-qrexec-dom0 python3-qubesadmin qubes-desktop-linux-menu qubes-gui-daemon qubes-core-dom0 xen-hypervisor gtksourceview4 2>&1
echo "## qvm-ls"; qvm-ls --raw-data --fields NAME,STATE,CLASS,LABEL,MEMORY 2>&1
echo "## autostart"; for v in $(qvm-ls --raw-list); do [ "$(qvm-prefs $v autostart 2>/dev/null)" = True ] && echo "$v autostart"; done
echo "## sessions"; loginctl list-sessions --no-legend 2>&1; pgrep -a Xorg; pgrep -a lightdm | head -3; pgrep -a xfce4-session; pgrep -af "qui-|widget-wrapper" | head
echo "## policy.d"; ls -la /etc/qubes/policy.d/
echo "## admin client"; python3 -c "import qrexec.policy.admin_client as m; print(m.__file__)"; python3 -c "import qrexec.policy.admin as m; print(m.__file__)" 2>&1
free -m | head -2
