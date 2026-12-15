#!/bin/bash
echo "### 08b-f02-lvm $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
B=/root/exp-u49-ver/blobs
if [ ! -f $B/lvmpool.img ]; then
  truncate -s 128M $B/lvmpool.img
  L=$(losetup -f --show $B/lvmpool.img)
  zpool create -f -o cachefile=none -m none u49vlvm "$L"
  zpool export u49vlvm
  losetup -d "$L"
fi
q=e2e-u49v-lvm
qvm-check -q $q 2>/dev/null || qvm-create -P vm-pool --template fedora-44-xfce --label red $q
qvm-prefs $q netvm ''; qvm-prefs $q memory 400; qvm-prefs $q maxmem 600; qvm-prefs $q qrexec_timeout 600
qvm-volume info $q:private | grep -E '^(pool|vid)'
qvm-start --skip-if-running $q
qvm-run -p -u root $q 'cat > /tmp/lvmpool.img' < $B/lvmpool.img
qvm-run -p -u root $q 'dd if=/tmp/lvmpool.img of=/dev/xvdb bs=1M conv=fsync status=none; sync; echo "written from inside the qube"'
echo "--- the qube's LV while it runs:"
lvs --noheadings -o lv_name,lv_active,lv_dm_path qubes_dom0/vm-$q-private 2>&1
rm -f /run/blkid/blkid.tab
echo "--- # zpool import   (list only, qube running)"
zpool import 2>&1 | grep -E 'pool:|id:|state:|u49vlvm|dm-|mapper|zd[0-9]|ONLINE' | head -20
grep zfs_member /run/blkid/blkid.tab 2>/dev/null | sed 's/^/blkid.tab: /'
qvm-shutdown --wait --timeout 120 $q
echo "--- after qvm-shutdown:"
lvs --noheadings -o lv_name,lv_active qubes_dom0/vm-$q-private 2>&1
rm -f /run/blkid/blkid.tab
echo "--- # zpool import   (list only, qube halted)"
zpool import 2>&1 | grep -E 'pool:|id:|state:|u49vlvm|dm-|mapper|zd[0-9]|ONLINE|no pools' | head -20
qvm-remove -f $q
