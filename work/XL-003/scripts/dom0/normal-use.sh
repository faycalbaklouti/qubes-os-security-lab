#!/bin/bash
# XL-003 normal-use check: start one ordinary qube, run a command in it, shut it down.
# usage: normal-use.sh TAG [QUBE]
set -u
. /root/xl003/common.sh
vm=${2:-vault}
exec > >(tee "$X/logs/normal-use-$1.log") 2>&1
hdr
qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE | sort
time qvm-start "$vm"
qvm-run --pass-io --no-gui "$vm" 'echo "normal use: $(hostname) kernel $(uname -r) up $(cut -d" " -f1 /proc/uptime) s"'
echo "== qvm-run exit $?"
xl list
qvm-shutdown --wait --timeout 120 "$vm"
qvm-ls --raw-data --fields NAME,STATE | grep -E "^$vm\|"
