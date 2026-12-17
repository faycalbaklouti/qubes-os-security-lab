#!/bin/bash
echo "### flags-in-rules $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q systemd-udev lvm2 device-mapper qubes-core-dom0-linux qubes-utils zfs
echo "--- every rule or helper in dom0 that names either flag"
grep -rIn -E "DISABLE_DISK_RULES_FLAG|DISABLE_PERSISTENT_STORAGE_RULES_FLAG" /usr/lib/udev /etc/udev 2>/dev/null | cut -c1-230
echo "--- how many block devices udev knows, and how many carry each flag"
total=0; dmflag=0; psflag=0; psonly=0; uninit=0
for d in /sys/class/block/*; do
    total=$((total+1))
    p=$(udevadm info --query=property --path="$d" 2>/dev/null)
    a=$(echo "$p" | grep -c '^DM_UDEV_DISABLE_DISK_RULES_FLAG=1$')
    b=$(echo "$p" | grep -c '^UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1$')
    [ "$a" = 1 ] && dmflag=$((dmflag+1))
    [ "$b" = 1 ] && psflag=$((psflag+1))
    [ "$b" = 1 ] && [ "$a" = 0 ] && { psonly=$((psonly+1)); echo "persistent-only: $d"; }
done
echo "block devices: $total; DM flag: $dmflag; persistent-storage flag: $psflag; persistent-storage flag without the DM flag: $psonly"
echo "FLAGS_DONE"
