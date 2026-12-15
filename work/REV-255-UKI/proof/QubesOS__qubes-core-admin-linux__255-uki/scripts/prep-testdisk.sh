#!/bin/bash
# REV-255-UKI: a throwaway qube with the second disk attached writes an unencrypted qubes_dom0 VG on it
set -u
W=/srv/qubes-lab/runs/REV-255-UKI; D0=$W/bin/d0.sh
echo "## host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
$D0 'echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"; qvm-prefs e2e-rev255-writer qrexec_timeout; qvm-check --running e2e-rev255-writer || qvm-start e2e-rev255-writer; qvm-check --running e2e-rev255-writer'
$D0 'qvm-run --pass-io -u root e2e-rev255-writer "pkill -x dnf; pkill -x dnf5; sleep 1; cd /root/f44/f44-lvm && rpm -ivh --nosignature device-mapper-event-1*.x86_64.rpm device-mapper-event-libs-1*.x86_64.rpm device-mapper-persistent-data-*.x86_64.rpm libaio-*.x86_64.rpm lvm2-2*.x86_64.rpm lvm2-libs-2*.x86_64.rpm 2>&1 | tail -4; rpm -q lvm2"' 
$D0 'qvm-run --pass-io -u root e2e-rev255-writer "cat > /root/r255-test-init && chmod 0755 /root/r255-test-init && sha256sum /root/r255-test-init" < /root/r255/r255-test-init'
$D0 'qvm-block attach e2e-rev255-writer dom0:sdb && qvm-block list e2e-rev255-writer'
$D0 'qvm-run --pass-io -u root e2e-rev255-writer "set -x; DISK=/dev/xvdi; lsblk -o NAME,SIZE,TYPE \$DISK
pvcreate -ff -y \$DISK && vgcreate qubes_dom0 \$DISK && lvcreate -y -L 128M -n root qubes_dom0 && lvcreate -y -L 32M -n swap qubes_dom0 &&
mkfs.ext4 -q -L r255testroot /dev/qubes_dom0/root && mkswap -L r255testswap /dev/qubes_dom0/swap &&
mount /dev/qubes_dom0/root /mnt && mkdir -p /mnt/sbin /mnt/proc /mnt/dev /mnt/sys /mnt/run &&
install -m 0755 /root/r255-test-init /mnt/sbin/init && ls -la /mnt/sbin && umount /mnt &&
pvs -o pv_name,pv_uuid,vg_name,vg_uuid && lvs qubes_dom0 && vgchange -an qubes_dom0" 2>&1'
$D0 'qvm-block detach e2e-rev255-writer dom0:sdb; qvm-shutdown --wait e2e-rev255-writer; qvm-ls --raw-data --fields NAME,STATE | grep writer'
echo "== dom0 LVM (devices file in use) does not see the test disk:"
$D0 'pvs -o pv_name,vg_name,pv_uuid; lvmdevices 2>&1 | head -3'
echo "== the test disk as LVM would see it without the devices file (read-only report):"
$D0 'pvs --devicesfile "" -o pv_name,vg_name,pv_uuid,vg_uuid 2>&1; blkid /dev/sdb'
echo PREP_TESTDISK_DONE
