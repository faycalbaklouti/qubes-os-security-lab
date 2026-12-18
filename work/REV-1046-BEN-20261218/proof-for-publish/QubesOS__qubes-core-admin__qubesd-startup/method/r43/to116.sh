#!/bin/bash
# Remove the highest-numbered e2e-pqs-* qubes until 116 are left, then run the A/B with the suffix -n116; copy of
# PERF-QUBESD-STARTUP-20261217 to116.sh for this lab, whose default install has a different number of qubes.
# usage: systemd-run --unit rev1046-ab116 bash /root/rev1046/to116.sh
set -u
D=/root/rev1046
base=$(cat "$D/BASE_QUBES")
last=$((116 - base - 1))
first=$((last + 1))
end=$((316 - base - 1))
qvm-remove -f $(seq -f e2e-pqs-%03g "$first" "$end") > "$D/results/remove-$first-$end.log" 2>&1
echo "qvm-remove exit $?; qubes $(qvm-ls --raw-list | wc -l); libvirt domains $(virsh -c xen:/// list --all --name | grep -c .)" >> "$D/results/remove-$first-$end.log"
printf 'e2e-pqs-%03d\n' "$last" > "$D/LAST_QUBE"
bash "$D/ab-run.sh" -n116
