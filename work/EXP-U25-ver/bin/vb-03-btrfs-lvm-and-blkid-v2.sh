#!/bin/bash
set -u
echo "## TAG=VB-03-V2-BTRFS-LVM-AND-BLKID date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q lvm2 qubes-core-dom0 dracut util-linux

wait_qrexec() {
  local vm="$1" i
  for i in $(seq 1 120); do
    if [ -S "/var/run/qubes/qrexec.$vm" ] && timeout 15 qvm-run -p -u root "$vm" 'true' >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  echo "WARN: qrexec wait timed out for $vm" >&2
  return 1
}
stop_vm() {
  local vm="$1"
  qvm-shutdown --wait --timeout 120 "$vm" 2>/dev/null || qvm-kill "$vm" 2>/dev/null || true
  udevadm settle; sleep 1
}

qvm-check -q e2e-u25v-bvol 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm="" --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 e2e-u25v-bvol
timeout 600 qvm-start --skip-if-running e2e-u25v-bvol
wait_qrexec e2e-u25v-bvol

write_guest_blob() {
  local blob="$1"
  timeout 120 qvm-run -p -u root e2e-u25v-bvol 'cat > /tmp/blob.img' < "/root/ver/$blob"
  timeout 120 qvm-run -p -u root e2e-u25v-bvol 'swapoff -a 2>/dev/null || true; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo "GUEST_WROTE_OK"'
}

mkdir -p /root/ver-sec
rm -f /root/ver-sec/sec-disk.img /root/ver-sec/sec-disk2.img
truncate -s 4G /root/ver-sec/sec-disk.img
truncate -s 1G /root/ver-sec/sec-disk2.img
SECLOOP=$(losetup -f --show /root/ver-sec/sec-disk.img)
SECLOOP2=$(losetup -f --show /root/ver-sec/sec-disk2.img)
echo -n "verpass" | cryptsetup luksFormat -q --batch-mode "$SECLOOP" -
echo -n "verpass" | cryptsetup open "$SECLOOP" ver-sec-luks -
echo -n "verpass" | cryptsetup luksFormat -q --batch-mode "$SECLOOP2" -
echo -n "verpass" | cryptsetup open "$SECLOOP2" ver-sec-luks2 -
udevadm settle

echo "============================================================"
echo "=== EXP-U25-03 ARM 1: BASELINE (fresh Btrfs, no system.devices) ==="
echo "============================================================"
rm -f /etc/lvm/devices/system.devices
ls -la /etc/lvm/devices/ 2>&1 || true
write_guest_blob pv-ver-guestvg.img
echo "-- dom0 pvs --nohints (before secondary pool) --"
pvs --nohints -o pv_name,vg_name,pv_uuid 2>&1
echo "-- secondary storage setup per docs (pvcreate/vgcreate/lvcreate -T) while guest VG visible --"
pvcreate -ff -y /dev/mapper/ver-sec-luks 2>&1
echo "devices file after pvcreate: $(ls -la /etc/lvm/devices/system.devices 2>&1)"
vgcreate ver_secpool /dev/mapper/ver-sec-luks 2>&1
lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1
qvm-pool add verlvm lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm="" --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 e2e-u25v-lvmq 2>&1
timeout 600 qvm-start e2e-u25v-lvmq 2>&1
echo "start lvmq before colliding VG: rc=$?"
wait_qrexec e2e-u25v-lvmq
stop_vm e2e-u25v-lvmq

echo "-- guest writes colliding VG named ver_secpool onto its own /dev/xvdc --"
write_guest_blob pv-ver-secpool.img
echo "-- dom0 pvs/vgs now --"
pvs --nohints -o pv_name,vg_name,vg_uuid 2>&1
vgs --nohints 2>&1
echo "-- try qvm-start, qvm-create, qvm-volume extend on secondary pool --"
timeout 120 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM1 start rc=$?"
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm="" e2e-u25v-lvmq2 2>&1; echo "ARM1 create rc=$?"
qvm-volume extend e2e-u25v-lvmq:private 2500M 2>&1; echo "ARM1 extend rc=$?"

echo "-- stop guest (volatile discarded) -> secondary pool recovers --"
stop_vm e2e-u25v-bvol
timeout 600 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM1 start after guest stopped rc=$?"
wait_qrexec e2e-u25v-lvmq
stop_vm e2e-u25v-lvmq

# Control (variant b): no guest VG visible during pvcreate -> lvm auto-creates system.devices
qvm-remove -f e2e-u25v-lvmq 2>&1 || true
qvm-pool remove verlvm 2>&1 || true
vgremove -ff -y ver_secpool 2>&1 || true
pvremove -ff -y /dev/mapper/ver-sec-luks 2>&1 || true

echo "============================================================"
echo "=== EXP-U25-03 CONTROL B: no guest VG at pvcreate time ==="
echo "============================================================"
rm -f /etc/lvm/devices/system.devices
pvcreate -ff -y /dev/mapper/ver-sec-luks 2>&1
cat /etc/lvm/devices/system.devices 2>&1 || true
pvremove -ff -y /dev/mapper/ver-sec-luks 2>&1 || true
rm -f /etc/lvm/devices/system.devices

echo "============================================================"
echo "=== EXP-U25-03 ARM 2: FIXED (empty system.devices pre-created at install) ==="
echo "============================================================"
echo "-- check A: empty file via touch --"
mkdir -p /etc/lvm/devices && touch /etc/lvm/devices/system.devices
lvmdevices --check 2>&1; echo "touch lvmdevices --check rc=$?"
rm -f /etc/lvm/devices/system.devices
echo "-- check B: empty file via lvmdevices --refresh --update --"
lvmdevices --refresh --update 2>&1; echo "lvmdevices --refresh --update rc=$?"
cat /etc/lvm/devices/system.devices
lvmdevices --check 2>&1; echo "lvmdevices --check rc=$?"

timeout 600 qvm-start e2e-u25v-bvol
wait_qrexec e2e-u25v-bvol
write_guest_blob pv-ver-guestvg.img
echo "-- dom0 pvs with empty system.devices while guest VG present --"
pvs --nohints 2>&1
echo "-- secondary pool setup while guest VG present --"
pvcreate -ff -y /dev/mapper/ver-sec-luks 2>&1
vgcreate ver_secpool /dev/mapper/ver-sec-luks 2>&1
lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1
echo "-- /etc/lvm/devices/system.devices after setup --"
cat /etc/lvm/devices/system.devices
qvm-pool add verlvm lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm="" --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 e2e-u25v-lvmq 2>&1

echo "-- guest writes colliding VG named ver_secpool --"
write_guest_blob pv-ver-secpool.img
echo "-- dom0 pvs/vgs now --"
pvs --nohints -o pv_name,vg_name,vg_uuid 2>&1
vgs --nohints 2>&1
echo "-- qvm-start, qvm-create, qvm-remove on secondary pool while colliding guest VG active --"
timeout 600 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM2 start rc=$?"
wait_qrexec e2e-u25v-lvmq
timeout 120 qvm-run -p e2e-u25v-lvmq 'echo ARM2_LVMQ_OK' 2>&1
stop_vm e2e-u25v-lvmq
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm="" e2e-u25v-lvmq2 2>&1; echo "ARM2 create rc=$?"
qvm-remove -f e2e-u25v-lvmq2 2>&1; echo "ARM2 remove rc=$?"

echo "-- MUST-KEEP-WORKING: extend secondary VG with a second LUKS PV --"
pvcreate -ff -y /dev/mapper/ver-sec-luks2 2>&1
vgextend ver_secpool /dev/mapper/ver-sec-luks2 2>&1
echo "-- system.devices after vgextend --"
cat /etc/lvm/devices/system.devices
lvmdevices --check 2>&1; echo "lvmdevices --check after vgextend rc=$?"
vgreduce ver_secpool /dev/mapper/ver-sec-luks2 2>&1
pvremove -ff -y /dev/mapper/ver-sec-luks2 2>&1
lvmdevices --deldev /dev/mapper/ver-sec-luks2 2>&1 || true

echo "============================================================"
echo "=== EXP-U25-03 ARM 3: REVERTED (remove system.devices -> fails again) ==="
echo "============================================================"
rm -f /etc/lvm/devices/system.devices
echo "-- colliding guest VG still active in e2e-u25v-bvol --"
pvs --nohints -o pv_name,vg_name,vg_uuid 2>&1
timeout 120 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM3 start rc=$?"
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm --prop netvm="" e2e-u25v-lvmq2 2>&1; echo "ARM3 create rc=$?"

echo "============================================================"
echo "=== EXP-U25-04 CHECK: dracut-style blkid opens running qube loops ==="
echo "============================================================"
rm -f /run/blkid/blkid.tab /etc/blkid/blkid.tab
ROOTDEV=$(findmnt -no SOURCE /)
echo "dom0 root dev: $ROOTDEV"
ROOTUUID=$(blkid -p -s UUID -o value "$ROOTDEV" 2>/dev/null || blkid -s UUID -o value "$ROOTDEV")
echo "dom0 root UUID: $ROOTUUID"
echo "-- running qube loop devices --"
losetup -l -n -O NAME,BACK-FILE | grep e2e-u25v-bvol
echo "-- blkid.tab before --"
ls -la /run/blkid/blkid.tab /etc/blkid/blkid.tab 2>&1 || true
blkid -u filesystem -o export -- "$ROOTDEV" >/dev/null 2>&1 || true
echo "-- blkid.tab after dracut-style blkid -u filesystem -o export -- $ROOTDEV --"
cat /run/blkid/blkid.tab /etc/blkid/blkid.tab 2>/dev/null | grep -E 'loop|LVM2_member|btrfs' | head -20 || echo "(none)"
echo "-- check UUID lookup integrity --"
blkid -U "$ROOTUUID" 2>&1
findfs "UUID=$ROOTUUID" 2>&1

echo "=== Cleanup VB-03-V2 ==="
stop_vm e2e-u25v-bvol
qvm-remove -f e2e-u25v-bvol 2>/dev/null || true
qvm-remove -f e2e-u25v-lvmq 2>/dev/null || true
qvm-pool remove verlvm 2>/dev/null || true
vgremove -ff -y ver_secpool 2>/dev/null || true
pvremove -ff -y /dev/mapper/ver-sec-luks 2>/dev/null || true
cryptsetup close ver-sec-luks 2>/dev/null || true
cryptsetup close ver-sec-luks2 2>/dev/null || true
losetup -d "$SECLOOP" "$SECLOOP2" 2>/dev/null || true
rm -rf /root/ver-sec
echo "VB-03-V2 DONE $(date -u +%FT%TZ)"
