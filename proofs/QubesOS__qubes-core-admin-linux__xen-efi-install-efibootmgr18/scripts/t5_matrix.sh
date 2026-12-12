#!/bin/bash
. /root/t/t_common.sh
hdr "PHASE 5: same real NVRAM, three real efibootmgr/libefivar builds x shipped/patched plugin (add, from a pristine ESP state)"
NEW=$(cat /root/t/NEWKVER); OLD=6.11.4-301.fc41.x86_64
A=https://archives.fedoraproject.org/pub/archive/fedora/linux/releases
mkdir -p /root/old && cd /root/old
for r in "f35 35 efibootmgr-16-11.fc35 efivar-libs-37-17.fc35" "f36 36 efibootmgr-16-12.fc36 efivar-libs-38-2.fc36"; do
  set -- $r; [ -d $1 ] && continue; mkdir $1
  for p in $3 $4; do curl -sSfLo $1/$p.rpm $A/$2/Everything/x86_64/os/Packages/e/$p.x86_64.rpm; (cd $1 && rpm2cpio $p.rpm | cpio -idm --quiet); done
  mkdir -p $1/bin; printf '#!/bin/sh\nLD_LIBRARY_PATH=/root/old/%s/usr/lib64 exec /root/old/%s/usr/sbin/efibootmgr "$@"\n' $1 $1 > $1/bin/efibootmgr; chmod +x $1/bin/efibootmgr
done
E=/boot/efi/EFI/qubes
cp $E/xen.cfg /root/xen.cfg.full
sed "/^\[$NEW\]/,\$d; s/^default=.*/default=$OLD/" /root/xen.cfg.full > /root/xen.cfg.pristine
pristine() { cp /root/xen.cfg.pristine $E/xen.cfg; rm -f $E/vmlinuz-$NEW $E/initramfs-$NEW.img; }
for v in "efibootmgr-16-11.fc35+efivar-libs-37-17.fc35:/root/old/f35/bin" "efibootmgr-16-12.fc36+efivar-libs-38-2.fc36:/root/old/f36/bin" "$(rpm -q efibootmgr)+$(rpm -q efivar-libs):/usr/sbin"; do
  name=${v%%:*}; dir=${v##*:}
  echo; echo "=== $name"
  PATH=$dir:$PATH efibootmgr -v | grep -E '^(BootCurrent|Boot000A)'
  for s in shipped fixed; do
    pristine
    PATH=$dir:$PATH sh -x /root/t/$s-90-xen-efi.install add $NEW /boot/efi/x /lib/modules/$NEW/vmlinuz > /tmp/tr 2>&1; rc=$?
    e=$(grep -m1 '^+ EFI_DIR=' /tmp/tr)
    if grep -q "^\[$NEW\]" $E/xen.cfg && [ -e $E/vmlinuz-$NEW ]; then res="UPDATED ($(grep ^default= $E/xen.cfg))"; else res="NOT updated ($(grep ^default= $E/xen.cfg))"; fi
    printf '%-8s exit=%s %s -> xen.cfg %s\n' $s $rc "$e" "$res"
  done
done
cp /root/xen.cfg.full $E/xen.cfg; cp /boot/vmlinuz-$NEW /boot/initramfs-$NEW.img $E/
echo; echo "restored full xen.cfg: $(grep -c '^\[' $E/xen.cfg) sections, $(grep ^default= $E/xen.cfg)"; ls -1 $E
