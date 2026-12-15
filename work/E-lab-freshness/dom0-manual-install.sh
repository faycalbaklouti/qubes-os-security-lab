#!/bin/bash
# Fallback for qubes.ReceiveUpdates vchan failure: pull the RPMs that qubes-dom0-update
# already downloaded in sys-net (dom0-initiated qrexec), verify, install.
set -u
D=/root/completion-20261212/rpms; mkdir -p $D; cd $D
for p in kernel kernel-devel kernel-modules kernel-qubes-vm; do
  f=$p-6.18.66-2.qubes.fc41.x86_64.rpm
  qvm-run --no-gui -p sys-net "cat /var/lib/qubes/dom0-updates/packages/$f" </dev/null > $f || { echo COPY_FAIL $f; exit 1; }
done
sha256sum *.rpm
sha256sum -c - <<'S' || { echo SHA_FAIL; exit 1; }
cbd6016bfc1119d000bff1492e5b4eb187f1d325c7a01bccd1a7beaaad2675bf  kernel-6.18.66-2.qubes.fc41.x86_64.rpm
7752a15d0be680e72485a3e229fbb3db13a9c5e731ab741650fa197658b5be0c  kernel-devel-6.18.66-2.qubes.fc41.x86_64.rpm
7825286a3762874d21d31acd9a4f45c748300fb2c604fff46764d2924f1882ae  kernel-modules-6.18.66-2.qubes.fc41.x86_64.rpm
e255d24f0712c27a7c1a9ab94a71ae6af2dda0b7b6c2d1cd4bc0667e90a53a98  kernel-qubes-vm-6.18.66-2.qubes.fc41.x86_64.rpm
S
rpm -Kv *.rpm
for f in *.rpm; do rpm -K $f | grep -q "digests signatures OK" || { echo SIG_FAIL $f; exit 1; }; done
echo SIG_OK
dnf -y --setopt=localpkg_gpgcheck=1 install ./*.rpm; echo DNF_RC=$?
rpm -q kernel kernel-qubes-vm kernel-modules kernel-devel
ls -la /boot | grep -E "vmlinuz|initramfs"
grep -E "^menuentry|^\s+multiboot2|^\s+module2 /vmlinuz" /boot/grub2/grub.cfg 2>/dev/null | head -8
ls -la /var/lib/qubes/vm-kernels/
qubes-prefs default_kernel
