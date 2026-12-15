#!/bin/bash
# EXP-U25 Setup A step 3b: plant guest metadata (fixed plant command), restart the qubes under audit, observe dom0.
set -eu
cd /srv/qubes-lab/runs/EXP-U25
FSID=${1:?dom0 btrfs fsid}
B=blobs
{
echo 'set -u; L=/root/u25; cd $L'
echo 'for q in e2e-u25-pv e2e-u25-md e2e-u25-fs e2e-u25-vol; do qvm-features --unset $q qrexec 2>/dev/null; done'
echo 'qvm-ls --raw-data --fields name,state | grep e2e-u25'
python3 bin/mkplant.py $B/pv-u25-guestvg.img e2e-u25-pv private
python3 bin/mkplant.py $B/md-u25.img e2e-u25-md private
python3 bin/mkplant.py $B/btrfs-fsid-$FSID.img e2e-u25-fs private
python3 bin/mkplant.py $B/pv-qubes_dom0.img e2e-u25-vol volatile
echo 'for q in e2e-u25-pv e2e-u25-md e2e-u25-fs; do for i in $(seq 90); do qvm-check --running -q $q 2>/dev/null || break; sleep 2; done; echo "$q now: $(qvm-ls --raw-data --fields state $q)"; done'
echo 'echo "## private.img heads as dom0 sees the files"'
echo 'for q in pv md fs; do f=/var/lib/qubes/appvms/e2e-u25-$q/private.img; echo "$f sector1=$(dd if=$f bs=512 skip=1 count=1 status=none | tr -d "\0" | head -c 8) md-magic@4K=$(dd if=$f bs=4096 skip=1 count=1 status=none | head -c 4 | od -An -tx1 | tr -s " ") btrfs-magic@64K+64=$(dd if=$f bs=65536 skip=1 count=1 status=none | head -c 72 | tail -c 8 | tr -d "\0")"; done'
echo 'DEVS="$(ls /dev/loop[0-9]*)" bash /root/u25/bin/audit-arm.sh 2>&1 | grep -v "Old style" | tail -2'
echo 'udevadm monitor -k -u -p -s block > $L/udev-monitor-A03b.txt 2>&1 & UM=$!'
echo 'for q in e2e-u25-pv e2e-u25-md e2e-u25-fs; do qvm-features $q qrexec ""; qvm-start $q 2>&1; echo "started $q rc=$?"; done'
echo 'sleep 30; kill $UM'
echo 'echo "## udev events for the attacker loop devices"'
echo 'awk "/^UDEV/{blk=\$0; keep=0} /DEVNAME=\/dev\/loop/{keep=1} {blk=blk\"\n\"\$0} /^$/{if(keep) print blk; keep=0}" $L/udev-monitor-A03b.txt | grep -E "^UDEV|^DEVNAME|^ID_FS|^DM_UDEV_DISABLE_DISK|^UDEV_DISABLE_PERSISTENT|^QUBES_EXPORT|^UDISKS_IGNORE|^SYSTEMD_READY" | head -60'
echo 'echo "## any udev event with ID_FS_TYPE set on a loop device: $(grep -c ID_FS_TYPE $L/udev-monitor-A03b.txt)"'
echo 'TAG=A-running-after-plant bash /root/u25/bin/dom0-observe.sh 2>&1 | grep -v "ignored null byte"'
echo 'echo "## blkid (libblkid) view, run by hand, for the attacker loops"'
echo 'for d in $(losetup -l -n -O NAME,BACK-FILE | awk "/e2e-u25/{print \$1}"); do echo "$d $(losetup -l -n -O BACK-FILE $d) -> $(blkid -p -o export $d 2>&1 | grep -E "^(TYPE|UUID|LABEL)=" | paste -sd" ")"; done'
echo 'bash /root/u25/bin/audit-report.sh'
} > logs-gen/A03b.sh
wc -c logs-gen/A03b.sh
