#!/bin/bash
vm=$1
Q=/root/e2e/L7/qw
$Q qvm-shutdown --wait --timeout 300 $vm
$Q qvm-start $vm
sleep 60
bash /root/e2e/L7/guistart.sh $vm
pgrep -af "qubes-guid -N $vm " | cut -c1-120
