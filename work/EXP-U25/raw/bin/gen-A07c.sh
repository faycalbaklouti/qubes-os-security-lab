#!/bin/bash
set -eu
cd /srv/qubes-lab/runs/EXP-U25
{
echo 'set -u'
echo 'echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) $(rpm -q lvm2 qubes-core-dom0)"'
echo 'qvm-kill e2e-u25-p2 2>/dev/null; D=/dev/sdc; lsblk -o NAME,SIZE,TYPE $D'
echo 'echo "## variant (a): a VG written by a qube is visible when the user sets up the second disk"'
echo 'pvs --nohints -o pv_name,vg_name 2>&1 | grep -v WARNING'
echo 'echo -n qubeslab | cryptsetup -q luksFormat --type luks2 $D - && echo -n qubeslab | cryptsetup open $D u25data-luks --key-file -'
echo 'pvcreate /dev/mapper/u25data-luks 2>&1 | grep -v WARNING; vgcreate u25data /dev/mapper/u25data-luks 2>&1 | grep -v WARNING; lvcreate -T -n poolhd0 -l 90%FREE u25data 2>&1 | grep -v WARNING | tail -1'
echo 'echo "devices file after setup: $(ls /etc/lvm/devices/system.devices 2>&1)"'
echo 'qvm-pool add u25lvm lvm_thin -o volume_group=u25data -o thin_pool=poolhd0 2>&1; qvm-pool info u25lvm 2>&1 | grep -E "^(name|driver|volume_group|thin_pool)"'
echo 'qvm-create --class AppVM --template fedora-44-xfce --label green -P u25lvm --prop netvm="" --prop memory=500 --prop maxmem=800 e2e-u25-lvmq 2>&1; qvm-volume info e2e-u25-lvmq:private 2>&1 | grep -E "^(pool|vid)"'
echo 'timeout 400 qvm-start e2e-u25-lvmq 2>&1; echo "start of e2e-u25-lvmq before the guest VG: rc=$?"; qvm-shutdown --wait e2e-u25-lvmq 2>&1'
echo 'timeout 300 qvm-start --skip-if-running e2e-u25-vol 2>&1'
python3 bin/mkplant.py blobs/pv-u25data.img e2e-u25-vol volatile
echo 'echo "## dom0 lvm now"; pvs --nohints -o pv_name,vg_name,vg_uuid 2>&1 | grep -v "WARNING: Not using\|prefers device"; vgs --nohints 2>&1 | grep -v "WARNING: Not using\|prefers device"'
echo 'echo "## qubesd thin-pool cache command"; lvm lvs --quiet --quiet --noheadings -o vg_name,pool_lv,name,lv_size --units b --reportformat=json 2>&1 | python3 -c "import json,sys; d=json.load(sys.stdin); [print(\"cache:\", r[\"vg_name\"]+\"/\"+r[\"lv_name\"], r[\"lv_size\"]) for r in d[\"report\"][0][\"lv\"] if r[\"vg_name\"]==\"u25data\"]" 2>&1'
echo 'echo "## qube operations on the secondary pool while the guest VG is visible"'
echo 'timeout 400 qvm-start e2e-u25-lvmq 2>&1; echo "start rc=$?"'
echo 'qvm-create --class AppVM --template fedora-44-xfce --label green -P u25lvm --prop netvm="" e2e-u25-lvmq2 2>&1; echo "create rc=$?"'
echo 'qvm-shutdown --wait e2e-u25-lvmq 2>&1; qvm-volume info e2e-u25-lvmq:private 2>&1 | head -4'
echo 'journalctl -u qubesd --since "-8min" --no-pager -o short-iso 2>/dev/null | grep -i -E "u25data|lvm|multiple|duplicate|StoragePool|Error" | tail -15'
echo 'echo "## the guest goes away (volatile discarded)"'
echo 'qvm-kill e2e-u25-vol 2>&1; sleep 5; timeout 400 qvm-start e2e-u25-lvmq 2>&1; echo "start after the guest stopped: rc=$?"; qvm-shutdown --wait e2e-u25-lvmq 2>&1'
} > logs-gen/A07c.sh
wc -c logs-gen/A07c.sh
