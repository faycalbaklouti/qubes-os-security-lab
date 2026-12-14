#!/bin/bash
# REV-255-UKI Btrfs track, boot-time variant: stage A and stage B run from a one-shot unit; results read offline
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; VM=/srv/e2e/r255b/vm
nbd_open() { # $1 = rw|ro
  sudo modprobe nbd max_part=16
  N=""; for d in /dev/nbd1[0-5]; do [ "$(cat /sys/block/$(basename $d)/size)" = 0 ] && { N=$d; break; }; done
  if [ "$1" = ro ]; then sudo qemu-nbd -r -c $N $VM/r255b.qcow2; else sudo qemu-nbd -c $N $VM/r255b.qcow2; fi
  sleep 3
  ROOTP=$(lsblk -bnro NAME,SIZE,FSTYPE $N | awk '$3=="crypto_LUKS"{print $2, $1}' | sort -n | tail -1 | cut -d' ' -f2)
  if [ "$1" = ro ]; then echo -n LAB-PASSPHRASE | sudo cryptsetup luksOpen --readonly /dev/$ROOTP r255b-root --key-file -; else echo -n LAB-PASSPHRASE | sudo cryptsetup luksOpen /dev/$ROOTP r255b-root --key-file -; fi
  mkdir -p /tmp/r255b-root
  if [ "$1" = ro ]; then sudo mount -o ro,rescue=nologreplay /dev/mapper/r255b-root /tmp/r255b-root; else sudo mount /dev/mapper/r255b-root /tmp/r255b-root; fi
  R=/tmp/r255b-root/root
}
nbd_close() { sync; sudo umount /tmp/r255b-root; sudo cryptsetup luksClose r255b-root; sudo qemu-nbd -d $N > /dev/null; }
Q=$(cat $VM/qemu.pid 2>/dev/null); [ -n "$Q" ] && kill "$Q" 2>/dev/null; sleep 3
echo "## btrfs boot-time track start $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
nbd_open rw
sudo cp $W/bin/btrfs-test.sh $W/bin/btrfs-autotest.sh $R/root/r255files/
sudo mv $R/root/r255files/btrfs-autotest.sh $R/root/r255files/autotest.sh
sudo chmod 0755 $R/root/r255files/*.sh
sudo cp $W/bin/r255-btrfs-test.service $R/etc/systemd/system/
sudo rm -f $R/etc/systemd/system/multi-user.target.wants/r255-btrfs-test.service
sudo mkdir -p $R/etc/systemd/system/sysinit.target.wants
sudo ln -sf /etc/systemd/system/r255-btrfs-test.service $R/etc/systemd/system/sysinit.target.wants/r255-btrfs-test.service
sudo cat $R/etc/systemd/system/r255-btrfs-test.service
echo A | sudo tee $R/root/r255files/stage > /dev/null
sudo rm -f $R/root/r255files/result-*.txt
sudo ls -la $R/root/r255files/
nbd_close
for stage in A B; do
  echo "## boot for stage $stage $(date -u +%FT%TZ)"
  bash $W/bin/boot-r255b.sh
  python3 $W/bin/r255-watch.py $VM 3000
  for i in $(seq 1 600); do kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null || break; sleep 3; done
  cp $VM/com1-boot.log $W/logs/60-btrfs-stage$stage-com1.log
done
nbd_open ro
sudo cat $R/root/r255files/stage $R/root/r255files/result-A.txt $R/root/r255files/result-B.txt > $W/logs/64-btrfs-results.txt 2>&1
nbd_close
cat $W/logs/64-btrfs-results.txt
echo "## btrfs boot-time track end $(date -u +%FT%TZ)"
echo BTRFS_DONE
