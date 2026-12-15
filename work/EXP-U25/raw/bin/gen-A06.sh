#!/bin/bash
set -eu
cd /srv/qubes-lab/runs/EXP-U25
{
echo 'set -u'
echo 'echo "## restore the official package"; rpm -Uvh --oldpackage /root/u25/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm 2>&1 | tail -2; udevadm control --reload; echo "now: $(rpm -q qubes-core-dom0-linux) rules=$(sha256sum /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules | cut -c1-16)"; rpm -V qubes-core-dom0-linux && echo "rpm -V clean"'
cat logs-gen/A06-pool2.sh
python3 bin/mkplant.py blobs/pv-u25-guestvg.img e2e-u25-p2 private
echo 'sleep 3; qvm-kill e2e-u25-p2 2>&1; sleep 5; f=/srv/u25pool/appvms/e2e-u25-p2/private.img; ls -la $f; echo "sector1=$(dd if=$f bs=512 skip=1 count=1 status=none | tr -d "\0" | head -c 8)"'
echo 'udevadm monitor -k -u -p -s block > /root/u25/udev-monitor-A06.txt 2>&1 & UM=$!'
echo 'qvm-features e2e-u25-p2 qrexec ""; timeout 300 qvm-start e2e-u25-p2 2>&1; sleep 20; kill $UM'
echo 'echo "## loops of the qube in the second pool"; for d in $(losetup -l -n -O NAME,BACK-FILE | awk "/u25pool/{print \$1}"); do echo "$d $(losetup -l -n -O BACK-FILE $d) export=[$(udevadm info -q property -n $d | sed -n "s/^QUBES_EXPORT_BLOCK_DEVICE=//p")] $(udevadm info -q property -n $d | grep -E "^(ID_FS_TYPE|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDISKS_IGNORE)=" | paste -sd" ")"; done'
echo 'echo "## qvm-block list"; qvm-block list 2>&1'
echo 'echo "## pvs/vgs"; pvs --nohints -o pv_name,vg_name 2>&1; vgs --nohints 2>&1'
echo 'echo "## udev events with ID_FS_TYPE in this window: $(grep -c ^ID_FS_TYPE /root/u25/udev-monitor-A06.txt)"'
} > logs-gen/A06-full.sh
wc -c logs-gen/A06-full.sh
