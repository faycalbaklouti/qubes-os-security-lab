#!/bin/bash
# REV-255-UKI step S1: build the three no-hostonly UKIs (stock, patched, revert) and set the cmdline option
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh
echo "## host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
for f in $W/build/patched/*.rpm $W/build/official/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm $W/build/official/qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm; do
  $D0 "cat > /root/r255/$(basename $f)" < $f
done
for s in swap mkuki setarg evidence qubetest; do $D0 "cat > /root/r255/$s.sh && chmod 0755 /root/r255/$s.sh" < $W/bin/dom0-$s.sh; done
$D0 'cd /root/r255 && sha256sum qubes-core-dom0-linux*.rpm && rpm -K qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm'
echo "=== patched build"
$D0 'bash /root/r255/swap.sh patched'
echo "=== dracut --print-cmdline with the patched module"
$D0 'dracut --print-cmdline 2>&1 | tee /root/r255/print-cmdline-patched.txt; grep -o "rd.qubes.lvm_device=[^ ]*" /root/r255/print-cmdline-patched.txt | tr "\n" " " | sed "s/ $//" > /root/r255/lvm-device-args.txt; echo; echo "ARGS: $(cat /root/r255/lvm-device-args.txt)"; cat /etc/lvm/devices/system.devices'
$D0 'bash /root/r255/mkuki.sh patched'
echo "=== reverted build"
$D0 'bash /root/r255/swap.sh revert && dracut --print-cmdline 2>&1 | tee /root/r255/print-cmdline-revert.txt; echo'
$D0 'bash /root/r255/mkuki.sh revert'
echo "=== stock build"
$D0 'bash /root/r255/swap.sh stock'
$D0 'bash /root/r255/mkuki.sh stock'
echo "=== cmdline option on"
$D0 'bash /root/r255/setarg.sh on; grep -n -E "chainloader|module2 .*vmlinuz" /boot/grub2/grub.cfg | head -4 | cut -c1-400'
$D0 'grep -o "\$menuentry_id_option '"'"'[^'"'"']*'"'"'" /boot/grub2/grub.cfg | sort -u'
echo S1_DONE
