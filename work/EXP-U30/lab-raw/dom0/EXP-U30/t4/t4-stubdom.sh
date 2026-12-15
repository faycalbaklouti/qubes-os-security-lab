#!/bin/bash
# EXP-U30 T4: (a) stubdomain rootfs patch from the Qubes-Community windows-gaming-hvm guide, R4.1 section, which guide 9515
# tells readers to apply ("patch the stubdom-linux-rootfs.gz file"); (b) the per-qube alternative, the qemu-extra-args
# feature; (c) libvirt XML that the PCI options in guides 9515 and 19000 produce.
set -u
L=/root/completion-20261212/EXP-U30/t4; mkdir -p $L; cd $L
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
rpm -q xen-hvm-stubdom-linux qubes-core-dom0 xen-libs
R=/usr/libexec/xen/boot/qemu-stubdom-linux-rootfs
cp -a $R $L/qemu-stubdom-linux-rootfs.orig; sha256sum $R
rpm -V xen-hvm-stubdom-linux; echo "rpm -V before patch: exit $?"
mkhvm() { qvm-create -t fedora-44-xfce -l red "$1" --prop virt_mode=hvm --prop memory=4000 --prop maxmem=0 --prop netvm= --prop qrexec_timeout=600 >/dev/null 2>&1; echo "created $1: $(qvm-prefs $1 virt_mode) mem=$(qvm-prefs $1 memory) maxmem=$(qvm-prefs $1 maxmem) kernel=$(qvm-prefs $1 kernel)"; }
probe() { vm=$1; tag=$2
  rm -f /var/log/xen/console/guest-$vm-dm.log
  qvm-start $vm >/dev/null 2>&1; echo "---- [$tag] qvm-start $vm exit $?"
  echo "qemu -machine argument seen by the stubdomain (from its console log, init runs with set -x):"
  tr '\n' ' ' < /var/log/xen/console/guest-$vm-dm.log | grep -oE -- '-machine [^ ]+' | sort | uniq -c | sed 's/^/    /'
  grep -c 'max-ram-below-4g' /var/log/xen/console/guest-$vm-dm.log | sed 's/^/    lines mentioning max-ram-below-4g: /'
  echo "guest memory map (BIOS-e820 usable lines):"; qvm-run -p $vm 'dmesg | grep -E "BIOS-e820.*usable"' 2>&1 | sed 's/^/    /'
  qvm-shutdown --wait --timeout 120 $vm >/dev/null 2>&1
}
mkhvm gpu_e2e-u30; mkhvm e2e-u30-hvm
probe e2e-u30-hvm 'stock rootfs, no feature'

echo '########## (a) apply the community R4.1 stubdomain patch exactly as written'
rm -rf stubroot; mkdir stubroot
cp $R stubroot/stubdom-linux-rootfs.gz
cd stubroot
gunzip stubdom-linux-rootfs.gz
cpio -i -d -H newc --no-absolute-filenames < stubdom-linux-rootfs 2>/dev/null; echo "cpio extract exit $?"
rm stubdom-linux-rootfs
echo "anchor line in the shipped init: $(grep -n 'dm_args and \$kernel are separated with' init)"
python3 - <<'PY'
s = open('init').read()
snip = open('/root/completion-20261212/EXP-U30/t4/stubdom-r41-snippet.sh').read()
i = s.index('# $dm_args and $kernel are separated with')
open('init', 'w').write(s[:i] + snip + s[i:])
print('snippet inserted before the anchor line')
PY
find . -print0 | cpio --null -ov --format=newc 2>/dev/null | gzip -9 > ../stubdom-linux-rootfs
cd $L
echo "file owners inside the repacked archive: $(gzip -dc stubdom-linux-rootfs | cpio -tv 2>/dev/null | awk '{print $2}' | sort | uniq -c | tr '\n' ' ')"
mv stubdom-linux-rootfs $R; sha256sum $R
rpm -V xen-hvm-stubdom-linux; echo "rpm -V after patch: exit $?"
probe gpu_e2e-u30 'patched rootfs, qube named gpu_*'
probe e2e-u30-hvm 'patched rootfs, other HVM'
echo '### restore the packaged rootfs'
cp -a $L/qemu-stubdom-linux-rootfs.orig $R; rpm -V xen-hvm-stubdom-linux; echo "rpm -V after restore: exit $?"

echo '########## (b) per-qube alternative: qemu-extra-args feature, stock rootfs'
qvm-features e2e-u30-hvm qemu-extra-args '-machine max-ram-below-4g=3.5G'
probe e2e-u30-hvm 'stock rootfs, qemu-extra-args -machine max-ram-below-4g=3.5G'
qvm-features --unset e2e-u30-hvm qemu-extra-args

echo '########## (c) libvirt XML for the PCI options (device assigned to a halted qube, never started with it)'
dev=dom0:00_1f.3
render() { python3 - "$1" <<'PY'
import sys, qubes, re
app = qubes.Qubes()
x = app.domains[sys.argv[1]].create_config_file()
m = re.search(r'<hostdev.*?</hostdev>', x, re.S)
print(re.sub(r'\s+', ' ', m.group(0)) if m else 'no hostdev element')
PY
}
for opts in "-o permissive=True -o no_strict_reset=True" "-o permissive=True -o no-strict-reset=True"; do
  qvm-pci attach --persistent e2e-u30-hvm $dev $opts > $L/pci-attach.out 2>&1; rc=$?
  echo "---- qvm-pci attach --persistent e2e-u30-hvm $dev $opts -> exit $rc $(tr '\n' ' ' < $L/pci-attach.out | cut -c1-200)"
  qvm-pci list e2e-u30-hvm 2>&1 | sed 's/^/    /'
  echo "    libvirt: $(render e2e-u30-hvm)"
  qvm-pci detach e2e-u30-hvm $dev >/dev/null 2>&1 || qvm-pci unassign e2e-u30-hvm $dev >/dev/null 2>&1; echo "    detached: $(qvm-pci list e2e-u30-hvm | grep -c 1f.3) left"
done
echo '## done'
