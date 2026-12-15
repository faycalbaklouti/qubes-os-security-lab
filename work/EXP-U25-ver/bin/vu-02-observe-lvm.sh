#!/bin/bash
set -u
TAG=${1:-OBSERVE}
echo "## TAG=$TAG date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
uname -r
rpm -q qubes-release lvm2 qubes-core-dom0 qubes-dist-upgrade 2>&1
echo "## running qubes"
qvm-ls --running --raw-list 2>&1 | paste -sd' '
echo "## /etc/lvm/devices/system.devices"
ls -la /etc/lvm/devices/ 2>&1 || true
cat /etc/lvm/devices/system.devices 2>&1 || true
echo "## lvmconfig"
lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1
echo "## lvmdevices"
lvmdevices 2>&1 || true
echo "## sys-net dmesg marker"
timeout 60 qvm-run -p -u root sys-net 'dmesg | grep "ver: guest PV" | tail -3' 2>&1 || true
echo "## dom0 pvs --nohints (normal)"
pvs --nohints -o pv_name,vg_name,pv_uuid 2>&1
echo "## dom0 vgs --nohints (normal)"
vgs --nohints -o vg_name,vg_uuid,pv_count,lv_count 2>&1
echo "## dom0 pvs --nohints --devicesfile '' (unfiltered ground truth)"
pvs --nohints --devicesfile '' -o pv_name,vg_name,pv_uuid 2>&1
echo "## exact qubesd thin-pool lvs JSON command (non-qubes_dom0 VGs)"
lvm lvs --quiet --quiet --noheadings -o vg_name,pool_lv,name,lv_size,data_percent,lv_attr,origin,lv_metadata_size,metadata_percent --units b --reportformat=json 2>&1 | python3 -c '
import json, sys
raw = sys.stdin.read()
try:
    d = json.loads(raw)
    rows = d["report"][0]["lv"]
    other = [r for r in rows if r["vg_name"] != "qubes_dom0"]
    print(f"total_lvs={len(rows)} non_dom0_lvs={len(other)}")
    for r in other:
        print("  NON_DOM0_LV:", r["vg_name"], r["lv_name"], r["lv_size"], r["lv_attr"])
except Exception as e:
    print("JSON_ERR:", e, raw[:400])
'
