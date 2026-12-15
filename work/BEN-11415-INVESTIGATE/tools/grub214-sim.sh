#!/bin/sh
W=/root/completion-20261212/BEN-11415-INVESTIGATE
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sed -e '/^version_test_numeric ()/,/^}/d; /^version_test_gt ()/,/^}/d; /^version_find_latest ()/,/^}/d' /usr/share/grub/grub-mkconfig_lib > $W/lib-without-helpers
grep -c -E '^version_(test_numeric|test_gt|find_latest) \(\)' $W/lib-without-helpers
sed -e "s#^\. \"/usr/share/grub/grub-mkconfig_lib\"#. \"$W/lib-without-helpers\"#" /etc/grub.d/19_linux_xen_tboot > $W/19_linux_xen_tboot.grub214-sim
grep -n 'lib-without-helpers' $W/19_linux_xen_tboot.grub214-sim
GRUB_DEVICE=/dev/mapper/qubes_dom0-root GRUB_DEVICE_BOOT=/dev/sda2 grub_probe=/usr/sbin/grub2-probe sh $W/19_linux_xen_tboot.grub214-sim > /dev/null 2> $W/grub214-sim.err
echo "exit status=$?"
cat $W/grub214-sim.err | head -5
