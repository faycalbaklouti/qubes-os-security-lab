#!/bin/bash
# EXP-U32 dom0 helper: run the kernel-update path (kernel-install add, as the kernel RPM %posttrans does) and record
# which MMC drivers end up in the initramfs and what grub.cfg gets.  Usage: u32-kernel-update.sh <tag>
set -u
TAG=${1:?tag}
D=/root/completion-20261212/EXP-U32/$TAG
BIN=/root/completion-20261212/EXP-U32/bin
K=$(uname -r)
INITRD=/boot/initramfs-$K.img
mods() { lsinitrd "$1" | grep -E -o '[^ ]*/(mmc|sdhci|cqhci|rtsx|usb-storage|nvme|firewire|yenta)[^ ]*\.ko[^ ]*' | sort -u; }
"$BIN/u32-arm.sh" "$TAG" >/dev/null
{
echo "### EXP-U32 kernel update ($TAG)"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) kernel=$K"
echo "environment: nested Qubes OS 4.3.2 lab on the lab host, KSM on at L0"
echo; echo "### SD controller, card and loaded MMC modules"
lspci -nnk -s 00:05.0
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL | grep -E 'mmc|NAME'
lsmod | grep -E '^(mmc_block|sdhci_pci|sdhci|mmc_core|cqhci|sdhci_uhs2) '
rpm -q dracut kernel-$(uname -r | sed 's/\.x86_64$//') qubes-core-dom0-linux qubes-core-dom0-linux-kernel-install 2>&1
echo; echo "### /boot before"
ls -la --time-style=full-iso "$INITRD" /boot/grub2/grub.cfg
sha256sum "$INITRD" /boot/grub2/grub.cfg
cp -a /boot/grub2/grub.cfg "$D/grub.cfg.before"
mods "$INITRD" | sed 's/^/before: /'
echo; echo "### kernel-install add $K /boot/vmlinuz-$K (as in qubes-linux-kernel kernel.spec.in %posttrans)"
start=$(date +%s)
kernel-install -v add "$K" "/boot/vmlinuz-$K" > "$D/kernel-install.log" 2>&1
ki_rc=$?
echo "kernel-install exit=$ki_rc after $(( $(date +%s) - start )) s"
grep -E -i 'Running|plugin|dracut|grub|Generating|Found|Adding|error|warn' "$D/kernel-install.log" | head -40
end=$(date +%s)
echo; echo "### /boot after"
ls -la --time-style=full-iso "$INITRD" /boot/grub2/grub.cfg
sha256sum "$INITRD" /boot/grub2/grub.cfg
echo; echo "### storage drivers in the regenerated initramfs"
mods "$INITRD" | sed 's/^/after: /'
echo "(end of list)"
lsinitrd "$INITRD" | grep -c 'etc/lvm/devices/system.devices' | sed 's/^/system.devices entries in initramfs: /'
echo "### 00-qubes-ignore-devices.rules inside the regenerated initramfs"
lsinitrd "$INITRD" -f usr/lib/udev/rules.d/00-qubes-ignore-devices.rules 2>/dev/null | grep -n -E 'mmc|SD|xvd|loop' || echo "(rule file not found)"
lsinitrd "$INITRD" -f usr/lib/dracut/hooks/cmdline/02-qubes-pciback.sh 2>/dev/null | grep -n "re='" || echo "(no qubes-pciback hook found)"
echo; echo "### grub.cfg changes"
diff -u "$D/grub.cfg.before" /boot/grub2/grub.cfg | head -40 || true
grep -n -i -E 'mmc|u32|os-prober' /boot/grub2/grub.cfg || echo "(grub.cfg mentions nothing from the card)"
grep -E '^GRUB_DISABLE_OS_PROBER' /etc/default/grub
echo; echo "### audit during the update"
python3 "$BIN/u32-audit.py" "@$start" "@$end"
} > "$D/kernel-update.txt" 2>&1
systemctl stop u32-udevmon.service 2>/dev/null
cat "$D/kernel-update.txt"
exit "$ki_rc"
