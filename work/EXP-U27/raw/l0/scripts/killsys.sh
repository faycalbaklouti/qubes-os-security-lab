for q in whonix-workstation-18 sys-whonix sys-firewall; do timeout 60 qvm-kill $q 2>&1 | tail -1; done
sleep 25
xentop -b -i 3 -d 5 | tail -n 8 | awk '{print $1, $2, $4}'
for q in e2e-u27-up e2e-u27-c1; do timeout 60 qvm-run -p -u root $q 'echo ok-$(hostname); cat /proc/loadavg; top -b -n1 | head -12 | tail -6' 2>&1 | tail -8; done
