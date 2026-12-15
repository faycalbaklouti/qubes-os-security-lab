#!/bin/bash
L=/root/completion-20261212/EXP-U27
pkill -f '^/usr/bin/python3 /usr/bin/qvm-start e2e-u27-fwa'
pkill -f '^sh -c qvm-start e2e-u27-fwa'
qvm-kill e2e-u27-fwa 2>&1; sleep 2
for q in e2e-u27-fwa e2e-u27-fwb e2e-u27-c1 e2e-u27-vc e2e-u27-vpn; do qvm-prefs $q memory 600; qvm-prefs $q maxmem 1000; done
setsid nohup sh -c 'qvm-start e2e-u27-fwa; echo FWA_RC=$?; qvm-start e2e-u27-vpn; echo VPN_RC=$?' > $L/start-fwa-vpn.log 2>&1 </dev/null &
sleep 70
tail -n 3 /var/log/xen/console/guest-e2e-u27-fwa.log | cut -c1-160
cat $L/start-fwa-vpn.log
