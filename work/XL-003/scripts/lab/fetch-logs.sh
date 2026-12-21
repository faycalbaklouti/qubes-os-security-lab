#!/bin/bash
# XL-003: copy the lab dom0's logs (/root/xl003/logs) and this boot's Xen serial log into the lane dir.
# usage: fetch-logs.sh RUNTAG
set -euo pipefail
L=/srv/e2e/XL-003
D=/srv/qubes-lab/runs/completion-20261212/XL-003/logs/$1
mkdir -p "$D"
scp -F "$L/vm/mux/ssh_config" -q -r 'dom0:/root/xl003/logs/*' "$D/"
cp "$L/vm/com1-boot.log" "$D/com1-boot.log"
ls -la "$D"
