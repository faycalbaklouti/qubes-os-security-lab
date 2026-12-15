set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"

pkill -f "wave1_stock_rel.sh" 2>/dev/null || true
pkill -f "wave1_stock_dbg.sh" 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop w1rel 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop w1dbg1 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop w1dbg2 2>/dev/null || true
sleep 1

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

(
  sleep 6
  echo "mount -o remount,rw /"
  echo "cat /etc/netplan/* 2>/dev/null || true"
  echo "rm -f /etc/netplan/*.yaml"
  echo "mkdir -p /etc/systemd/network"
  cat << 'NETEOF'
cat << 'N2' > /etc/systemd/network/10-any-eth.network
[Match]
Name=enp0s2

[Network]
Address=10.0.2.15/24
Gateway=10.0.2.2
DNS=10.0.2.3
N2
NETEOF
  echo "chmod 644 /etc/systemd/network/10-any-eth.network"
  echo "ln -sf /dev/null /etc/systemd/system/systemd-networkd-wait-online.service"
  echo "sync"
  echo "echo 1 > /proc/sys/kernel/sysrq; echo o > /proc/sysrq-trigger"
  sleep 2
) | timeout 25 qemu-system-x86_64 -name xke2e-fixnet \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio | tail -n 30

# Also set timeout 8 on ssh check inside vm_ctl.sh so failed early polls only take 2-3s instead of 20s!
sed -i 's/timeout 20 $SSH/timeout 10 $SSH/' "$LANE/scripts/vm_ctl.sh"
echo "STATIC 10.0.2.15/24 CONFIGURED ON enp0s2!"
