#!/bin/bash
# assemble.sh <proofname> <raw-file-or-glob>... : copy local proof text files + raw files from AWS raw/ + scripts into the AWS proof dir
name=$1; shift
P=/srv/qubes-lab/runs/completion-20261212/L2-e2e-gui
tar -C proof/$name -cf - . | timeout 300 ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws "mkdir -p $P/proof/$name && tar -C $P/proof/$name -xf - && cd $P/raw && cp $* $P/proof/$name/ && cp $P/build/rpmb.sh $P/proof/$name/ && ls -la $P/proof/$name | tail -n +2 | awk '{print \$5, \$9}'"
