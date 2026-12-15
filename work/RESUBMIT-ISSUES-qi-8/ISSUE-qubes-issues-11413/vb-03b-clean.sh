#!/bin/bash
set -u
echo "## TAG=VB-03B-CLEANUP-CHECKS date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"

echo "=== 0. Check losetup -l -n behavior on an unbound loop ==="
T_IMG=/tmp/ver-lo-test.img; truncate -s 4M "$T_IMG"
L=$(losetup -f --show "$T_IMG")
echo "bound: $(losetup -l -n "$L" 2>&1) (lines=$(losetup -l -n "$L" 2>/dev/null | wc -l))"
losetup -d "$L"
echo "detached stdout: [$(losetup -l -n "$L" 2>&1)] rc=$? lines=$(losetup -l -n "$L" 2>/dev/null | wc -l)"
rm -f "$T_IMG"
# Check current qvm-block and loops
echo "current qvm-block:"; qvm-block list 2>&1
echo "current losetup -l:"; losetup -l 2>&1

wait_qrexec() {
  local vm="$1" i
  for i in $(seq 1 120); do
    if [ -S "/var/run/qubes/qrexec.$vm" ] && timeout 15 qvm-run -p -u root "$vm" 'true' >/dev/null 2>&1; then
      return 0
    fi
    sleep 2
  done
  return 1
}
stop_vm() {
  local vm="$1"
  qvm-shutdown --wait --timeout 120 "$vm" 2>/dev/null || qvm-kill "$vm" 2>/dev/null || true
  udevadm settle; sleep 1
}

echo "=== 1. EXP-U25-03 ARM 1 clean verification (start, extend 2560M, create, recovery) ==="
rm -f /etc/lvm/devices/system.devices /run/lvm/hints
qvm-check -q e2e-u25v-bvol 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm="" --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 e2e-u25v-bvol
timeout 600 qvm-start --skip-if-running e2e-u25v-bvol && wait_qrexec e2e-u25v-bvol
timeout 120 qvm-run -p -u root e2e-u25v-bvol 'cat > /tmp/blob.img && swapoff -a 2>/dev/null || true; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo WROTE_GUESTVG' < /root/ver/pv-ver-guestvg.img

mkdir -p /root/ver-sec2; rm -f /root/ver-sec2/sec.img; truncate -s 4G /root/ver-sec2/sec.img
SECLOOP=$(losetup -f --show /root/ver-sec2/sec.img)
echo -n "verpass" | cryptsetup luksFormat -q --batch-mode "$SECLOOP" -
echo -n "verpass" | cryptsetup open "$SECLOOP" ver-sec2-luks -
udevadm settle
pvcreate -ff -y /dev/mapper/ver-sec2-luks 2>&1
ls -la /etc/lvm/devices/system.devices 2>&1 || true
vgcreate ver_secpool /dev/mapper/ver-sec2-luks 2>&1
lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1
qvm-pool add verlvm2 lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm2 --prop netvm="" --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 e2e-u25v-lvmq 2>&1
timeout 600 qvm-start e2e-u25v-lvmq && wait_qrexec e2e-u25v-lvmq && echo "baseline lvmq start OK"
stop_vm e2e-u25v-lvmq
echo "lvmq state after stop: $(qvm-ls --raw-data --fields name,state e2e-u25v-lvmq)"

echo "-- guest writes colliding ver_secpool VG --"
timeout 120 qvm-run -p -u root e2e-u25v-bvol 'cat > /tmp/blob2.img && swapoff -a 2>/dev/null || true; dd if=/tmp/blob2.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo WROTE_SECPOOL' < /root/ver/pv-ver-secpool.img
echo "-- /run/lvm/hints before start --"
cat /run/lvm/hints 2>&1 | head -20 || true
echo "-- try 1: qvm-start while /run/lvm/hints may be warm --"
timeout 180 qvm-start e2e-u25v-lvmq 2>&1; RC1=$?; echo "ARM1_TRY1 start rc=$RC1"
if [ "$RC1" -eq 0 ]; then
  wait_qrexec e2e-u25v-lvmq || true
  stop_vm e2e-u25v-lvmq
  echo "-- /run/lvm/hints after try 1 --"
  cat /run/lvm/hints 2>&1 | head -20 || true
  echo "-- try 2: qvm-start again --"
  timeout 180 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM1_TRY2 start rc=$?"
  stop_vm e2e-u25v-lvmq
fi
echo "-- try qvm-volume extend 2560MiB (2684354560B, multiple of 512) --"
qvm-volume extend e2e-u25v-lvmq:private 2684354560 2>&1; echo "ARM1 extend rc=$?"
echo "-- try qvm-create --"
qvm-create --class AppVM --template fedora-44-xfce --label green -P verlvm2 --prop netvm="" e2e-u25v-lvmq2 2>&1; echo "ARM1 create rc=$?"
echo "-- try qvm-start after hints invalidated by create --"
timeout 180 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM1_POST_CREATE start rc=$?"

echo "-- stop colliding guest -> recovery check --"
stop_vm e2e-u25v-bvol
timeout 600 qvm-start e2e-u25v-lvmq 2>&1; echo "ARM1 recovery start rc=$?"
wait_qrexec e2e-u25v-lvmq && echo "RECOVERY_QREXEC_OK"
stop_vm e2e-u25v-lvmq

echo "=== 2. EXP-U25-04 FIXED CHECK (strip [/root], test blkid cache + forged dom0 Btrfs UUID + dracut) ==="
timeout 600 qvm-start e2e-u25v-bvol && wait_qrexec e2e-u25v-bvol
ROOTDEV=$(findmnt -no SOURCE / | sed 's/\[.*\]$//')
ROOTUUID=$(blkid -p -s UUID -o value "$ROOTDEV")
echo "dom0 root dev: $ROOTDEV"
echo "dom0 root UUID: $ROOTUUID"
echo "-- have guest create a Btrfs filesystem with dom0's EXACT root UUID on /dev/xvdc --"
timeout 120 qvm-run -p -u root e2e-u25v-bvol "swapoff -a 2>/dev/null || true; mkfs.btrfs -f -U '$ROOTUUID' /dev/xvdc >/dev/null 2>&1 && echo FORGED_BTRFS_UUID_OK || (mkfs.ext4 -F -U '$ROOTUUID' /dev/xvdc >/dev/null 2>&1 && echo FORGED_EXT4_UUID_OK)"
echo "-- running qube loops --"
losetup -l -n -O NAME,BACK-FILE | grep e2e-u25v-bvol
rm -f /run/blkid/blkid.tab /etc/blkid/blkid.tab
echo "-- run blkid (default scan, as dracut/libblkid calls without -p) --"
blkid 2>&1 | grep -E 'loop|luks' | head -20
echo "-- /run/blkid/blkid.tab contents for loop & luks --"
cat /run/blkid/blkid.tab /etc/blkid/blkid.tab 2>/dev/null | grep -E 'loop|luks' | head -20 || echo "(no blkid.tab)"
echo "-- check UUID resolution with colliding guest UUID present --"
echo "blkid -U: $(blkid -U "$ROOTUUID" 2>&1)"
echo "findfs: $(findfs "UUID=$ROOTUUID" 2>&1)"
echo "by-uuid symlink: $(ls -la /dev/disk/by-uuid/"$ROOTUUID" 2>&1)"
echo "-- check udev properties on the colliding guest loop --"
for d in $(losetup -l -n -O NAME,BACK-FILE | awk '/e2e-u25v-bvol.*volatile/{print $1}'); do
  echo "udev $d: $(udevadm info -q property -n "$d" | grep -E '^(ID_FS_|DM_UDEV_DISABLE|UDEV_DISABLE_PERSISTENT|QUBES_EXPORT)=' | paste -sd' ')"
done
echo "-- check btrfs filesystem show in dom0 --"
btrfs filesystem show 2>&1 | head -20

echo "=== Cleanup VB-03B ==="
stop_vm e2e-u25v-bvol
qvm-remove -f e2e-u25v-bvol 2>/dev/null || true
qvm-remove -f e2e-u25v-lvmq 2>/dev/null || true
qvm-remove -f e2e-u25v-lvmq2 2>/dev/null || true
qvm-pool remove verlvm2 2>/dev/null || true
vgremove -ff -y ver_secpool 2>/dev/null || true
pvremove -ff -y /dev/mapper/ver-sec2-luks 2>/dev/null || true
cryptsetup close ver-sec2-luks 2>/dev/null || true
losetup -d "$SECLOOP" 2>/dev/null || true
rm -rf /root/ver-sec2
echo "VB-03B DONE $(date -u +%FT%TZ)"
