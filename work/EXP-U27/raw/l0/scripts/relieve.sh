L=/root/completion-20261212/EXP-U27
pkill -f '^/bin/bash /root/completion-20261212/EXP-U27/scripts/whonix-update.sh' ; pkill -f 'scripts/whonix-update.sh'
pkill -f '^/usr/bin/python3 /usr/bin/qvm-run -p -u root whonix-workstation-18'
echo "=== $(date -u +%FT%TZ) workstation template update stopped by EXP-U27 (lab CPU saturation); gateway template update completed earlier" >> $L/whonix-update.log
for q in whonix-workstation-18 sys-whonix sys-firewall; do qvm-shutdown --wait --timeout 120 $q 2>&1 | tail -1 || qvm-kill $q; done
for q in e2e-u27-up e2e-u27-fwa e2e-u27-fwb e2e-u27-c1 e2e-u27-c2 e2e-u27-c3 e2e-u27-vpn e2e-u27-vc e2e-u27-ws; do qvm-prefs $q vcpus 1; done
sleep 20
xentop -b -i 2 -d 5 | tail -n 9
for q in e2e-u27-up e2e-u27-c1; do timeout 60 qvm-run -p -u root $q 'echo ok-$(hostname)' 2>&1 | tail -1; done
