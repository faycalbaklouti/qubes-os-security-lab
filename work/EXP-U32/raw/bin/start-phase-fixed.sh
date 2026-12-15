#!/bin/bash
# EXP-U32 (runs on aws4): start the "fixed" phase: make sure the lab runs, install the SD udev rule in dom0, insert
# the cards again, check normal use, then kernel update and reboot with the qubes_dom0 card left in.
cd /srv/e2e/u32 || exit 1
setsid nohup bin/phase.sh fixed \
  'kill -0 "$(cat vm/qemu.pid 2>/dev/null)" 2>/dev/null || LAB_SMP=4 LAB_MEM=10240 bin/boot-u32.sh' \
  'for i in $(seq 1 30); do timeout 20 bin/d0.sh true && break; sleep 10; done; bin/d0.sh "echo dom0 boot_id=\$(cat /proc/sys/kernel/random/boot_id)"' \
  'bin/d0.sh "tar -xf - -C /root/completion-20261212/EXP-U32 && chmod +x /root/completion-20261212/EXP-U32/bin/*; sha256sum /root/completion-20261212/EXP-U32/bin/u32-* /root/completion-20261212/EXP-U32/fix/*" < u32-stage.tar' \
  'bin/d0.sh /root/completion-20261212/EXP-U32/bin/u32-udevrule.sh fixed' \
  'SETTLE_TIMEOUT=300 SETTLE_EXTRA=20 bin/cardseq.sh c06-md-raid1.img c02-ext4-dom0-uuid-clones.img c07-luks-dom0-uuid.img c03-vfat-exfat-btrfs.img c04-lvm-vg-qubes_dom0.img' \
  'bin/normaluse.sh fixed' \
  'bin/boottest.sh fixed c09-lvm-qubes_dom0-bootinit.img' \
  >/dev/null 2>&1 < /dev/null &
echo "started phase fixed"
