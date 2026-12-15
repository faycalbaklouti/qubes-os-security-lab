#!/bin/bash
# Offline changes to the Heads VM disk, as by someone holding the disk (VM must be stopped).
# tamper.sh save-state NAME | apply CASE | restore NAME
set -euo pipefail
W=/srv/qubes-lab/runs/completion-20261212/EXP-U48
MNT=/mnt/exp-u48-boot
K=vmlinuz-6.18.64-1.qubes.fc41.x86_64
I=initramfs-6.18.64-1.qubes.fc41.x86_64.img
cd "$W"
action="$1"; arg="${2:-}"
./nbd.sh mount-boot >/dev/null
D=$(cat vm/nbd.dev)
trap './nbd.sh umount >/dev/null' EXIT
case "$action" in
  save-state)
    sudo tar -C "$MNT" -cpf "$W/state-$arg-boot.tar" .
    sudo sha256sum "$MNT"/kexec* "$MNT/grub2/grub.cfg" "$MNT/$K" "$MNT/$I" "$MNT/xen-4.19.6.gz" > "$W/state-$arg-sums.txt"
    sudo cryptsetup luksHeaderBackup "${D}p3" --header-backup-file "$W/state-$arg-luks-header.img"
    sudo chown "$(id -u):$(id -g)" "$W/state-$arg-boot.tar" "$W/state-$arg-luks-header.img"
    echo "saved state $arg"; cat "$W/state-$arg-sums.txt"
    ;;
  restore)
    sudo find "$MNT" -mindepth 1 -maxdepth 1 ! -name lost+found -exec rm -rf {} +
    sudo tar -C "$MNT" -xpf "$W/state-$arg-boot.tar"
    sudo sha256sum "$MNT"/kexec* "$MNT/grub2/grub.cfg" "$MNT/$K" "$MNT/$I" "$MNT/xen-4.19.6.gz" | diff - "$W/state-$arg-sums.txt" && echo "boot files match state $arg"
    ;;
  restore-luks)
    sudo cryptsetup luksHeaderRestore -q "${D}p3" --header-backup-file "$W/state-$arg-luks-header.img"
    sudo cryptsetup luksDump "${D}p3" | grep -E '^(Label|Epoch|	Seqid)' || true
    echo "LUKS header restored from state $arg"
    ;;
  apply)
    case "$arg" in
      grubcfg) echo '# EXP-U48 tamper test: one added comment line' | sudo tee -a "$MNT/grub2/grub.cfg" >/dev/null ;;
      xencmd) sudo sed -i '0,/smt=off/s//smt=on/' "$MNT/grub2/grub.cfg"; sudo grep -m1 -n 'smt=on' "$MNT/grub2/grub.cfg" ;;
      xen) printf '\0' | sudo tee -a "$MNT/xen-4.19.6.gz" >/dev/null ;;
      kernel) printf '\0' | sudo tee -a "$MNT/$K" >/dev/null ;;
      initramfs) sudo dd if=/dev/zero bs=512 count=1 status=none | sudo tee -a "$MNT/$I" >/dev/null ;;
      initramfs-trigger)
        sudo dd if=/dev/zero bs=512 count=1 status=none | sudo tee -a "$MNT/$I" >/dev/null
        printf 'Upgrade: kernel-6.18.66-2.qubes.fc41.x86_64\nUPDATE_INITRAMFS_PACKAGE="dracut"\n' | sudo tee "$MNT/kexec_package_trigger_post.txt" >/dev/null
        ;;
      newfile) echo 'EXP-U48 tamper test: added file' | sudo tee "$MNT/extra-file.cfg" >/dev/null ;;
      luks-label) sudo cryptsetup config --label EXP-U48-TAMPER "${D}p3"; sudo cryptsetup luksDump "${D}p3" | grep -E '^(Label|Epoch)' ;;
      *) echo "unknown case $arg"; exit 2 ;;
    esac
    echo "applied $arg"
    sudo sha256sum "$MNT"/kexec* "$MNT/grub2/grub.cfg" "$MNT/$K" "$MNT/$I" "$MNT/xen-4.19.6.gz" 2>/dev/null | diff - "$W/state-A-sums.txt" || true
    sudo ls -la "$MNT" | head -40
    ;;
  *) echo "usage: tamper.sh save-state NAME | apply CASE | restore NAME | restore-luks NAME"; exit 2 ;;
esac
