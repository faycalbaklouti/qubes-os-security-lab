#!/bin/bash
# wvm.sh: regression after the PR install: start Whonix-Gateway headless in the installed VirtualBox (nested VT-x) and take its screen
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
V='"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"'
{
echo "=== start Whonix-Gateway-LXQt headless $(date -u +%FT%TZ)"
bash wq.sh "$V startvm Whonix-Gateway-LXQt --type headless"
sleep 150
bash wq.sh "$V showvminfo Whonix-Gateway-LXQt --machinereadable | findstr /i \"VMState= paravirtprovider hwvirtex\""
bash wq.sh "$V controlvm Whonix-Gateway-LXQt screenshotpng C:\Users\Public\gw.png"
bash wq.sh "$V controlvm Whonix-Gateway-LXQt poweroff"
} 2>&1 | tee logs/pr5-gateway-start.txt
scp -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i vm/win-build.key -P 22491 user@127.0.0.1:C:/Users/Public/gw.png shots/pr5-gateway-screen.png
