#!/bin/bash
cd /root/e2e/RESUBMIT-CODE-dlc-w2 || exit 1
tmp=/tmp/rdw2shot.$$.png
bash ./xenv.sh "timeout 5 xset s reset; timeout 20 xfce4-screenshooter -f -s $tmp" >/dev/null 2>&1
[ -s $tmp ] && mv $tmp "$1"
