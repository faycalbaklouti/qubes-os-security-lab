set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) $(rpm -q qubes-core-dom0-linux)"
echo "## R1: an image file attached with losetup is still offered and works in a qube"
mkdir -p /home/user/u25img; rm -f /home/user/u25img/data.img; truncate -s 64M /home/user/u25img/data.img
mkfs.ext4 -q -L U25DATA /home/user/u25img/data.img; mkdir -p /mnt/u25d; mount /home/user/u25img/data.img /mnt/u25d; echo "U25-USER-IMAGE-OK" > /mnt/u25d/hello.txt; umount /mnt/u25d
L=$(losetup -f --show /home/user/u25img/data.img); udevadm settle; N=$(basename $L)
qvm-block list 2>&1 | grep -E "$N\b" || echo "(not listed: unexpected)"
timeout 300 qvm-start --skip-if-running e2e-u25-reader 2>&1
qvm-block attach --ro e2e-u25-reader dom0:$N 2>&1; echo "attach rc=$?"; sleep 3
timeout 120 qvm-run -p -u root e2e-u25-reader 'mkdir -p /mnt/x; mount -o ro /dev/xvdi /mnt/x && cat /mnt/x/hello.txt; umount /mnt/x' 2>&1
qvm-block detach e2e-u25-reader dom0:$N 2>&1; echo "detach rc=$?"; udevadm settle
echo "## R2: losetup -d removes it from the list"
losetup -d $L; udevadm settle
qvm-block list 2>&1 | grep -E "$N\b" || echo "($N no longer listed)"
echo "## R3: qube start and stop on file-reflink volumes; nothing of theirs is exported"
timeout 300 qvm-start --skip-if-running e2e-u25-victim 2>&1; qvm-block list 2>&1 | grep -c . ; qvm-block list 2>&1 | head -5
qvm-shutdown --wait e2e-u25-victim e2e-u25-reader 2>&1
qvm-block list 2>&1 | head -5
echo "## R4: udev-block-add-change ran without errors"
journalctl --since "-15min" --no-pager -o short-iso 2>/dev/null | grep -i -E 'udev-block|qubesdb' | grep -i -E 'error|fail|denied' | tail -5 || true
echo "## R5: udev rules parse"
udevadm verify /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules 2>&1 | tail -2
rm -rf /home/user/u25img
