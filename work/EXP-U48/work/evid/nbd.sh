#!/bin/bash
# Offline access to the EXP-U48 Heads VM disk (VM must be stopped): nbd.sh info | mount-boot | umount | run CMD...
set -euo pipefail
W=/srv/qubes-lab/runs/completion-20261212/EXP-U48
IMG="$W/vm/u48h.qcow2"
MNT=/mnt/exp-u48-boot
STATE="$W/vm/nbd.dev"
attach() {
  sudo modprobe nbd max_part=16 2>/dev/null || true
  for i in $(seq 8 15); do
    if [ ! -e "/sys/block/nbd$i/pid" ]; then
      sudo qemu-nbd "$@" -c "/dev/nbd$i" "$IMG"
      sleep 2
      echo "/dev/nbd$i" > "$STATE"
      echo "/dev/nbd$i"
      return 0
    fi
  done
  echo "no free nbd device" >&2
  return 1
}
detach() {
  [ -f "$STATE" ] || return 0
  sudo umount "$MNT" 2>/dev/null || true
  sudo qemu-nbd -d "$(cat "$STATE")" >/dev/null
  rm -f "$STATE"
}
case "${1:-}" in
  info)
    D=$(attach --read-only)
    trap detach EXIT
    sudo lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID "$D"
    sudo mkdir -p "$MNT"
    sudo mount -o ro,noload "${D}p2" "$MNT"
    ls -la "$MNT"
    grep -nE '^menuentry|multiboot2|module2' "$MNT/grub2/grub.cfg" | head -20
    ;;
  mount-boot)
    D=$(attach)
    sudo mkdir -p "$MNT"
    sudo mount "${D}p2" "$MNT"
    echo "mounted ${D}p2 on $MNT"
    ;;
  umount)
    sync
    detach
    echo detached
    ;;
  run)
    shift
    D=$(attach)
    trap detach EXIT
    NBD="$D" "$@"
    ;;
  *) echo "usage: nbd.sh info|mount-boot|umount|run CMD"; exit 2 ;;
esac
