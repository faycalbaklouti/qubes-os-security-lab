#!/bin/bash
# usage: run_vm.sh <script> <logname>   (on the KVM host)
D=/srv/qubes-lab/runs/completion-20261212/EXP-U3-ver
O="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 -i $D/vm/id"
scp -q $O -P 22937 $D/t/* <email>:/root/t/ 2>/dev/null || { ssh $O -p 22937 <email> mkdir -p /root/t; scp -q $O -P 22937 $D/t/* <email>:/root/t/; }
ssh $O -p 22937 <email> "bash /root/t/$1" 2>&1 | tee $D/$2
