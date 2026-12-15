#!/bin/bash
# remove REV-255-UKI lab resources on this host (only what this lane created)
set -u
W=/srv/qubes-lab/runs/REV-255-UKI
echo "## cleanup $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
for lab in r255 r255b; do
  Q=$(cat /srv/e2e/$lab/vm/qemu.pid 2>/dev/null)
  if [ -n "$Q" ] && kill -0 "$Q" 2>/dev/null; then kill "$Q"; sleep 3; kill -0 "$Q" 2>/dev/null && kill -9 "$Q"; echo "stopped $lab QEMU $Q"; fi
done
sleep 2
for d in /dev/nbd1[0-5]; do [ "$(cat /sys/block/$(basename $d)/size 2>/dev/null)" != 0 ] && sudo qemu-nbd -d $d && echo "detached $d"; done
sudo cryptsetup status r255b-root >/dev/null 2>&1 && sudo cryptsetup luksClose r255b-root
pgrep -af 'qubes-r255' | grep -v pgrep || echo "no r255 QEMU left"
du -sh /srv/e2e/r255 /srv/e2e/r255b 2>/dev/null
rm -rf /srv/e2e/r255 /srv/e2e/r255b
rm -rf $W/btrfs/iso $W/btrfs/gnupg.* $W/build/testdisk-qubes_dom0.qcow2 $W/build/td.raw $W/build/grubefi $W/build/f44-lvm $W/build/f44-lvm.tar $W/build/r255files $W/build/r42 $W/build/official $W/work
rm -f /tmp/boot-r255.sh /tmp/r255-watch.py /tmp/prep.sh /tmp/module-setup.sh /tmp/qubes-lvm-devices.sh /tmp/commit2.msg /tmp/sgt.img
ls /srv/e2e/; du -sh $W; df -h /srv | tail -1
echo CLEANUP_DONE
