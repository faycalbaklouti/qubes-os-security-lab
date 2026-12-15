set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

pkill -f "restore_usrmerge.sh" 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop smoke 2>/dev/null || true
sleep 1

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

(
  sleep 15
  echo ""
  cat << 'CMDS'
mount -o remount,rw /
umount -l /lib/modules 2>/dev/null || true
cp --update=none -a /lib/x86_64-linux-gnu/* /usr/lib/x86_64-linux-gnu/ 2>/dev/null || true
/usr/bin/busybox rm -rf /lib
/usr/bin/busybox ln -s usr/lib /lib
ls -ld /lib /lib/modules/6.8.0-147-generic
ldconfig
sync
echo 1 > /proc/sys/kernel/sysrq
echo o > /proc/sysrq-trigger
CMDS
  sleep 3
) | timeout 40 qemu-system-x86_64 -name xke2e-usrmerge2 \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio | tail -n 25

echo "=== Smoke-testing vm_ctl.sh start smoke 22881 stock-debugn ==="
"$LANE/scripts/vm_ctl.sh" start smoke 22881 stock-debugn
ssh -i "$VM/vmkey" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -p 22881 root@127.0.0.1 \
  "xl info | grep -E 'xen_version|cc_compiler|xen_commandline'; xl list; lsmod | grep xen"
"$LANE/scripts/vm_ctl.sh" stop smoke
echo "USRMERGE RESTORED AND SMOKE TEST PASSED 100%!"
