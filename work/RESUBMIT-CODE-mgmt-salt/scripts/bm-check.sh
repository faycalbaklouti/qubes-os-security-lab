hostname; cat /proc/sys/kernel/random/boot_id; date -u +%FT%TZ; uptime
echo "--- locks"; ls -la /root/e2e/ | head -20; fuser -v /root/e2e/LOCK /root/e2e/LOCK.display 2>&1 | head -6; tail -5 /root/e2e/SWAP.log
echo "--- prefs"; for p in management_dispvm default_dispvm default_template default_netvm updatevm clockvm; do printf '%s=' $p; qubes-prefs $p 2>&1; done
echo "--- qubes"; qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM,MEMORY 2>&1 | head -40
echo "--- mem"; xl info | grep -E 'free_memory|total_memory'; xl list | head -20
echo "--- session"; loginctl list-sessions --no-legend 2>&1 | head; ps -eo user,args | grep -E 'Xorg|xfce4-session|lightdm' | grep -v grep | cut -c1-150 | head -5
echo "--- salt"; rpm -q qubes-mgmt-salt qubes-mgmt-salt-admin-tools qubes-mgmt-salt-dom0 qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0 salt 2>&1; rpm -V qubes-mgmt-salt-admin-tools; echo "rpm -V exit $?"; ls /srv/salt/_tops/base 2>/dev/null | head; ls /run/qubes/policy.d/ /etc/qubes/policy.d/ 2>/dev/null | head -40
echo "--- templates"; qvm-ls --raw-data --fields NAME,CLASS 2>/dev/null | grep TemplateVM; df -h /var/lib/qubes 2>/dev/null | tail -1; lvs --noheadings -o lv_name,data_percent qubes_dom0/vm-pool 2>/dev/null; vgs --noheadings 2>/dev/null
