set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=${TAG:-}"
cat /etc/qubes-release; rpm -q qubes-release lvm2 qubes-core-dom0 qubes-dist-upgrade kernel xen-hypervisor 2>&1 | paste -sd' '
echo "## devices file"
ls -la /etc/lvm/devices/ 2>&1; cat /etc/lvm/devices/system.devices 2>&1
echo "## lvmconfig"
lvmconfig --typeconfig full devices/use_devicesfile devices/scan_lvs devices/global_filter 2>&1
echo "## running qubes: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "## volatile encryption: $(qvm-pool info vm-pool 2>/dev/null | grep ephemeral)"
qvm-run -p -u root sys-net 'dmesg | grep u25' 2>&1
TAG=${TAG:-B-window} bash /root/u25/bin/dom0-observe.sh 2>&1 | sed -n '/## pvs/,/## btrfs/p'
echo "## the lvm command qubesd's thin-pool driver runs (qubes/storage/lvm.py _init_cache_cmd), VGs other than qubes_dom0"
lvm lvs --quiet --quiet --noheadings -o vg_name,pool_lv,name,lv_size,data_percent,lv_attr,origin,lv_metadata_size,metadata_percent --units b --reportformat=json 2>&1 \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); [print("qubesd cache would get:", r["vg_name"]+"/"+r["lv_name"], r["lv_size"], r["lv_attr"]) for r in d["report"][0]["lv"] if r["vg_name"]!="qubes_dom0"]' 2>&1
echo "## qubesd journal lines about lvm since boot"
journalctl -b -u qubesd --no-pager -o short-iso 2>/dev/null | grep -i -E 'lvm|duplicate|u25|WARNING' | tail -10
