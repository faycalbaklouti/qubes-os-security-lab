#!/bin/bash
# Boot the official Qubes-R4.3.2-x86_64.iso installer with the kernel arguments of its default
# menu entry ("Install Qubes OS R4.3.2"), plus console=hvc0 so the boot can be read on the serial line.
#   oemdrv.sh with      a USB stick whose filesystem label is OEMDRV, holding /ks.cfg, is plugged in
#   oemdrv.sh without   the same stick, same file, label NOTOEM (control)
# The ks.cfg holds a single %pre script that prints a marker line.
set -u
MODE=${1:?with|without}
L=/srv/qubes-lab/runs/EXP-U9
ISO=$L/iso/Qubes-R4.3.2-x86_64.iso
X=$L/iso/x
TAG=${TAG:-$MODE}
INITRD=${INITRD:-$X/initrd.img}
EXTRA=${EXTRA:-}
W=$L/oemdrv-$TAG
rm -rf "$W"; mkdir -p "$W"; cd "$W" || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) mode=$MODE tag=$TAG" | tee run.info
sha256sum "$ISO" "$X/vmlinuz" "$INITRD" | tee -a run.info
cat > ks.cfg <<'EOF'
%pre
echo "EXP-U9-OEMDRV-PRE: /ks.cfg from the extra USB stick is running in the installer as uid=$(id -u) ($(id -un))" > /dev/console
%end
EOF
LABEL=OEMDRV; [ "$MODE" = without ] && LABEL=NOTOEM
dd if=/dev/zero of=stick.img bs=1M count=16 status=none
mkfs.vfat -n "$LABEL" stick.img >/dev/null
mcopy -i stick.img ks.cfg ::ks.cfg
echo "stick: label=$(blkid -o value -s LABEL stick.img) files: $(mdir -i stick.img -b :: | tr '\n' ' ')" | tee -a run.info
cat ks.cfg | tee -a run.info
grep -n "menuentry 'Install Qubes OS R4.3.2' " -A 3 "$L/iso/x/efi-grub.cfg" 2>/dev/null | tee -a run.info
DOM0ARGS="inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 plymouth.ignore-serial-consoles console=hvc0${EXTRA:+ $EXTRA}"
echo "dom0 kernel args: $DOM0ARGS" | tee -a run.info
setsid nohup timeout 420 qemu-system-x86_64 -name "exp-u9-oemdrv-$TAG" \
  -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 4 -m 6144 \
  -kernel "$X/xen" -append "console=com1 com1=115200,8n1 dom0_mem=4096M smt=off" \
  -initrd "$X/vmlinuz $DOM0ARGS,$INITRD" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$ISO",format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 \
  -device qemu-xhci,id=xhci -drive if=none,id=stick,file=stick.img,format=raw,readonly=on \
  -device usb-storage,bus=xhci.0,drive=stick,removable=on \
  -net none -serial file:serial.log -display none -no-reboot > qemu.out 2>&1 < /dev/null &
echo "qemu started"
