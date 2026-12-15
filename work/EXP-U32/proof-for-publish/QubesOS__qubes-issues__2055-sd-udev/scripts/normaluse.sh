#!/bin/bash
# EXP-U32 (runs on the lab host): normal use of the SD reader: insert a card, attach it to a throwaway qube with qvm-block,
# mount its vfat partition inside the qube, write and read a file, detach.  Usage: normaluse.sh <tag> [card.img]
set -u
TAG=${1:?tag}; CARD=${2:-c03-vfat-exfat-btrfs.img}
B=/srv/e2e/u32; OUT=$B/logs/normaluse-$TAG; mkdir -p "$OUT"
Q=e2e-exp-u32-target
WORKCARD="$OUT/work-$CARD"
cp --sparse=always "$B/cards/$CARD" "$WORKCARD"
shot() {
  $B/bin/qmpc.py "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$OUT/$1.ppm\"}}" >/dev/null 2>&1 &&
    ffmpeg -loglevel error -y -i "$OUT/$1.ppm" "$OUT/$1.png" && rm -f "$OUT/$1.ppm" && echo "screenshot $OUT/$1.png"
}
echo "NORMAL_START $TAG $(date -u +%FT%TZ) card=$CARD"
timeout 900 $B/bin/d0.sh "echo boot_id=\$(cat /proc/sys/kernel/random/boot_id); grep -n -E 'mmc|SD' /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules || echo '(stock rules: no SD line)'
qvm-check -q $Q 2>/dev/null || { qvm-create --class AppVM --template debian-13-xfce --label red $Q && qvm-prefs $Q netvm '' && qvm-prefs $Q memory 600 && qvm-prefs $Q maxmem 0 && qvm-prefs $Q qrexec_timeout 600; }
qvm-start --skip-if-running $Q && qvm-ls --raw-data --fields NAME,STATE $Q
for i in \$(seq 1 20); do qvm-run -p $Q true 2>/dev/null && { echo \"qrexec ready after \$i tries\"; break; }; sleep 15; done"
$B/bin/qmpc.py "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$WORKCARD\",\"format\":\"raw\"}}"
sleep 25
shot "a-inserted"
timeout 900 $B/bin/d0.sh "udevadm settle -t 120
echo '### qvm-block list'; qvm-block list
echo '### udev view of the card in dom0'; udevadm info -q property -n /dev/mmcblk0p1 | grep -E '^(ID_FS_TYPE|ID_FS_LABEL|UDEV_DISABLE)' || echo '(no ID_FS_* for mmcblk0p1)'
echo '### attach'; qvm-block attach $Q dom0:mmcblk0 && qvm-block list
echo '### inside the qube'
qvm-run -p -u root $Q 'lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL /dev/xvdi; mkdir -p /mnt/sd && mount /dev/xvdi1 /mnt/sd && date -u > /mnt/sd/u32-normal-use.txt && sync && cat /mnt/sd/u32-normal-use.txt && ls -la /mnt/sd && umount /mnt/sd && echo QUBE_RW_OK'
echo '### detach'; qvm-block detach $Q dom0:mmcblk0 && qvm-block list" > "$OUT/run.txt" 2>&1
cat "$OUT/run.txt"
shot "b-after-detach"
$B/bin/qmpc.py '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}'
sleep 10
timeout 120 $B/bin/d0.sh 'for i in $(seq 1 30); do [ ! -e /dev/mmcblk0 ] && break; sleep 2; done; udevadm settle -t 60' >/dev/null 2>&1
rm -f "$WORKCARD"
echo "NORMAL_DONE $TAG $(date -u +%FT%TZ) result=$(grep -q QUBE_RW_OK "$OUT/run.txt" && echo ok || echo FAILED)"
