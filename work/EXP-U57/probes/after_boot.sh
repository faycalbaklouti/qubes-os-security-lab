#!/bin/bash
# usage: after_boot.sh "<expected extra Xen option, or stock>" "<SWAP.log note>"
. /root/e2e/EXP-U57/u57lib.sh
want=$1
cl=$(xl info | sed -n 's/^xen_commandline *: //p')
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime=$(cut -d' ' -f1 /proc/uptime)"
echo "xen_commandline=$cl"
[ -e /boot/grub2/custom.cfg ] && bash "$D/oneshot.sh" clear > /dev/null
grub2-editenv list
ls /boot/grub2/custom.cfg 2>/dev/null && echo "custom.cfg STILL PRESENT"
if [ "$want" = stock ]; then
    case "$cl" in *spec-ctrl*|*cpufreq*) echo "NOT STOCK"; exit 1;; esac
else
    case "$cl" in *"$want"*) ;; *) echo "EXPECTED OPTION MISSING"; exit 1;; esac
fi
bash "$D/lock.sh" take "$2"
xl dmesg | grep -E 'Xen settings|Support for (HVM|PV) VMs|HWP:' | sort -u
cat /sys/kernel/mm/ksm/run
qvm-start --skip-if-running "$A" "$B"
xl list
