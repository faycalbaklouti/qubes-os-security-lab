#!/bin/bash
# EXP-U25-ver, finding 02 (qubes-issues#7000 on a Btrfs install): three arms + full must-keep-working list.
# Arm 1 official signed qubes-core-dom0-linux 4.3.26-1, arm 2 same tag with refined 3-line patch (1.2.u25ver),
# arm 3 official signed package reverted.
set -u
R=/root/ver; I=/root/ver-img
OFF=$R/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
PAT=$R/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
RULES=/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules
hdr() { echo; echo "================ $* ================"
  echo "where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  echo "package: $(rpm -q qubes-core-dom0-linux)   rules sha256: $(sha256sum $RULES | cut -c1-16)   rpm -V: $(rpm -V qubes-core-dom0-linux >/dev/null 2>&1 && echo clean || echo CHANGED)"; }
blk() { qvm-block list 2>&1 | grep -E "$1" || echo "(no matching entry)"; }
mkq() { qvm-check -q "$1" 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 "$1"; }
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
  udevadm settle
  sleep 1
}

echo "## TAG=VB-02-V2 start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q qubes-core-dom0 qubes-utils systemd-udev util-linux
sha256sum $OFF $PAT
echo "## official package: signature and install"
rpm -K $OFF
rpm -Uvh --oldpackage --replacepkgs $OFF 2>&1 | tail -3
rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"
udevadm control --reload-rules

mkdir -p $I /mnt/ver
for n in 1 2 3 4; do rm -f $I/photos-$n.img; truncate -s 16M $I/photos-$n.img; done
mkfs.ext4 -q -F $I/photos-1.img; mount -o loop $I/photos-1.img /mnt/ver; echo "VER-USER-IMAGE-OK" > /mnt/ver/photo.txt; umount /mnt/ver
mkfs.ext4 -q -F $I/photos-3.img; mount -o loop $I/photos-3.img /mnt/ver; echo "VER-AUTOCLEAR-IMAGE-OK" > /mnt/ver/ac.txt; umount /mnt/ver
for k in $(qubesdb-list /qubes-block-devices/ 2>/dev/null | grep '/desc$'); do
  qubesdb-rm "/qubes-block-devices/${k%/desc}/" 2>/dev/null || true
done
qubesdb-write /qubes-block-devices ''
udevadm settle

mkq e2e-u25v-victim; mkq e2e-u25v-reader
stop_vm e2e-u25v-victim
stop_vm e2e-u25v-reader

echo "## the victim writes a marker into its own private volume, then stops"
timeout 900 qvm-start e2e-u25v-victim; echo "victim start rc=$?"
wait_qrexec e2e-u25v-victim; echo "victim qrexec ready rc=$?"
timeout 120 qvm-run -p -u root e2e-u25v-victim 'echo VER-VICTIM-PRIVATE-MARKER > /rw/ver-marker.txt; sync; cat /rw/ver-marker.txt'
echo "## qvm-block while a Btrfs qube runs (no user loop yet)"; qvm-block list
stop_vm e2e-u25v-victim
echo "## qvm-block after it stopped"; qvm-block list

timeout 900 qvm-start e2e-u25v-reader; echo "reader start rc=$?"
wait_qrexec e2e-u25v-reader; echo "reader qrexec ready rc=$?"

poc() {
  hdr "$1"
  stop_vm e2e-u25v-victim
  local L=() n names
  echo "## 1. attach four image files the documented way (losetup -f --show FILE)"
  for n in 1 2 3 4; do L+=("$(losetup -f --show $I/photos-$n.img)"); done
  udevadm settle; sleep 1; echo "loops: ${L[*]}"
  names=$(printf '%s|' "${L[@]#/dev/}"); names="dom0:(${names%|}) "
  blk "$names"
  echo "## 2. detach them (losetup -d)"
  losetup -d "${L[@]}"; udevadm settle; sleep 1
  echo "udev properties of ${L[0]} after detach: $(udevadm info -q property -n ${L[0]} | grep -E '^(QUBES_EXPORT_BLOCK_DEVICE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=' | paste -sd' ')"
  echo "qvm-block list after detach:"; blk "$names"
  local stale; stale=$(qvm-block list 2>&1 | grep -cE "$names")
  echo "## 3. start a qube; its volumes take the lowest free loop numbers"
  timeout 900 qvm-start e2e-u25v-victim; echo "victim start rc=$?"
  wait_qrexec e2e-u25v-victim; echo "victim qrexec ready rc=$?"
  udevadm settle; sleep 1
  losetup -l -n -O NAME,BACK-FILE | grep -E 'e2e-u25v-victim|vm-kernels' | sort
  echo "qvm-block list now:"; blk "$names"
  local v; v=$(losetup -l -n -O NAME,BACK-FILE | awk '$2 ~ /e2e-u25v-victim\/private/ {print $1; exit}'); v=${v#/dev/}
  echo "## 4. the victim's private volume is ${v:-?}; try to attach dom0:$v to another qube (read-only)"
  local arc saw=nothing
  qvm-block attach --ro e2e-u25v-reader "dom0:$v" 2>&1; arc=$?; echo "attach rc=$arc"
  if [ $arc -eq 0 ]; then
    sleep 3
    saw=$(timeout 120 qvm-run -p -u root e2e-u25v-reader 'lsblk -dno NAME,SIZE,RO /dev/xvdi; mkdir -p /mnt/v; mount -o ro,noload /dev/xvdi /mnt/v 2>&1 && cat /mnt/v/ver-marker.txt; umount /mnt/v 2>/dev/null' 2>&1 | tr -d '\r' | paste -sd' ')
    qvm-block detach e2e-u25v-reader "dom0:$v" 2>&1
  fi
  echo "RESULT [$1]: stale entries after losetup -d = $stale of 4; attach of dom0:$v rc=$arc; the other qube read: $saw"
  stop_vm e2e-u25v-victim
}

poc "ARM 1 baseline: official qubes-core-dom0-linux-4.3.26-1"

hdr "install the patched package (same tag + 3-line ACTION==change patch)"
rpm -Uvh $PAT 2>&1 | tail -3
rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"
diff <(rpm2cpio $OFF | cpio -i --quiet --to-stdout .$RULES) $RULES || true
udevadm verify $RULES 2>&1 | tail -2
udevadm control --reload-rules
echo "## entries left behind by arm 1 before any new event (victim stopped, loops empty):"; blk 'ver-img'
udevadm trigger --action=change --subsystem-match=block --sysname-match='loop*'; udevadm settle; sleep 1
echo "## the same after one change event per loop device with the patched rule:"; blk 'ver-img'

poc "ARM 2 patched: qubes-core-dom0-linux-4.3.26-1.2.u25ver"

hdr "MUST KEEP WORKING, with the patched package"
echo "-- M1 a user image is listed, attaches, is readable, detaches, and disappears after losetup -d"
L=$(losetup -f --show $I/photos-1.img); N=${L#/dev/}; udevadm settle; sleep 1; blk "dom0:$N "
qvm-block attach --ro e2e-u25v-reader dom0:$N; echo "M1 attach rc=$?"; sleep 3
timeout 120 qvm-run -p -u root e2e-u25v-reader 'mkdir -p /mnt/m; mount -o ro,noload /dev/xvdi /mnt/m && cat /mnt/m/photo.txt; umount /mnt/m'
echo "while attached:"; blk "dom0:$N "
qvm-block detach e2e-u25v-reader dom0:$N; echo "M1 detach rc=$?"; udevadm settle; sleep 1; blk "dom0:$N "
losetup -d $L; udevadm settle; sleep 1; echo "after losetup -d:"; blk "dom0:$N "

echo "-- M2 an image mounted in dom0 is not offered (qubes-core-admin#805 test_001)"
mount -o loop $I/photos-1.img /mnt/ver; udevadm settle; sleep 1; blk 'photos-1.img'; umount /mnt/ver; udevadm settle; sleep 1; echo "after umount:"; blk 'photos-1.img'

echo "-- M3 a loop used by device-mapper is hidden, the dm device is listed, both go away (test_010, test_013)"
L=$(losetup -f --show $I/photos-2.img); N=${L#/dev/}
dmsetup create ver-test-dm --table "0 32768 linear $(cat /sys/block/$N/dev) 0"; udevadm settle; sleep 1; blk "dom0:$N |ver-test-dm"
dmsetup remove ver-test-dm; udevadm settle; sleep 1; echo "after dmsetup remove:"; blk "dom0:$N |ver-test-dm"
losetup -d $L; udevadm settle; sleep 1; echo "after losetup -d:"; blk "dom0:$N |ver-test-dm"

echo "-- M4a autoclear: losetup -d while loop is attached to a running qube keeps device until detach, then clears both loop and QubesDB"
L=$(losetup -f --show $I/photos-3.img); N=${L#/dev/}; udevadm settle; sleep 1; blk "dom0:$N "
qvm-block attach --ro e2e-u25v-reader dom0:$N; echo "M4a attach rc=$?"; sleep 3
losetup -d $L; udevadm settle; sleep 1
echo "while still attached after losetup -d: $(losetup -l -n -O NAME,AUTOCLEAR,BACK-FILE $L 2>&1)"
blk "dom0:$N "
timeout 120 qvm-run -p -u root e2e-u25v-reader 'mkdir -p /mnt/m; mount -o ro,noload /dev/xvdi /mnt/m && cat /mnt/m/ac.txt; umount /mnt/m'
qvm-block detach e2e-u25v-reader dom0:$N; echo "M4a detach rc=$?"; udevadm settle; sleep 2
echo "after detach: bound=$(losetup -l -n $L 2>/dev/null | wc -l)"; blk "dom0:$N |photos-3"

echo "-- M4b partitioned loop (losetup -P): whole loop exported & cleaned on detach; partition not falsely exported"
rm -f $I/part.img; truncate -s 32M $I/part.img
printf 'label: dos\nstart=2048, size=32768, type=83\n' | sfdisk -q $I/part.img
L=$(losetup -P -f --show $I/part.img); N=${L#/dev/}; udevadm settle; sleep 1
echo "partition props: $(udevadm info -q property -n ${L}p1 2>&1 | grep -E '^(DEVTYPE|QUBES_EXPORT_BLOCK_DEVICE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=' | paste -sd' ')"
blk "dom0:$N"
losetup -d $L; udevadm settle; sleep 1
echo "after losetup -d partitioned loop:"; blk "dom0:$N|part.img"
rm -f $I/part.img

echo "-- M4c ACTION==add on an empty loop does not set QUBES_EXPORT_BLOCK_DEVICE"
udevadm trigger --action=add --subsystem-match=block --sysname-match=loop0; udevadm settle; sleep 1
echo "empty loop0 props after add: $(udevadm info -q property -n /dev/loop0 | grep -E '^(QUBES_EXPORT_BLOCK_DEVICE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=' | paste -sd' ')"

echo "-- M5 volumes of a running Btrfs qube stay hidden from udev probing and from qvm-block"
timeout 900 qvm-start e2e-u25v-victim; wait_qrexec e2e-u25v-victim; udevadm settle
for d in $(losetup -l -n -O NAME,BACK-FILE | awk '/e2e-u25v-victim/{print $1}'); do
  echo "  $d $(losetup -n -O BACK-FILE $d | sed 's|.*/||'): $(udevadm info -q property -n $d | grep -E '^(DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|QUBES_EXPORT_BLOCK_DEVICE|ID_FS_TYPE)=' | paste -sd' ')"; done
blk 'e2e-u25v-victim|dirty'
stop_vm e2e-u25v-victim

echo "-- M6 a second file-reflink pool outside /var/lib/qubes"
mkdir -p /srv/ver-pool2; qvm-pool add verp2 file-reflink -o dir_path=/srv/ver-pool2 2>&1 | tail -1
qvm-create --class AppVM --template fedora-44-xfce --label blue -P verp2 --prop netvm= --prop memory=400 --prop maxmem=400 --prop qrexec_timeout=600 e2e-u25v-p2q
timeout 900 qvm-start e2e-u25v-p2q; echo "pool2 qube start rc=$?"; wait_qrexec e2e-u25v-p2q; udevadm settle
losetup -l -n -O NAME,BACK-FILE | grep ver-pool2; blk 'ver-pool2'
stop_vm e2e-u25v-p2q; echo "after shutdown:"; blk 'ver-pool2'
qvm-remove -f e2e-u25v-p2q; qvm-pool remove verp2 2>&1 | tail -1; rm -rf /srv/ver-pool2

echo "-- M7 helper or rule errors in the journal during this run"
journalctl -b --no-pager -o cat | grep -iE 'udev-block-add-change|udev-block-remove|00-qubes-ignore' | grep -iE 'error|fail|invalid|unknown' | tail -5 || true
echo "(end of journal check)"
echo "-- M8 qvm-block has no leftover entry of this run:"; blk 'ver-img'

hdr "put the official package back"
rpm -Uvh --oldpackage $OFF 2>&1 | tail -3
rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"; rpm -K $OFF
udevadm control --reload-rules
poc "ARM 3 reverted: official qubes-core-dom0-linux-4.3.26-1 again"

echo; echo "## cleanup: drop the stale entries arm 3 left, stop reader/victim"
for k in $(qubesdb-list /qubes-block-devices/ | grep '/desc$'); do
  if qubesdb-read "/qubes-block-devices/$k" | grep -q "$I/"; then qubesdb-rm "/qubes-block-devices/${k%/desc}/"; echo "removed ${k%/desc}"; fi; done
qubesdb-write /qubes-block-devices ''
stop_vm e2e-u25v-victim
stop_vm e2e-u25v-reader
blk 'ver-img'
echo "VB-02-V2 DONE $(date -u +%FT%TZ)"
