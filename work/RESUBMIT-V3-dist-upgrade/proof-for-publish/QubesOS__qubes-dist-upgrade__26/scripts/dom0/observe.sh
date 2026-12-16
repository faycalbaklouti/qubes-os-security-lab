#!/bin/bash
# State of LVM device selection in dom0. Usage: observe.sh <label>
set -u
. /root/t/lib.sh
ALL=(--config 'devices/global_filter=["a|.*|"]'); pvs --devicesfile '' >/dev/null 2>&1 && ALL+=(--devicesfile '')
echo "## $1 date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r
rpm -q qubes-release lvm2 qubes-core-dom0 qubes-dist-upgrade 2>&1 | paste -sd' '
echo "## running qubes: $(qvm-ls --running --raw-list 2>&1 | paste -sd' ')"
echo "## /etc/lvm/devices"
ls -la /etc/lvm/devices/ 2>&1
cat $DF 2>&1
echo "## lvm-devices-import units: $(systemctl is-enabled lvm-devices-import.path lvm-devices-import.service 2>&1 | paste -sd' ')"
echo "## global_filter set in the LVM config: $(lvmconfig --typeconfig current 2>&1 | grep '^\s*global_filter=' || echo no)"
echo "## effective settings: $(lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1 | paste -sd' ')"
echo "## what the qubes wrote (their kernel logs)"
for q in sys-net work; do
    qvm-check -q --running "$q" 2>/dev/null && echo "$q: $(timeout 60 qvm-run -p -u root "$q" 'dmesg | grep "volume group written" | tail -1' 2>&1)"
done
echo "## dom0 block devices of those volumes"
for d in /dev/mapper/*@crypt; do [ -e "$d" ] && echo "$d"; done
losetup -l -n -O NAME,BACK-FILE 2>/dev/null | grep -E '/appvms/' || echo "(no loop device of a qube volume)"
echo "## pvs as dom0 uses LVM now"
pvs "${NH[@]}" -o pv_name,vg_name,pv_uuid 2>&1
echo "## vgs as dom0 uses LVM now"
vgs "${NH[@]}" -o vg_name,vg_uuid,pv_count,lv_count 2>&1
echo "## pvs with no devices file and an accept-all filter (every PV dom0 could scan)"
pvs "${NH[@]}" "${ALL[@]}" -o pv_name,vg_name,pv_uuid 2>&1
