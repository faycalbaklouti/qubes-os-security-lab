#!/bin/bash
# rename the test VG to qubes_dom0 by rewriting its metadata (vgrename refuses while dom0's own /dev/qubes_dom0 exists)
set -eux
D=/dev/sdb
cd /root/r255
vgcfgbackup --devices "$D" -f r255test.vg r255test
sed -e 's/^r255test {/qubes_dom0 {/' -e 's/vgcfgbackup --devices \/dev\/sdb -f r255test.vg r255test/renamed for the REV-255-UKI test/' r255test.vg > qubes_dom0.vg
diff r255test.vg qubes_dom0.vg || true
vgcfgrestore --devices "$D" -f qubes_dom0.vg qubes_dom0
pvs --devices "$D" -o pv_name,pv_uuid,vg_name,vg_uuid
lvs --devices "$D" -o lv_name,vg_name,lv_size,lv_active qubes_dom0
set +x
echo "== system.devices after (must be unchanged):"; sha256sum /etc/lvm/devices/system.devices
echo "== dom0's normal LVM view (devices file in use):"; pvs -o pv_name,vg_name,pv_uuid; vgs
echo PREP_TESTDISK_DONE
