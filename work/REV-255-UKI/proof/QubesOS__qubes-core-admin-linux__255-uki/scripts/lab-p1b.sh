#!/bin/bash
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh
cd $W/build/official
for f in kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm; do
  [ -s $f ] || curl -sS --retry 3 -fL -o $f https://yum.qubes-os.org/r4.3/security-testing/host/fc41/rpm/$f
done
podman run --rm -v $W:/work:Z fedora:41 bash -c 'rpm --import /work/keys/RPM-GPG-KEY-qubes-4.3-primary; rpm -K /work/build/official/kernel-modules*.rpm; mkdir -p /work/build/grubefi && cd /work/build/grubefi && rpm2cpio /work/build/official/grub2-efi-x64-2.06-8.fc41.x86_64.rpm | cpio -idm --quiet && rpm2cpio /work/build/official/grub2-efi-x64-modules-2.06-8.fc41.noarch.rpm | cpio -idm --quiet && find . -maxdepth 4 -name "*.efi" -o -maxdepth 4 -name "grub.cfg" | head; chown -R 1000:1000 /work/build/grubefi'
for f in kernel-modules*6.18.66-2*.rpm; do $D0 "cat > /root/r255/$f" < $f; done
$D0 'cd /root/r255 && rpm -K kernel-*.rpm && dnf install -y --disablerepo="*" ./kernel-6.18.66-2.qubes.fc41.x86_64.rpm ./kernel-modules*6.18.66-2*.rpm 2>&1 | tail -8;
  rpm -q kernel kernel-modules; ls -la /boot/ | grep -E "vmlinuz|initramfs"; lsinitrd /boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img | grep -E "etc/lvm|qubes-udev|hostname"; grep -E "^\s*menuentry " /boot/grub2/grub.cfg | cut -c1-140'
echo P1B_DONE
