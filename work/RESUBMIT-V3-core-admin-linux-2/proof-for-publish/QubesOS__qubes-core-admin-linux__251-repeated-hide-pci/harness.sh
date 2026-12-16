#!/bin/bash
# usage (inside fedora:41, trees in /src-stock, /src-pr, /src-reverted): harness.sh
set -u
dnf install -y -q dracut pciutils usbguard grep gawk cpio findutils > /out/prep.log 2>&1 || { echo "PREP FAILED"; tail -5 /out/prep.log; exit 1; }
rpm -q dracut | tee /out/dracut-version.txt
cases=("" "rd.qubes.hide_pci=00:1f.2" "rd.qubes.hide_pci=00:1f.2,00:1f.3" "rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3" "rd.qubes.hide_pci" "rd.qubes.hide_pci rd.qubes.hide_pci=00:1f.3" "rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci" "rd.qubes.hide_pci=rd.qubes.hide_pci" "rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=zz" "rd.qubes.hide_pci=zz rd.qubes.hide_pci=00:1f.3")
probes=("rd.qubes.hide_pci" "rd.qubes.hide_pci=rd.qubes.hide_pci" "rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci")
for arm in stock pr reverted; do
  rm -rf /usr/lib/dracut/modules.d/90qubes-pciback
  cp -r /src-$arm/dracut/modules.d/90qubes-pciback /usr/lib/dracut/modules.d/
  mkdir -p /etc/usbguard/rules.d /etc/usbguard/IPCAccessControl.d /usr/lib/systemd/system/usbguard.service.d
  cp /src-$arm/system-config/qubes-usbguard.conf /etc/usbguard/qubes-usbguard.conf
  cp /src-$arm/system-config/usbguard.service /usr/lib/systemd/system/usbguard.service.d/30_qubes.conf
  touch /etc/usbguard/rules.d/02-qubes.conf
  img=/out/initramfs-$arm-nohostonly.img
  dracut --no-hostonly --no-kernel --force $img > /out/dracut-$arm.log 2>&1; echo "== $arm: dracut exit=$? $(du -h $img | cut -f1)"
  echo "   hook sha256: $(sha256sum /src-$arm/dracut/modules.d/90qubes-pciback/qubes-pciback.sh | cut -c1-16)"
  lsinitrd $img | grep -E "qubes-pciback|dracut-getargs|dracut-util|/bin/grep|dracut-lib.sh" | awk '{print "   " $NF}'
  root=/tmp/root-$arm; rm -rf $root; mkdir -p $root; (cd $root && lsinitrd --unpack $img >/dev/null 2>&1)
  hook=$(cd $root && find . -name '*qubes-pciback.sh' -path '*cmdline*' | head -1); echo "   hook in image: $hook"
  sed -n '/^manual_pcidevs=/,/Bogus PCI device list/p' $root/$hook > $root/test-lines.sh
  for c in "${cases[@]}"; do
    mkdir -p $root/etc/cmdline.d; rm -f $root/etc/cmdline.d/*.conf; [ -n "$c" ] && echo "$c" > $root/etc/cmdline.d/99-test.conf
    res=$(chroot $root /bin/bash -c '. /lib/dracut-lib.sh; warn() { echo "WARN"; }; die() { echo "DIE"; exit 1; }; HIDE_PCI=""; . /test-lines.sh; echo "HIDE_PCI=[$(echo $HIDE_PCI)]"' 2>&1 | tr '\n' ' ')
    printf '   %-55s -> %s\n' "[$c]" "$res"
  done
  if [ $arm = stock ]; then
    echo "   what dracut's helpers return (same library in all three images):"
    for c in "${probes[@]}"; do
      rm -f $root/etc/cmdline.d/*.conf; echo "$c" > $root/etc/cmdline.d/99-test.conf
      res=$(chroot $root /bin/bash -c '. /lib/dracut-lib.sh; a=$(getarg rd.qubes.hide_pci); echo "getarg rc=$? [${a//$'"'"'\n'"'"'/|}]"; b=$(getargs rd.qubes.hide_pci); echo "getargs rc=$? [${b//$'"'"'\n'"'"'/|}]"' 2>&1 | tr '\n' ' ')
      printf '   %-55s -> %s\n' "[$c]" "$res"
    done
  fi
done
