set -euo pipefail
LANE=/srv/qubes-lab/runs/completion-20261212/XK-e2e
VM="$LANE/vm"
SSH="ssh -i $VM/vmkey -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=2 -p 22881 root@127.0.0.1"

rm -f "$VM/serial-first.log" "$VM/qemu-first.pid"
qemu-system-x86_64 -name xke2e-first \
  -machine q35,accel=kvm,kernel-irqchip=split -cpu host,+vmx -smp 4 -m 8192 \
  -device intel-iommu,intremap=on,caching-mode=on \
  -drive file="$VM/base-dom0.qcow2",if=virtio,cache=unsafe \
  -netdev user,id=n0,hostfwd=tcp:127.0.0.1:22881-:22 -device virtio-net-pci,netdev=n0 \
  -netdev user,id=n1 -device e1000e,netdev=n1,id=ptnic,bus=pcie.0,addr=0x3 \
  -display none -serial file:"$VM/serial-first.log" \
  -monitor unix:"$VM/mon-first.sock",server,nowait \
  -pidfile "$VM/qemu-first.pid" -daemonize </dev/null >/dev/null 2>&1

for i in $(seq 1 45); do
  if $SSH "xl info | head -n 15 && xl list && lspci -nn" 2>/dev/null; then
    echo "=== Updating grub.cfg in base-dom0.qcow2 to support XENBOOT disk ==="
    $SSH 'bash -s' << 'GRUBUP'
set -e
KVER=$(uname -r)
BOOT_UUID=$(blkid -s UUID -o value /dev/vda16)
cat << EOF > /boot/grub/grub.cfg
serial --unit=0 --speed=115200
terminal_input serial console
terminal_output serial console
set timeout=0
set default=0

insmod part_gpt
insmod part_msdos
insmod ext2
insmod gzio
insmod multiboot2

set xen_cmdline="dom0_mem=2048M,max:2048M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all iommu=force,verbose noreboot"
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
    module2 /vmlinuz-$KVER root=LABEL=cloudimg-rootfs rw console=hvc0 earlyprintk=xen \$dom0_extra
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
    echo "FIRST XEN BOOT + XENBOOT GRUB HOOK SUCCEEDED!"
    exit 0
  fi
  sleep 2
done

echo "First Xen boot timed out! Serial log:"
tail -n 80 "$VM/serial-first.log"
kill $(cat "$VM/qemu-first.pid") 2>/dev/null || true
rm -f "$VM/qemu-first.pid"
exit 1
