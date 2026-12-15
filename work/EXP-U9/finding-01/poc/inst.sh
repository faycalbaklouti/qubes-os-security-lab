#!/bin/bash
# Unattended install of the official Qubes-R4.3.2-x86_64.iso in a throwaway KVM VM.
#   inst.sh stock     the installer as shipped
#   inst.sh patched   the installer with the patched /usr/share/anaconda/post-scripts/50-qubes.ks
# Both runs add one extra post-script (99-exp-u9-report.ks) that prints the RPM keyring of the
# freshly installed system to the console at the very end of the installation.
set -u
MODE=${1:?stock|patched}
L=/srv/qubes-lab/runs/EXP-U9
ISO=$L/iso/Qubes-R4.3.2-x86_64.iso
X=$L/iso/x
W=$L/inst-$MODE
rm -rf "$W"; mkdir -p "$W/oem" "$W/upd/usr/share/anaconda/post-scripts"
cd "$W" || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) mode=$MODE" | tee run.info
sha256sum "$ISO" | tee -a run.info

# boot files from the ISO
if [ ! -s "$X/xen" ]; then
  mkdir -p "$X"
  xorriso -osirrox on -indev "$ISO" -extract /images/pxeboot/xen.gz "$X/xen.gz" -extract /images/pxeboot/vmlinuz "$X/vmlinuz" -extract /images/pxeboot/initrd.img "$X/initrd.img" >/dev/null 2>&1
  chmod u+w "$X"/*; gzip -dc "$X/xen.gz" > "$X/xen"
fi
sha256sum "$X/xen.gz" "$X/vmlinuz" "$X/initrd.img" | tee -a run.info

# updates image: files laid over the installer environment
cat > upd/usr/share/anaconda/post-scripts/99-exp-u9-report.ks <<'EOF'
%post
{
echo "EXP-U9-REPORT-BEGIN"
rpm -q qubes-release anaconda-core | sed 's/^/EXP-U9-PKG: /'
rpm -q gpg-pubkey --qf 'EXP-U9-KEY: %{VERSION}-%{RELEASE} %{SUMMARY}\n'
echo "EXP-U9-REPORT-END"
} 2>&1 | tee /boot/exp-u9-keys.txt > /dev/console
%end
EOF
if [ "$MODE" = patched ]; then
  cp "$L/patch/50-qubes.ks" upd/usr/share/anaconda/post-scripts/50-qubes.ks
fi
(cd upd && find . | cpio -o -H newc --quiet | gzip -9 > ../oem/updates.img)
echo "updates.img contents:" | tee -a run.info
gzip -dc oem/updates.img | cpio -t --quiet | tee -a run.info
for f in upd/usr/share/anaconda/post-scripts/*.ks; do echo "--- $f"; cat "$f"; done | tee -a run.info

# kickstart: nothing about keys in it
cat > oem/ks.cfg <<'EOF'
text
firstboot --disable
zerombr
clearpart --all --initlabel
keyboard --vckeymap=us --xlayouts='us'
lang en_US.UTF-8
timezone UTC --utc
bootloader --location=mbr --boot-drive=sda
rootpw <redacted>
user --name=user --groups=wheel,qubes --plaintext --password exp-u9-throwaway
ignoredisk --only-use=sda
autopart --type=thinp --encrypted --passphrase=<redacted>
poweroff

%packages
@^qubes-xfce
%end
EOF
mke2fs -q -t ext4 -L QUBES_OEM -d oem -F oem-part.ext4 64M
dd if=/dev/zero of=oem.img bs=1M count=67 status=none
printf 'label: gpt\nstart=2048, size=131072, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4\n' | sfdisk -q oem.img
dd if=oem-part.ext4 of=oem.img bs=512 seek=2048 conv=notrunc status=none
rm -f oem-part.ext4
qemu-img create -q -f qcow2 disk.qcow2 60G

DOM0ARGS="inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64 inst.ks=hd:LABEL=QUBES_OEM:/ks.cfg inst.updates=hd:LABEL=QUBES_OEM:/updates.img inst.text console=hvc0 plymouth.ignore-serial-consoles"
echo "dom0 kernel args: $DOM0ARGS" | tee -a run.info
setsid nohup timeout 7200 qemu-system-x86_64 -name "exp-u9-$MODE" \
  -machine q35,kernel-irqchip=split,accel=kvm -cpu host,+vmx -smp 6 -m 8192 \
  -kernel "$X/xen" -append "console=com1 com1=115200,8n1 loglvl=all dom0_mem=6144M smt=off" \
  -initrd "$X/vmlinuz $DOM0ARGS,$X/initrd.img" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file=disk.qcow2,format=qcow2,if=none,id=hd0,cache=unsafe -device scsi-hd,bus=scsi0.0,drive=hd0 \
  -drive file=oem.img,format=raw,if=none,id=oem0,readonly=on -device scsi-hd,bus=scsi0.0,drive=oem0 \
  -drive file="$ISO",format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 \
  -net none -serial file:serial.log -display none -no-reboot \
  -qmp unix:qmp.sock,server=on,wait=off > qemu.out 2>&1 < /dev/null &
echo "qemu started"
