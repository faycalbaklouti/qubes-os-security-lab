#!/bin/bash
L=/root/completion-20261212/EXP-U27
pkill -f '^sh -c qvm-start' ; pkill -f '^/usr/bin/python3 /usr/bin/qvm-start e2e-u27'
sleep 1
for q in e2e-u27-vpn e2e-u27-fwa; do qvm-kill $q 2>&1; done
sleep 3
qvm-ls --raw-data --fields NAME,STATE,MEMORY | grep -E 'fwa|vpn'
qvm-prefs e2e-u27-fwa memory
setsid nohup sh -c 'qvm-start e2e-u27-fwa; echo FWA_RC=$?' > $L/start-fwa.log 2>&1 </dev/null &
sleep 80
tail -n 3 /var/log/xen/console/guest-e2e-u27-fwa.log | cut -c1-160
cat $L/start-fwa.log; xl list | grep fwa
