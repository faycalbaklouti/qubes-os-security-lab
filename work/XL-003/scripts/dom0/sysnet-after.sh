#!/bin/bash
# XL-003 X44-0011-02, effect on another qube: once the leak has used up the host's MSI IRQs, shut
# every qube but QUBE down (sys-net's IRQs go back to the pool), let one more test domain take
# them, then start sys-net again and record what its MSI setup does.
# usage: sysnet-after.sh TAG QUBE PIRQ
set -u
. /root/xl003/common.sh
tag=$1 qube=$2 pirq=$3
exec > >(tee "$X/logs/sysnet-$tag.log") 2>&1

hdr
nid=$(xl domid sys-net)
dump_key i "$X/logs/sysnet-$tag-irqs-before.txt"
echo "== sys-net (d$nid) IRQ bindings before:"
grep -E "[ ,]d${nid}:" "$X/logs/sysnet-$tag-irqs-before.txt"
qvm-ls --raw-data --fields NAME,STATE | sort
echo "== $(date -u +%T) shutting down every qube except $qube"
qvm-shutdown --wait --timeout 180 --all --exclude "$qube"
qvm-ls --raw-data --fields NAME,STATE | sort
bash "$X/run-msileak.sh" "$tag" 5-lead-after-shutdown "$qube" "$pirq" 512
echo "== $(date -u +%T) starting sys-net"
time qvm-start sys-net
echo "== qvm-start sys-net exit $?"
nid=$(xl domid sys-net)
sleep 20
dump_key i "$X/logs/sysnet-$tag-irqs-after.txt"
echo "== sys-net (d$nid) IRQ bindings after:"
grep -E "[ ,]d${nid}:" "$X/logs/sysnet-$tag-irqs-after.txt" || echo "== none"
echo "== in sys-net:"
qvm-run --pass-io --no-gui -u root sys-net 'ip -br link; grep -i -E "eth|ens|enp|e1000" /proc/interrupts; dmesg | grep -i -E "e1000e|msi" | tail -n 15'
echo "== sys-net stub domain log, MSI and error lines:"
grep -i -E "msi|pirq|error|fail" /var/log/xen/console/guest-sys-net-dm.log | tail -n 30
