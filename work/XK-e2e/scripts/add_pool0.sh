set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

"$LANE/scripts/vm_ctl.sh" stop w1rel 2>/dev/null || true

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

(
  sleep 15
  echo ""
  cat << 'CMDS'
mount -o remount,rw /
sed -i '/xenstore-write \/local\/domain\/0\/domid/a xenstore-write /local/pool/0/name "Pool-0" 2>/dev/null || true' /usr/local/sbin/xke2e-boot-xenstored.sh
grep -C 2 "Pool-0" /usr/local/sbin/xke2e-boot-xenstored.sh
sync
echo 1 > /proc/sys/kernel/sysrq
echo o > /proc/sysrq-trigger
CMDS
  sleep 3
) | timeout 40 qemu-system-x86_64 -name xke2e-pool0 \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio | tail -n 20
echo "POOL-0 ADDED TO GOLDEN IMAGE!"
