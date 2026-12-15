uname -r; timeout 900 qvm-start --skip-if-running sys-net sys-firewall 2>&1 | tail -2
TAG=U2-window-after-reboot-before-stage5 bash /root/u25/bin/B04-window.sh
