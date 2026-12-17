#!/bin/bash
# Remove the qubes e2e-pqs-100..299 (back to 116 qubes), then run the A/B with the suffix -n116.
# usage: systemd-run --unit pqs-ab116 bash /root/pqs/to116.sh
set -u
D=/root/pqs
qvm-remove -f $(seq -f e2e-pqs-%03g 100 299) > "$D/results/remove-100-299.log" 2>&1
echo "qvm-remove exit $?; qubes $(qvm-ls --raw-list | wc -l); libvirt domains $(virsh -c xen:/// list --all --name | grep -c .)" >> "$D/results/remove-100-299.log"
bash "$D/ab-run.sh" -n116
