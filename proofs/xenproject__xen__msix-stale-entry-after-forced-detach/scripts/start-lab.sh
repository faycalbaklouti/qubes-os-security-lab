#!/bin/bash
# private nested Qubes OS 4.3.2 lab: boot-lab.sh + emulated VT-d + two passthrough candidates
set -euo pipefail
L=lab
D=<lab>/$L
mkdir -p $D/vm $D/logs
[ -f $D/vm/$L.qcow2 ] || qemu-img create -f qcow2 -b <lab>/base/base-20261212.qcow2 -F qcow2 $D/vm/$L.qcow2 >/dev/null
sed -e 's|^  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on \\$|  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=on -device intel-iommu,intremap=on,caching-mode=on \\|' \
    -e 's|^  -device e1000e,netdev=net0 \\$|  -device e1000e,netdev=net0 -netdev user,id=ptnet,restrict=on -device e1000e,netdev=ptnet,id=pte1000e,addr=0x10 -device nec-usb-xhci,id=ptxhci,addr=0x11 \\|' \
    <lab>/scripts/boot-lab.sh > $D/boot-lab-lab.sh
chmod +x $D/boot-lab-lab.sh
grep -c -- 'intel-iommu' $D/boot-lab-lab.sh
grep -c -- 'ptxhci' $D/boot-lab-lab.sh
echo "L0 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run) utc=$(date -u +%FT%TZ)" > $D/logs/boot.log
LAB_SMP=8 LAB_MEM=16384 BOOT_TIMEOUT=1500 nohup $D/boot-lab-lab.sh $L >> $D/logs/boot.log 2>&1 < /dev/null &
sleep 5
cat $D/logs/boot.log
pgrep -af "qemu-system-x86_64 -name lab" | cut -c1-400
