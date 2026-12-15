#!/bin/bash
# The unified image's build runs "dracut --no-hostonly" inside rpmbuild, so as a normal user. Run that
# command as a normal user in a Fedora 41 container with the 90qubes-udev module of the patched RPM and
# check that the image has the hook and no devices file.
#   podman run --rm -v <dir with the patched RPM>:/rpms:ro fedora:41 bash nonroot-nohostonly.sh
set -eu
dnf -q -y install dracut kernel-core lvm2 cryptsetup systemd-udev cpio util-linux zstd >/dev/null 2>&1
rpm -q dracut lvm2 kernel-core
KVER=$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' kernel-core | head -1)
cd /
rpm2cpio /rpms/qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64.rpm | cpio -idm --quiet './usr/lib/dracut/modules.d/90qubes-udev/*' './usr/lib/udev/rules.d/00-qubes-ignore-devices.rules' './usr/lib/udev/rules.d/12-qubes-ignore-lvm-devices.rules' './usr/lib/udev/rules.d/99z-qubes-mark-ready.rules'
echo "== the module as the RPM installs it"
rpm -qlvp /rpms/qubes-core-dom0-linux-4.3.26-1.1.pr255.fc41.x86_64.rpm | grep 90qubes-udev
sha256sum /usr/lib/dracut/modules.d/90qubes-udev/*
useradd -m builder
echo "== dracut --no-hostonly as user $(id -un builder) (uid $(id -u builder))"
runuser -u builder -- dracut --no-hostonly --kver "$KVER" /home/builder/initramfs.img > /tmp/dracut.out 2>&1; echo "dracut exit status: $?"
grep -v -E 'dracut-install: .*(Permission denied|ERROR)|could not be found|not found|Skipping|skipping|cannot be|Could not|WARNING|is missing|dracut module|non-root' /tmp/dracut.out | head -10 || true
echo "dracut output lines: $(grep -c '' /tmp/dracut.out), of which about 90qubes-udev, lvm devices or the hook: $(grep -c -i -E 'qubes-udev|lvm/devices|qubes-lvm-devices' /tmp/dracut.out || true)"
echo "== in the image"
lsinitrd /home/builder/initramfs.img | grep -E 'qubes-lvm-devices|etc/lvm|00-qubes-ignore|12-qubes-ignore|99z-qubes' || echo "(nothing)"
echo NONROOT_NOHOSTONLY_DONE
