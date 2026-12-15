
qvm-run -p -u root sys-net 'mkdir -p /rw/config/rc.local.d && printf "#!/bin/sh\nethtool -K eth0 sg off\n" > /rw/config/rc.local.d/lab-e1000e-sg-off.rc && chmod +x /rw/config/rc.local.d/lab-e1000e-sg-off.rc && ethtool -K eth0 sg off; ethtool -k eth0 | grep ^scatter'
qvm-prefs sys-net qrexec_timeout 600; qvm-prefs sys-firewall qrexec_timeout 600; qvm-prefs sys-whonix qrexec_timeout 600
qvm-run -p -u root sys-firewall 'curl -sS -o /dev/null -m 25 -w "https %{http_code} %{time_total}s\n" https://deb.qubes-os.org/ 2>&1'
sleep 20
tail -5 /root/completion-20261212/EXP-U27/dom0-update.log | sed 's/\x1b\[[0-9;]*m//g' | cut -c1-200
