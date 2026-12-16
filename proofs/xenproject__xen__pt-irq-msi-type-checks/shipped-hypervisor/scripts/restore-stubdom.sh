#!/bin/bash
# restore-stubdom.sh: put the original Qubes stub domain images back (rpm -V clean) and restart sys-usb,
# so the next 02 runs use the stock device model images without the test program
set -u
L=<lab>; D0=$L/d0
timeout 900 $D0 'bash -s' <<'EOF'
set -e
cd /root/lab
for f in qemu-stubdom-linux-rootfs qemu-stubdom-linux-full-rootfs; do
  cp -a orig-$f /usr/libexec/xen/boot/$f
done
sha256sum /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs /usr/libexec/xen/boot/qemu-stubdom-linux-full-rootfs
if rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full; then echo RPM_V_STUBDOM_CLEAN; else echo RPM_V_STUBDOM_CHANGED; fi
qvm-shutdown --wait --timeout 180 sys-usb || true
qvm-start sys-usb
xl list | grep -E 'Domain-0|sys-usb'
EOF
echo "ARM_STAGED=stock-stubdom $(date -u +%FT%TZ)"
