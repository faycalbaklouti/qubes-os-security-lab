set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) $(rpm -q qubes-core-dom0-linux qubes-utils systemd-udev | paste -sd' ')"
echo "## rule file in use: $(sha256sum /usr/lib/udev/rules.d/00-qubes-ignore-devices.rules | cut -c1-16) $(ls /etc/udev/rules.d/00-qubes-ignore-devices.rules 2>/dev/null)"
for q in e2e-u25-victim e2e-u25-reader; do qvm-check -q $q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange --prop netvm='' --prop memory=500 --prop maxmem=800 $q; done
timeout 300 qvm-start --skip-if-running e2e-u25-victim 2>&1
timeout 120 qvm-run -p -u user e2e-u25-victim 'echo "U25-VICTIM-SECRET $(date -u +%s)" > /home/user/secret.txt; sync; cat /home/user/secret.txt' 2>&1
qvm-shutdown --wait e2e-u25-victim 2>&1
echo "## 1. attach two image files the documented way (sudo losetup -f --show FILE)"
mkdir -p /home/user/u25img; for i in 1 2; do truncate -s 64M /home/user/u25img/photos-$i.img; done
L1=$(losetup -f --show /home/user/u25img/photos-1.img); L2=$(losetup -f --show /home/user/u25img/photos-2.img); udevadm settle
echo "attached $L1 $L2"
qvm-block list 2>&1 | grep -E "$(basename $L1)|$(basename $L2)"
echo "## 2. detach them (sudo losetup -d)"
losetup -d $L1 $L2; udevadm settle
echo "losetup -l now: $(losetup -l -n -O NAME,BACK-FILE $L1 $L2 2>&1 | wc -l) bound"
echo "udev after detach: $(udevadm info -q property -n $L1 | grep -E '^(QUBES_EXPORT_BLOCK_DEVICE|DM_UDEV_DISABLE_DISK_RULES_FLAG)=' | paste -sd' ')"
echo "qvm-block list after detach:"; qvm-block list 2>&1 | grep -E "$(basename $L1)|$(basename $L2)" || echo "(not listed)"
echo "## 3. start a qube; it takes the lowest free loop numbers"
timeout 300 qvm-start e2e-u25-victim 2>&1
losetup -l -n -O NAME,BACK-FILE | grep -E "^($L1|$L2) "
echo "qvm-block list now:"; qvm-block list 2>&1 | grep -E "$(basename $L1)|$(basename $L2)" || echo "(not listed)"
echo "## 4. a user attaches what qvm-block calls photos-2.img to another qube (read-only)"
timeout 300 qvm-start --skip-if-running e2e-u25-reader 2>&1
qvm-block attach --ro e2e-u25-reader dom0:$(basename $L2) 2>&1; echo "attach rc=$?"
sleep 3
timeout 120 qvm-run -p -u root e2e-u25-reader 'lsblk -o NAME,SIZE,RO,TYPE | grep -E "xvd[i-z]"; grep -a -m1 -o "U25-VICTIM-SECRET [0-9]*" /dev/xvdi || echo "marker not found"' 2>&1
qvm-block detach e2e-u25-reader dom0:$(basename $L2) 2>&1
echo "## cleanup"
qvm-shutdown --wait e2e-u25-reader e2e-u25-victim 2>&1
rm -rf /home/user/u25img
qvm-block list 2>&1 | head
