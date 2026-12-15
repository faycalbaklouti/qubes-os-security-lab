set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=3 -p 22881 root@127.0.0.1"

"$LANE/scripts/vm_ctl.sh" stop w1rel 2>/dev/null || true
"$LANE/scripts/vm_ctl.sh" stop w1dbg1 2>/dev/null || true

# Note: sshd ALSO checks /var/empty or / permissions, so if sshd refuses key auth when / is uid 1000, pass init=/bin/sh or systemd.unit / init script!
VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

qemu-system-x86_64 -name xke2e-fixperm \
  -machine q35,accel=kvm -cpu host -smp 2 -m 2048 \
  -kernel "$VMLINUZ" -initrd "$INITRD" \
  -append "root=LABEL=cloudimg-rootfs rw console=ttyS0 init=/bin/bash -c 'chown root:root / /usr /usr/lib /usr/sbin /usr/bin /lib /lib/x86_64-linux-gnu /etc /var /run; chmod 0755 / /usr /usr/lib /usr/sbin /usr/bin /lib /lib/x86_64-linux-gnu; chown -R root:root /usr/lib/xen /lib/x86_64-linux-gnu /usr/lib/x86_64-linux-gnu; ls -ld / /usr /lib; sync; poweroff -f'" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -display none -no-reboot -serial stdio
echo "PERMISSIONS FIXED AND SEALED!"
