#!/bin/bash
# EXP-U30 T4b: rerun of T4 parts (a) and (b); the first run could not start 4000 MB HVMs ("Not enough memory").
# 3700 MB is above 3.5 GiB, so max-ram-below-4g=3.5G moves part of the guest RAM above 4 GiB (visible in BIOS-e820).
set -u
L=/root/completion-20261212/EXP-U30/t4; cd $L
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
qvm-shutdown --wait --timeout 180 sys-usb >/dev/null 2>&1; echo "lab-only: sys-usb shut down to free memory"
for v in gpu_e2e-u30 e2e-u30-hvm; do qvm-prefs $v memory 3700; echo "$v memory=$(qvm-prefs $v memory) maxmem=$(qvm-prefs $v maxmem) virt_mode=$(qvm-prefs $v virt_mode)"; done
xl info | grep -E 'total_memory|free_memory'
R=/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs
probe() { vm=$1; tag=$2
  rm -f /var/log/xen/console/guest-$vm-dm.log
  qvm-start $vm > $L/start-$vm.out 2>&1; echo "---- [$tag] qvm-start $vm exit $? $(tail -1 $L/start-$vm.out)"
  echo "    stubdomain console log: $(ls /var/log/xen/console/ | grep -- "$vm" | tr '\n' ' ')"
  echo "    -machine arguments passed to qemu: $(tr '\n' ' ' < /var/log/xen/console/guest-$vm-dm.log 2>/dev/null | grep -oE -- '-machine [^ ]+' | sort -u | tr '\n' ' ')"
  echo "    lines with max-ram-below-4g: $(grep -c 'max-ram-below-4g' /var/log/xen/console/guest-$vm-dm.log 2>/dev/null)"
  echo "    guest BIOS-e820 usable ranges:"; qvm-run -p $vm 'dmesg | grep -E "BIOS-e820.*usable"' 2>&1 | sed 's/^/      /'
  qvm-shutdown --wait --timeout 180 $vm >/dev/null 2>&1
}
probe e2e-u30-hvm 'stock rootfs, no feature'
echo '########## (a) community R4.1 stubdomain patch, as written (same steps as T4)'
rm -rf stubroot2; mkdir stubroot2; cp $R stubroot2/stubdom-linux-rootfs.gz; cd stubroot2
gunzip stubdom-linux-rootfs.gz; cpio -i -d -H newc --no-absolute-filenames < stubdom-linux-rootfs 2>/dev/null; rm stubdom-linux-rootfs
python3 - <<'PY'
s = open('init').read(); snip = open('/root/completion-20261212/EXP-U30/t4/stubdom-r41-snippet.sh').read()
i = s.index('# $dm_args and $kernel are separated with'); open('init', 'w').write(s[:i] + snip + s[i:]); print('snippet inserted')
PY
find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > ../stubdom-linux-rootfs; cd $L
mv stubdom-linux-rootfs $R; rpm -V xen-hvm-stubdom-linux; echo "rpm -V after patch: exit $?"
probe gpu_e2e-u30 'patched rootfs, qube named gpu_*'
probe e2e-u30-hvm 'patched rootfs, other HVM'
cp -a $L/qemu-stubdom-linux-rootfs.orig $R; rpm -V xen-hvm-stubdom-linux; echo "rpm -V after restore: exit $?"
echo '########## (b) per-qube alternative: qemu-extra-args, stock rootfs'
qvm-features e2e-u30-hvm qemu-extra-args '-machine max-ram-below-4g=3.5G'
probe e2e-u30-hvm 'stock rootfs, qemu-extra-args -machine max-ram-below-4g=3.5G'
qvm-features --unset e2e-u30-hvm qemu-extra-args
for v in gpu_e2e-u30 e2e-u30-hvm; do qvm-remove -f $v >/dev/null 2>&1; done; echo "test HVMs removed: $(qvm-ls --raw-list | grep -cE 'e2e-u30')"
qvm-start sys-usb >/dev/null 2>&1; echo "sys-usb restarted: $(qvm-ls --raw-data --fields STATE sys-usb)"
echo '## done'
