#!/bin/bash
echo "### dm-rules $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -qf /usr/lib/udev/rules.d/10-dm.rules /usr/lib/udev/rules.d/11-dm-lvm.rules /usr/lib/udev/rules.d/13-dm-disk.rules
echo "--- 10-dm.rules (lines without comments)"
grep -n -v -E '^\s*(#|$)' /usr/lib/udev/rules.d/10-dm.rules
echo "--- 11-dm-lvm.rules (lines without comments)"
grep -n -v -E '^\s*(#|$)' /usr/lib/udev/rules.d/11-dm-lvm.rules
echo "--- 13-dm-disk.rules lines 10-20"
sed -n '10,20p' /usr/lib/udev/rules.d/13-dm-disk.rules
echo "DM_RULES_DONE"
