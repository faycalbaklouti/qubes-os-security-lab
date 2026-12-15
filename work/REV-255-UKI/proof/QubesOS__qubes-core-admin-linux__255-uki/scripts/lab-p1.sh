#!/bin/bash
# REV-255-UKI lab prep 1: current kernel + GRUB EFI from signature-checked RPMs (stock qubes-core-dom0-linux)
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh
echo "## host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
$D0 'mkdir -p /root/r255 && echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"'
for f in kernel-6.18.66-2.qubes.fc41.x86_64.rpm grub2-efi-x64-2.06-8.fc41.x86_64.rpm grub2-efi-x64-modules-2.06-8.fc41.noarch.rpm; do
  $D0 "cat > /root/r255/$f" < $W/build/official/$f
done
$D0 'cd /root/r255 && sha256sum *.rpm && rpm -K *.rpm && df -h /boot / | tail -2 &&
  dnf install -y --disablerepo="*" ./kernel-6.18.66-2.qubes.fc41.x86_64.rpm ./grub2-efi-x64-2.06-8.fc41.x86_64.rpm ./grub2-efi-x64-modules-2.06-8.fc41.noarch.rpm 2>&1 | tail -15;
  rpm -q kernel grub2-efi-x64 grub2-efi-x64-modules qubes-core-dom0-linux;
  ls -la /boot/ | grep -E "vmlinuz|initramfs|uki"; ls -la /boot/efi/EFI/qubes/; df -h /boot | tail -1;
  grep -E "^menuentry|^submenu" /boot/grub2/grub.cfg | head; grep -c "^\s*menuentry" /boot/grub2/grub.cfg'
echo P1_DONE
