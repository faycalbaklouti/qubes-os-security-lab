#!/bin/bash
echo "lock taken $(date -u +%T)"
bash /root/e2e/L2/ssaver.sh off
echo "host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk "/xen_version/{print \$3}") ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-gui-daemon xfwm4 xorg-x11-server-Xorg; qvm-run -p e2e-tr2a-gui "rpm -q qubes-gui-agent"
bash /root/e2e/TR2a/run11356.sh stock-4.3.20 /usr/bin/qubes-guid
bash /root/e2e/TR2a/run11356.sh pr196-bd2b839 /var/tmp/e2e-tr2a/qubes-guid.pr196
pkill -f -- "qubes-guid -N e2e-tr2a-gui "; qvm-run -q -u root e2e-tr2a-gui "pkill -x xterm"; sleep 1
pkill -f "qvm-run -q e2e-tr2a-gui"; pkill -f "qubes-guid -N e2e-tr2a-gui "; sleep 1
bash /root/e2e/L2/ssaver.sh on
echo "lock released $(date -u +%T)"
