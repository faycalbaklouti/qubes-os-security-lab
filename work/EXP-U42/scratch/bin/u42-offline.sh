#!/bin/bash
set -euo pipefail
W=${WORK:-/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch}
IMG=${IMG:-$W/vm/u42.qcow2}
ACTION=${1:?collect|labfix}
OUT=$W/logs/offline-$ACTION
mkdir -p "$OUT"
echo "## offline $ACTION host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) img=$IMG"
if [ -f "$W/vm/qemu.pid" ] && kill -0 "$(cat "$W/vm/qemu.pid")" 2>/dev/null; then
  echo "VM still running, refusing" >&2
  exit 1
fi
if sudo dmsetup ls | grep -q '^qubes_dom0-'; then
  echo "host already has qubes_dom0 dm devices, refusing" >&2
  sudo dmsetup ls | grep '^qubes_dom0-' >&2
  exit 1
fi
sudo modprobe nbd max_part=16
N=""
for d in /dev/nbd1[0-5]; do
  if [ "$(cat /sys/block/$(basename $d)/size)" = 0 ]; then N=$d; break; fi
done
[ -n "$N" ] || { echo "no free nbd" >&2; exit 1; }
M=$(mktemp -d)
cleanup() {
  set +e
  sync
  for mp in "$M/root/boot/efi" "$M/root/boot" "$M/root" "$M/esp" "$M/boot"; do
    mountpoint -q "$mp" && sudo umount "$mp"
  done
  sudo vgchange --devices /dev/mapper/u42crypt -an qubes_dom0 >/dev/null 2>&1
  [ -e /dev/mapper/u42crypt ] && sudo cryptsetup luksClose u42crypt
  sudo qemu-nbd -d "$N" >/dev/null 2>&1
  sudo rm -f /etc/lvm/backup/qubes_dom0 /etc/lvm/archive/qubes_dom0_*.vg
  rmdir "$M/root" "$M/esp" "$M/boot" "$M" 2>/dev/null
  echo "## cleanup done: $(sudo dmsetup ls | grep -c '^qubes_dom0-' || true) qubes_dom0 dm devices left"
}
trap cleanup EXIT
if [ "$ACTION" = collect ]; then
  sudo qemu-nbd -r -c "$N" "$IMG"
else
  sudo qemu-nbd -c "$N" "$IMG"
fi
sleep 2
sudo partprobe "$N" 2>/dev/null || true
sleep 1
lsblk -o NAME,SIZE,FSTYPE,PARTTYPENAME,PARTUUID,UUID,LABEL "$N"
sudo sfdisk -d "$N"
mkdir -p "$M/esp" "$M/boot" "$M/root"
RO=""
[ "$ACTION" = collect ] && RO="--readonly"
echo -n qubeslab | sudo cryptsetup luksOpen $RO "${N}p3" u42crypt --key-file -
sudo cryptsetup luksDump "${N}p3" | grep -E 'Version|Cipher|cipher|PBKDF|Key:|sector|UUID' | head -20
sudo vgchange --devices /dev/mapper/u42crypt -ay qubes_dom0
sudo lvs --devices /dev/mapper/u42crypt -o lv_name,vg_name,lv_size,pool_lv
MO="ro"
[ "$ACTION" = labfix ] && MO="rw"
if [ "$ACTION" = collect ]; then
  sudo mount -o ro,noload /dev/mapper/qubes_dom0-root "$M/root"
  sudo mount -o ro,noload "${N}p2" "$M/boot"
else
  sudo mount -o rw /dev/mapper/qubes_dom0-root "$M/root"
  sudo mount -o rw "${N}p2" "$M/boot"
fi
sudo mount -o $MO "${N}p1" "$M/esp"
R=$M/root
if [ "$ACTION" = collect ]; then
  {
    echo "=== ESP tree (partition 1) ==="
    sudo find "$M/esp" -ls | sed "s|$M/esp|ESP|"
    echo "=== ESP sha256 ==="
    sudo find "$M/esp" -type f -exec sha256sum {} + | sed "s|$M/esp|ESP|" | sort -k2
    echo "=== ESP EFI/qubes/grub.cfg ==="
    sudo cat "$M/esp/EFI/qubes/grub.cfg"
    echo "=== ESP startup.nsh ==="
    sudo cat "$M/esp/startup.nsh" 2>&1 || true
    echo "=== /boot tree (partition 2) ==="
    sudo ls -la "$M/boot" "$M/boot/grub2" "$M/boot/efi" 2>&1
    echo "=== /boot sha256 ==="
    sudo sha256sum "$M"/boot/xen* "$M"/boot/vmlinuz* "$M"/boot/initramfs* "$M/boot/grub2/grub.cfg" "$M/boot/grub2/grubenv" 2>&1 | sed "s|$M/boot|BOOT|"
    echo "=== /boot/grub2/grub.cfg (menu entries) ==="
    sudo grep -nE 'menuentry|multiboot2|module2|search --no-floppy|insmod|chainloader|set root|configfile' "$M/boot/grub2/grub.cfg"
    echo "=== /etc/default/grub ==="
    sudo cat "$R/etc/default/grub"
    echo "=== /etc/fstab ==="
    sudo cat "$R/etc/fstab"
    echo "=== /etc/crypttab ==="
    sudo cat "$R/etc/crypttab" 2>&1
    echo "=== /etc/lvm/devices/system.devices ==="
    sudo cat "$R/etc/lvm/devices/system.devices" 2>&1
    echo "=== kernel-install plugins ==="
    sudo ls -la "$R/usr/lib/kernel/install.d" "$R/etc/kernel/install.d" 2>&1
    sudo cat "$R/usr/lib/kernel/install.conf" "$R/etc/kernel/install.conf" 2>/dev/null | grep -v '^#' || true
    echo "=== /etc/grub.d ==="
    sudo ls -la "$R/etc/grub.d"
    echo "=== dracut config ==="
    sudo ls -la "$R/etc/dracut.conf.d" "$R/usr/lib/dracut/dracut.conf.d" 2>&1
    echo "=== pristine records from kickstart %post ==="
    for f in "$R"/root/u42-pristine/*; do echo "--- $(basename "$f") ---"; sudo cat "$f"; done
    echo "=== ks-post logs ==="
    sudo cat "$R/root/ks-post-nochroot-u42.log" 2>&1 | tail -40
    sudo grep -vE '^\+ (cp|find|sha256sum|lsblk|rpm)' "$R/root/ks-post-u42.log" 2>&1 | tail -40
    echo "=== anaconda logs: bootloader & efibootmgr ==="
    sudo grep -hE 'efibootmgr|grub2-install|grub2-mkconfig|gen_grub_cfgstub|efi_config|write_config|bootloader|kernel-install' "$R"/var/log/anaconda/storage.log "$R"/var/log/anaconda/program.log "$R"/var/log/anaconda/anaconda.log 2>/dev/null | head -60
    echo "=== boot RPMs (installed) ==="
    sudo grep -E '^(xen-hypervisor|xen-|grub2-|efibootmgr|efivar|kernel-|qubes-core-dom0-linux|dracut-|lvm2-|fwupd|shim|microcode_ctl|systemd-[0-9]|systemd-udev|anaconda)' "$R/root/u42-pristine/rpms.txt" | sort
  } > "$OUT/inventory.txt" 2>&1
  echo "INVENTORY_WRITTEN $OUT/inventory.txt $(wc -l < "$OUT/inventory.txt") lines"
  sudo mkdir -p "$OUT/esp-copy"
  sudo cp -a "$M/esp/EFI/qubes/grub.cfg" "$OUT/esp-copy/EFI_qubes_grub.cfg"
  sudo cp -a "$M/boot/grub2/grub.cfg" "$OUT/esp-copy/boot_grub2_grub.cfg"
  sudo cp -a "$R/etc/default/grub" "$OUT/esp-copy/etc_default_grub"
  sudo chown -R "$(id -u):$(id -g)" "$OUT"
else
  echo "=== labfix (lab transport only) ==="
  sudo ln -sf /dev/null "$R/etc/systemd/system/initial-setup.service"
  sudo mkdir -p "$R/etc/systemd/system/getty.target.wants"
  sudo ln -sf /usr/lib/systemd/system/serial-getty@.service "$R/etc/systemd/system/getty.target.wants/serial-getty@hvc1.service"
  sudo ls -la "$R/etc/systemd/system/initial-setup.service" "$R/etc/systemd/system/getty.target.wants/" 2>&1
  [ -e "$R/etc/default/grub.u42-orig" ] || sudo cp -a "$R/etc/default/grub" "$R/etc/default/grub.u42-orig"
  sudo sed -i 's/ console=none//g; s/"console=none /"/g' "$R/etc/default/grub"
  sudo grep -E '^GRUB_CMDLINE' "$R/etc/default/grub"
  [ -e "$M/boot/grub2/grub.cfg.u42-orig" ] || sudo cp -a "$M/boot/grub2/grub.cfg" "$M/boot/grub2/grub.cfg.u42-orig"
  sudo sed -i 's/ console=none//g' "$M/boot/grub2/grub.cfg"
  sudo grep -nE 'multiboot2' "$M/boot/grub2/grub.cfg" | head -3
  echo "LABFIX_DONE"
fi
