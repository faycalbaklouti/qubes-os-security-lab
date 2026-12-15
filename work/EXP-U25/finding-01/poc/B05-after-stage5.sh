set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=${TAG:-}"
cat /etc/qubes-release; rpm -q qubes-release lvm2 qubes-core-dom0 qubes-dist-upgrade kernel 2>&1 | paste -sd' '
echo "## STAGE 5 lines from the upgrade log"
grep -n -E 'STAGE 5|LVM devices|vgimportdevices|lvmdevices|Added device|WARNING|ERROR' /var/log/qubes-dist-upgrade.log 2>/dev/null | tail -20
echo "## /etc/lvm/devices/system.devices"
ls -la --time-style=full-iso /etc/lvm/devices/ 2>&1; cat /etc/lvm/devices/system.devices 2>&1
echo "## lvmdevices view"
lvmdevices 2>&1
echo "## running: $(qvm-ls --running --raw-list | paste -sd' ')"
qvm-run -p -u root sys-net 'dmesg | grep u25' 2>&1
NH=--nohints; pvs --nohints >/dev/null 2>&1 || NH=
echo "## pvs $NH / vgs $NH"
pvs $NH -o pv_name,vg_name,pv_uuid 2>&1; vgs $NH -o vg_name,vg_uuid,pv_count,lv_count 2>&1
echo "## the lvm command qubesd's thin-pool driver runs, VGs other than qubes_dom0"
lvm lvs --quiet --quiet --noheadings -o vg_name,pool_lv,name,lv_size,data_percent,lv_attr,origin,lv_metadata_size,metadata_percent --units b --reportformat=json 2>&1 \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); [print("qubesd cache would get:", r["vg_name"]+"/"+r["lv_name"], r["lv_size"], r["lv_attr"]) for r in d["report"][0]["lv"] if r["vg_name"]!="qubes_dom0"]' 2>&1
