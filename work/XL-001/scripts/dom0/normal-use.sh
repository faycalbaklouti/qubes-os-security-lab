#!/bin/bash
# XL-001 normal-use check: start one ordinary qube, run a command in it, shut it down.
set -u
. /root/xl001/common.sh
mkdir -p "$X/logs"
exec > >(tee "$X/logs/normal-use-$1.log") 2>&1
hdr
vm=${2:-vault}
qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE | sort
time qvm-start "$vm"
qvm-run --pass-io --no-gui "$vm" 'echo "normal use: $(hostname) kernel $(uname -r) up $(cut -d" " -f1 /proc/uptime) s"'
echo "== qvm-run exit $?"
xl list
qvm-shutdown --wait --timeout 120 "$vm"
qvm-ls --raw-data --fields NAME,STATE | grep -E "^$vm\|"
