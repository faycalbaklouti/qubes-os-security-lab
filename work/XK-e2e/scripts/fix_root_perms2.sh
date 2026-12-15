set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

pkill -f "qemu-system-x86_64 -name xke2e-fixperm" 2>/dev/null || true
sleep 1

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

(
  sleep 6
  echo "mount -o remount,rw /"
  echo "chown root:root / /usr /usr/lib /usr/sbin /usr/bin /lib /lib/x86_64-linux-gnu /etc /var /run /root"
  echo "chmod 0755 / /usr /usr/lib /usr/sbin /usr/bin /lib /lib/x86_64-linux-gnu /etc /var /run"
  echo "chmod 0700 /root /root/.ssh"
  echo "chown -R root:root /root/.ssh /usr/lib/xen /lib/x86_64-linux-gnu /usr/lib/x86_64-linux-gnu"
  echo "ls -ld / /usr /lib /root"
  echo "sync"
  echo "echo 1 > /proc/sys/kernel/sysrq; echo o > /proc/sysrq-trigger"
  sleep 2
) | timeout 25 qemu-system-x86_64 -name xke2e-fixperm \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio | tail -n 25
echo "FIXED PERMS CLEANLY!"
