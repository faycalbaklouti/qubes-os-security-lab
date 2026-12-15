uname -r; timeout 900 qvm-start --skip-if-running sys-net sys-firewall 2>&1 | tail -2
TAG=U2-after-upgrade-and-reboot bash /root/u25/bin/B05-after-stage5.sh
