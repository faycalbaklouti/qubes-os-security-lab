#!/bin/bash
# Add the probe and a command loop to both Qubes stub-domain rootfs images (backups kept), attach the
# MSI-only AHCI to sys-net, and restart sys-net and sys-usb so their stub domains boot the new images.
set -e
L=<lab>; D0=$L/d0
timeout 120 $D0 'mkdir -p /root/lab && cat > /root/lab/dmprobe && chmod 755 /root/lab/dmprobe && sha256sum /root/lab/dmprobe' < $L/dmprobe
timeout 600 $D0 'bash -s' <<'EOF'
set -e
cd /root/lab
cat > hook.sh <<'HOOK'
( set +e +x
  while :; do
    c=$(xenstore-read data/probecmd 2>/dev/null)
    if [ -n "$c" ]; then
      xenstore-rm data/probecmd
      o=$(/bin/dmprobe $c 2>&1)
      echo "LAB-PROBE $c => $o"
      xenstore-write data/probeout "$o"
    fi
    sleep 1
  done ) &
HOOK
for f in qemu-stubdom-linux-rootfs qemu-stubdom-linux-full-rootfs; do
  src=/usr/libexec/xen/boot/$f
  [ -f orig-$f ] || cp -a $src orig-$f
  rm -rf rootfs-$f && mkdir rootfs-$f && cd rootfs-$f
  zcat ../orig-$f | cpio -idm --quiet
  install -m 0755 ../dmprobe bin/dmprobe
  python3 - <<'PY'
import pathlib
init = pathlib.Path("init")
text = init.read_text()
anchor = "echo 1 > /proc/sys/vm/overcommit_memory\n"
assert text.count(anchor) == 1, "anchor not found once"
init.write_text(text.replace(anchor, anchor + "\n" + pathlib.Path("../hook.sh").read_text() + "\n"))
print("init patched")
PY
  find . | cpio -o -H newc --quiet | gzip -9 > ../new-$f
  cd ..
  install -m 0444 new-$f $src
  sha256sum orig-$f $src
done
rpm -V xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full 2>&1 | head -4 || true
lspci -k -s 00:12.0; lspci -k -s 00:1f.2; cat /sys/bus/pci/devices/0000:00:12.0/irq
qvm-pci attach --persistent -o no-strict-reset=True sys-net dom0:00_12.0 2>&1 || true
qvm-pci list | grep -E "00_12.0" | grep -v "any device"
qvm-shutdown --wait --timeout 180 sys-usb sys-net 2>&1 | tail -2
qvm-start sys-net 2>&1 | tail -2; qvm-start sys-usb 2>&1 | tail -2
xl list
qvm-pci list | grep -E "00_1[012].0" | grep -v "any device"
EOF
