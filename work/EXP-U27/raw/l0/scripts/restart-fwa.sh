#!/bin/bash
L=/root/completion-20261212/EXP-U27
pkill -f '^/usr/bin/python3 /usr/bin/qvm-start e2e-u27-fwa'
qvm-kill e2e-u27-fwa 2>&1; sleep 3
setsid nohup sh -c 'qvm-start e2e-u27-fwa; echo FWA_RC=$?; qvm-start e2e-u27-vpn; echo VPN_RC=$?' > $L/start-fwa-vpn.log 2>&1 </dev/null &
sleep 75
tail -n 4 /var/log/xen/console/guest-e2e-u27-fwa.log | cut -c1-160
cat $L/start-fwa-vpn.log
