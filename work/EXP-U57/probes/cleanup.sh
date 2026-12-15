#!/bin/bash
. /root/e2e/EXP-U57/u57lib.sh
for q in "$A" "$B"; do
    qvm-shutdown --wait --force "$q" 2>/dev/null
    qvm-remove -y "$q"
done
qvm-check "$A" 2>&1; qvm-check "$B" 2>&1
echo "== grub"
ls /boot/grub2/custom.cfg 2>&1
grub2-editenv list
grep -c 'u57' /boot/grub2/grub.cfg
echo "== xen cmdline"
xl info | sed -n 's/^xen_commandline *: //p'
echo "== hwp request"
for c in 0 2 4 6 8 10; do xenpm get-cpufreq-para $c | grep -E 'configured|energy|desired|turbo' | tr -s ' ' | tr '\n' ' '; echo; done
echo "== rpm -V"
rpm -V xen-hypervisor xen-libs qubes-core-dom0 grub2-common grub2-efi-x64 2>&1; echo "rpm -V exit $?"
echo "== ksm"
cat /sys/kernel/mm/ksm/run
xl list
rpm -V xen-hypervisor > /dev/null 2>&1 && v=clean || v=CHANGED
bash "$D/lock.sh" release "final stock arm done on boot $(cat /proc/sys/kernel/random/boot_id); host stock (GRUB saved_entry unchanged, no custom.cfg, no next_entry, HWP request and turbo at stock, xen-hypervisor rpm -V $v); qubes e2e-exp-u57-a/b removed; e2e-u33f-blk (idle since its lane's END at 23:12) was stopped by the first EXP-U57 reboot at 03:37 and is left halted"
fuser -v /root/e2e/LOCK 2>&1 | tail -n +2
tail -2 /root/e2e/SWAP.log
