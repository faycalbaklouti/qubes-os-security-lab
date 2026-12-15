set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=3 -p 22881 root@127.0.0.1"

ls -la /boot/initrd* /srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz
cat /sys/kernel/mm/ksm/run 2>/dev/null || true

VMLINUZ="/srv/qubes-lab/runs/expansion-20261209/aws-xen-iommu-vtd/vmlinuz"
INITRD="/boot/initrd.img-7.0.0-1018-aws"

rm -f "$VM/serial-seal.log" "$VM/qemu-first.pid"
qemu-system-x86_64 -name xke2e-seal \
  -machine q35,accel=kvm -cpu host -smp 4 -m 4096 \
  -kernel "$VMLINUZ" -initrd "$INITRD" -append "root=LABEL=cloudimg-rootfs rw console=ttyS0" \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22881-:22 -device virtio-net-pci,netdev=n0 \
  -display none -serial file:"$VM/serial-seal.log" \
  -pidfile "$VM/qemu-first.pid" -daemonize </dev/null >/dev/null 2>&1

for i in $(seq 1 35); do
  if $SSH "uname -a" 2>/dev/null; then
    $SSH 'bash -s' << 'FASTUP'
set -e
echo "=== Checking previous xke2e-dom0.service journal if any ==="
journalctl -u xke2e-dom0.service --no-pager -n 30 2>/dev/null || true
ls -la /usr/local/lib /usr/lib/x86_64-linux-gnu/libxen* /usr/lib/libxen* 2>/dev/null | head -n 25 || true
ldd /usr/sbin/xl /usr/sbin/xenstored

KVER="6.8.0-147-generic"
BOOT_UUID=$(blkid -s UUID -o value /dev/vda16)
cat << EOF > /boot/grub/grub.cfg
set timeout=0
set default=0

insmod part_gpt
insmod part_msdos
insmod ext2
insmod gzio
insmod multiboot2

set xen_cmdline="dom0=pvh dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 iommu=1,verbose noreboot"
set dom0_extra=""
if search --no-floppy --label --set=xenboot XENBOOT ; then
    if [ -f (\$xenboot)/xen_boot.cfg ]; then
        source (\$xenboot)/xen_boot.cfg
    fi
    set xen_img="(\$xenboot)/xen.gz"
else
    search --no-floppy --fs-uuid --set=xenboot ${BOOT_UUID}
    set xen_img="(\$xenboot)/xen.gz"
fi

menuentry 'Xen 4.23-unstable Dom0' {
    search --no-floppy --fs-uuid --set=root ${BOOT_UUID}
    multiboot2 \$xen_img \$xen_cmdline
    module2 /vmlinuz-$KVER root=LABEL=cloudimg-rootfs rw console=hvc0 \$dom0_extra
    module2 --nounzip /initrd.img-$KVER
}
EOF
systemctl mask snapd.service snapd.socket snapd.seeded.service ModemManager.service udisks2.service unattended-upgrades.service rsyslog.service syslog.socket plymouth-quit-wait.service plymouth-quit.service e2scrub_reap.service apport.service 2>/dev/null || true
sync
nohup sh -c 'sleep 1; poweroff -f' >/dev/null 2>&1 &
FASTUP
    for j in $(seq 1 20); do
      if ! kill -0 $(cat "$VM/qemu-first.pid") 2>/dev/null; then
        break
      fi
      sleep 1
    done
    rm -f "$VM/qemu-first.pid"
    echo "FAST DOM0 SEALED IN SECONDS!"
    exit 0
  fi
  sleep 1
done
tail -n 30 "$VM/serial-seal.log"
kill $(cat "$VM/qemu-first.pid") 2>/dev/null || true
exit 1
