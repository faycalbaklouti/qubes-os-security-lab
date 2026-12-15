set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 -p 22881 root@127.0.0.1"

echo "=== VT-d lines from serial-first.log ==="
grep -E "Xen version|VT-D|IOMMU|DMAR|Interrupt remapping" "$VM/serial-first.log" | head -n 30 || true

rm -f "$VM/serial-hook.log" "$VM/qemu-first.pid"
qemu-system-x86_64 -name xke2e-hook \
  -machine q35,accel=kvm,kernel-irqchip=split -cpu host,+vmx -device intel-iommu,intremap=on -smp 4 -m 6144 \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22881-:22 -device virtio-net-pci,netdev=n0 \
  -display none -serial file:"$VM/serial-hook.log" \
  -monitor unix:"$VM/mon-first.sock",server,nowait \
  -pidfile "$VM/qemu-first.pid" -daemonize </dev/null >/dev/null 2>&1

for i in $(seq 1 110); do
  if $SSH "xl info | head -n 15 && xl list" 2>/dev/null; then
    $SSH 'bash -s' << 'GRUBUP'
set -e
KVER=$(uname -r)
BOOT_UUID=$(blkid -s UUID -o value /dev/vda16)
cat << EOF > /boot/grub/grub.cfg
set timeout=0
set default=0

insmod part_gpt
insmod part_msdos
insmod ext2
insmod gzio
insmod multiboot2

set xen_cmdline="dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 dom0=pvh iommu=1,verbose noreboot"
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
sync
nohup sh -c 'sleep 1; poweroff' >/dev/null 2>&1 &
GRUBUP
    for j in $(seq 1 30); do
      if ! kill -0 $(cat "$VM/qemu-first.pid") 2>/dev/null; then
        break
      fi
      sleep 1
    done
    rm -f "$VM/qemu-first.pid"
    echo "XENBOOT GRUB HOOK INSTALLED AND SEALED!"
    exit 0
  fi
  sleep 2
done

echo "Hook boot timed out! Serial log:"
tail -n 50 "$VM/serial-hook.log"
kill $(cat "$VM/qemu-first.pid") 2>/dev/null || true
rm -f "$VM/qemu-first.pid"
exit 1
