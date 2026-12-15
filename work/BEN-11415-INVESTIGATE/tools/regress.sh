#!/bin/sh
W=/root/completion-20261212/BEN-11415-INVESTIGATE
L=${1:?label}
cd $W
echo "label=$L dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q grub2-tools anti-evil-maid
sha256sum /etc/grub.d/19_linux_xen_tboot 2>/dev/null
grub2-mkconfig -o $W/$L-real.cfg 2> $W/$L-real.err; echo "real rc=$?"
unshare -m --propagation private sh -c "mount --bind $W/fakeboot-ben /boot && grub2-mkconfig -o $W/$L-ben.cfg" 2> $W/$L-ben.err; echo "ben-set rc=$?"
for k in real ben; do echo "== $L-$k counts"; sh $W/counts.sh $W/$L-$k.err; sha256sum $W/$L-$k.cfg; done
