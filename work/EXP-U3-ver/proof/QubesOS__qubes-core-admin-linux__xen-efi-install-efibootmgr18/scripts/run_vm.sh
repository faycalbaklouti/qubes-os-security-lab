#!/bin/bash
# usage: run_vm.sh <script> <logname>   (on the KVM host)
D=/srv/qubes-lab/runs/completion-20261212/EXP-U3-ver
O="-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 -i $D/vm/id"
scp -q $O -P 22937 $D/t/* root@127.0.0.1:/root/t/ 2>/dev/null || { ssh $O -p 22937 root@127.0.0.1 mkdir -p /root/t; scp -q $O -P 22937 $D/t/* root@127.0.0.1:/root/t/; }
ssh $O -p 22937 root@127.0.0.1 "bash /root/t/$1" 2>&1 | tee $D/$2
