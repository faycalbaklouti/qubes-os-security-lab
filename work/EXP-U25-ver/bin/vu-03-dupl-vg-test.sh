#!/bin/bash
set -u
echo "## TAG=VU-03-DUPL-VG-TEST date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
qvm-check -q e2e-u25v-uq 2>/dev/null || qvm-create --class AppVM --template fedora-41-xfce --label blue --prop netvm="" --prop memory=500 --prop maxmem=800 e2e-u25v-uq
timeout 300 qvm-start e2e-u25v-uq && echo "baseline uq start rc=0"
qvm-shutdown --wait e2e-u25v-uq

echo "=== Case A: sys-net writes colliding VG named qubes_dom0 (different PVID) ==="
timeout 120 qvm-run -p -u root sys-net 'cat > /tmp/pv-dom0.img && swapoff -a 2>/dev/null; dd if=/tmp/pv-dom0.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo WROTE_DOM0_DIFF_PVID' < /root/ver/pv-ver-qubes-dom0.img
echo "-- pvs --nohints --"
pvs --nohints -o pv_name,vg_name,pv_uuid,vg_uuid 2>&1
echo "-- vgs (WITH hints vs --nohints) --"
vgs -o vg_name,vg_uuid,lv_count 2>&1
echo "-- lvs (without --nohints) --"
lvs --noheadings -o vg_name,lv_name 2>&1 | head -10
echo "-- test qvm-start / qvm-create / qvm-volume extend on vm-pool --"
timeout 180 qvm-start e2e-u25v-uq 2>&1; echo "CaseA start rc=$?"
qvm-shutdown --wait e2e-u25v-uq 2>&1
qvm-create --class AppVM --template fedora-41-xfce --label blue --prop netvm="" e2e-u25v-uq2 2>&1; echo "CaseA create rc=$?"
qvm-remove -f e2e-u25v-uq2 2>&1 || true

echo "=== Case B: clear LVM hints (/run/lvm/hints) AND test with SAME PVID as recorded in system.devices ==="
REC_PVID=$(awk -F'PVID=' '/vm--sys--net--volatile@crypt/{print $2}' /etc/lvm/devices/system.devices | awk '{print $1}')
echo "recorded PVID in system.devices: '$REC_PVID'"
if [ -n "$REC_PVID" ]; then
  # Format PVID with dashes for pvcreate --uuid: 6-4-4-4-4-4-6
  FMT_PVID=$(python3 -c "p='$REC_PVID'; print(f'{p[0:6]}-{p[6:10]}-{p[10:14]}-{p[14:18]}-{p[18:22]}-{p[22:26]}-{p[26:32]}')")
  echo "formatted PVID: $FMT_PVID"
  # Have sys-net create a VG named qubes_dom0 using that EXACT recorded PVID!
  timeout 120 qvm-run -p -u root sys-net "truncate -s 64M /tmp/samepvid.img && L=\$(losetup -f --show /tmp/samepvid.img) && pvcreate --config 'devices/use_devicesfile=0' -ff -y -u '$FMT_PVID' --norestorefile \$L && vgcreate --config 'devices/use_devicesfile=0' qubes_dom0 \$L && lvcreate --config 'devices/use_devicesfile=0' -an -Zn -n root -L 8M qubes_dom0 && vgchange --config 'devices/use_devicesfile=0' -an qubes_dom0 && losetup -d \$L && dd if=/tmp/samepvid.img of=/dev/xvdc bs=1M count=2 conv=notrunc,fsync oflag=direct status=none && rm -f /tmp/samepvid.img && echo WROTE_DOM0_SAME_PVID" 2>&1
  rm -f /run/lvm/hints /etc/lvm/cache/.cache
  echo "-- pvs --nohints --"
  pvs --nohints -o pv_name,vg_name,pv_uuid,vg_uuid 2>&1
  echo "-- vgs (normal, hints cleared) --"
  vgs -o vg_name,vg_uuid,lv_count 2>&1
  echo "-- test qvm-start / qvm-create / lvcreate on vm-pool --"
  timeout 180 qvm-start e2e-u25v-uq 2>&1; echo "CaseB start rc=$?"
  qvm-shutdown --wait e2e-u25v-uq 2>&1 || true
  qvm-create --class AppVM --template fedora-41-xfce --label blue --prop netvm="" e2e-u25v-uq3 2>&1; echo "CaseB create rc=$?"
  qvm-remove -f e2e-u25v-uq3 2>&1 || true
  echo "-- test direct lvcreate -V 8M -T qubes_dom0/vm-pool -n ver-test-lv --"
  lvcreate -V 8M -T qubes_dom0/vm-pool -n ver-test-lv 2>&1; echo "CaseB lvcreate rc=$?"
  lvremove -f qubes_dom0/ver-test-lv 2>/dev/null || true
fi

# Restore original benign ver_guestvg payload in sys-net
timeout 120 qvm-run -p -u root sys-net 'dd if=/rw/ver/pv.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo RESTORED_ORIG_PV'
qvm-remove -f e2e-u25v-uq 2>/dev/null || true
echo "VU-03 DONE"
