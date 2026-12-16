#!/bin/bash
# forum-guides T4c: guest memory map of a 3700 MB HVM, stock vs the qemu-extra-args feature (root dmesg; T4b read it as user)
set -u
L=/root/completion-20261212/forum-guides/t4; cd $L
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
rpm -V xen-hvm-stubdom-linux; echo "rpm -V xen-hvm-stubdom-linux (stock rootfs): exit $?"
V=test-e820
qvm-create -t fedora-44-xfce -l red $V --prop virt_mode=hvm --prop memory=3700 --prop maxmem=0 --prop netvm= --prop qrexec_timeout=600 >/dev/null 2>&1
echo "$V: $(qvm-prefs $V virt_mode) memory=$(qvm-prefs $V memory) maxmem=$(qvm-prefs $V maxmem)"
probe() { tag=$1
  qvm-start $V > $L/start-e820.out 2>&1; echo "---- [$tag] qvm-start exit $?"
  echo "    -machine arguments passed to qemu: $(tr '\n' ' ' < /var/log/xen/console/guest-$V-dm.log | grep -oE -- "-machine [^ ]+" | sort -u | tr '\n' ' ')"
  qvm-run -u root -p $V 'dmesg | grep -E "BIOS-e820.*usable"; free -m | head -2' 2>&1 | sed 's/^/    /'
  qvm-shutdown --wait --timeout 180 $V >/dev/null 2>&1
}
probe 'stock, no feature'
qvm-features $V qemu-extra-args '-machine max-ram-below-4g=3.5G'
probe 'stock rootfs + qemu-extra-args -machine max-ram-below-4g=3.5G'
qvm-remove -f $V >/dev/null 2>&1; echo "removed $V: $(qvm-check $V 2>&1)"
echo '## done'
