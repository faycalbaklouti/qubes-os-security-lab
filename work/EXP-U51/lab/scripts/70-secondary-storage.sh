#!/bin/bash
exec > /root/completion-20261212/EXP-U51/logs/70-secondary-storage.log 2>&1
echo "=== EXP-U51 70-secondary-storage $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"
set -u
L=/root/completion-20261212/EXP-U51
D=$(lsblk -dno NAME,SERIAL | awk '$2=="U51SECONDDISK"{print "/dev/"$1}')
echo "### second disk: $D"; lsblk -o NAME,SIZE,SERIAL $D
cp -n /etc/crypttab $L/crypttab.orig; cp -n /etc/lvm/devices/system.devices $L/system.devices.orig
echo "### LVM devices file before (installer-created, LVM install)"; grep -v '^#' /etc/lvm/devices/system.devices
echo "### page: cryptsetup luksFormat --sector-size=512 $D ; blkid $D (passphrase = the main disk's, as the page advises)"
printf 'qubeslab' | cryptsetup luksFormat -q --sector-size=512 $D -; echo "rc=$?"
blkid $D
U=$(blkid -o value -s UUID $D); N=luks-$U
echo "### page: /etc/crypttab line"; echo "$N UUID=$U none" >> /etc/crypttab; tail -1 /etc/crypttab
echo "### (lab) reboot step deferred to the end of the lane; open the device under the crypttab name instead"
printf 'qubeslab' | cryptsetup open $D $N -; ls -l /dev/mapper/$N
echo "### page: sudo pvs; sudo lvs"; pvs; lvs --noheadings -o vg_name,lv_name | sort -u | head -5
echo "### page LVM: pvcreate, vgcreate qubes, lvcreate -T -n poolhd0 -l +100%FREE qubes, qvm-pool add"
pvcreate /dev/mapper/$N; vgcreate qubes /dev/mapper/$N; lvcreate -T -n poolhd0 -l +100%FREE qubes
echo "### devices file after pvcreate/vgcreate"; grep -v '^#' /etc/lvm/devices/system.devices
qvm-pool add poolhd0_qubes lvm_thin -o volume_group=qubes -o thin_pool=poolhd0 -o revisions_to_keep=2; echo "pool add rc=$?"
qvm-pool; qvm-pool info poolhd0_qubes
echo "### page: qvm-create -P poolhd0_qubes --label red <name>"
Q=e2e-exp-u51-hdd
qvm-create -P poolhd0_qubes --label red -t fedora-44-xfce $Q; qvm-prefs $Q netvm ''; qvm-prefs $Q memory 600; qvm-prefs $Q maxmem 0; qvm-prefs $Q qrexec_timeout 600
qvm-volume info $Q:private | grep -E "pool|vid"; qvm-volume info $Q:volatile | grep -E "pool|vid"
qvm-start $Q 2>&1 | tail -1
echo "### the qube writes LVM metadata (a VG named qubes_dom0, an LV named root) over its whole volatile volume"
timeout 600 qvm-run -p --no-gui -u root $Q 'swapoff -a; dd if=/dev/zero of=/dev/xvdc bs=1M count=8 status=none; pvcreate -ff -y /dev/xvdc >/dev/null 2>&1 || dnf -q -y install lvm2 >/dev/null 2>&1; pvcreate -ff -y /dev/xvdc && vgcreate qubes_dom0 /dev/xvdc && lvcreate -y -n root -L 8M qubes_dom0 && echo "guest VG written"' 2>&1 | tail -3
echo "### dom0 view (devices file in effect) vs the same scan with the devices file disabled"
pvs --nohints 2>&1; echo "--- pvs --devicesfile \"\" (what LVM would see without the devices file)"; pvs --nohints --devicesfile "" 2>&1 | grep -v -E "^\s*$" | head -12
echo "--- dom0 still works with its own VG name"; lvs qubes_dom0/root 2>&1 | tail -1; qvm-ls --raw-data -O name,state $Q
qvm-shutdown --wait $Q; qvm-remove -f $Q
echo "##### Btrfs variant on the same disk (page: mkfs.btrfs, mount -o compress, subvolume, qvm-pool add file-reflink)"
qvm-pool remove poolhd0_qubes; vgremove -y qubes; pvremove -y /dev/mapper/$N
echo "### devices file after vgremove/pvremove"; grep -v '^#' /etc/lvm/devices/system.devices
mkfs.btrfs -q -L u51data /dev/mapper/$N; mkdir -p /mnt/new_qube_storage; mount /dev/mapper/$N /mnt/new_qube_storage -o compress=zstd; btrfs subvolume create /mnt/new_qube_storage/qubes
qvm-pool add poolhd0_qubes file-reflink -o dir_path=/mnt/new_qube_storage/qubes -o revisions_to_keep=2; echo "pool add rc=$?"
qvm-create -P poolhd0_qubes --label red -t fedora-44-xfce $Q; qvm-prefs $Q netvm ''; qvm-prefs $Q memory 600; qvm-prefs $Q maxmem 0; qvm-prefs $Q qrexec_timeout 600
qvm-start $Q 2>&1 | tail -1
echo "### qube volumes as dom0 loop devices"; losetup -a | grep -c new_qube_storage; losetup -a | grep new_qube_storage | head -4
timeout 600 qvm-run -p --no-gui -u root $Q 'swapoff -a; dd if=/dev/zero of=/dev/xvdc bs=1M count=8 status=none; (command -v pvcreate >/dev/null || dnf -q -y install lvm2 >/dev/null 2>&1); pvcreate -ff -y /dev/xvdc && vgcreate qubes_dom0 /dev/xvdc && lvcreate -y -n root -L 8M qubes_dom0 && echo "guest VG written"' 2>&1 | tail -3
echo "### dom0 view (devices file) vs devices file disabled"
pvs --nohints 2>&1; echo "--- pvs --devicesfile \"\""; pvs --nohints --devicesfile "" 2>&1 | grep -v -E "^\s*$" | head -12
lvs qubes_dom0/root 2>&1 | tail -1
qvm-shutdown --wait $Q; qvm-remove -f $Q
echo "##### cleanup (pool, mount, LUKS mapping, crypttab line); devices file compared with the original"
qvm-pool remove poolhd0_qubes; umount /mnt/new_qube_storage; cryptsetup close $N
cp $L/crypttab.orig /etc/crypttab
diff <(grep -v '^#' $L/system.devices.orig) <(grep -v '^#' /etc/lvm/devices/system.devices) && echo "devices file entries unchanged from the original"

echo "=== END 70-secondary-storage $(date -u +%FT%TZ)"
touch /root/completion-20261212/EXP-U51/logs/70-secondary-storage.done
