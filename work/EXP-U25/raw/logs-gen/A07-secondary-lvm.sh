set -u
echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "## devices file before: $(ls /etc/lvm/devices/system.devices 2>&1)"
lsblk -d -o NAME,SIZE,TYPE,MODEL | grep -v loop
D=$(lsblk -dn -o NAME,SIZE | awk '$2=="20G"{print "/dev/"$1}' | head -1)
echo "## second disk: $D (prepared as in the Qubes secondary-storage guide: LUKS, PV, VG, thin pool, qvm-pool)"
echo -n qubeslab | cryptsetup -q luksFormat --type luks2 "$D" - 2>&1
echo -n qubeslab | cryptsetup open "$D" u25data-luks --key-file - 2>&1
pvcreate /dev/mapper/u25data-luks 2>&1
echo "## devices file after pvcreate: $(ls /etc/lvm/devices/system.devices 2>&1)"; cat /etc/lvm/devices/system.devices 2>/dev/null
vgcreate u25data /dev/mapper/u25data-luks 2>&1
lvcreate -T -n poolhd0 -l 90%FREE u25data 2>&1 | tail -2
echo "## devices file after vgcreate/lvcreate: $(ls /etc/lvm/devices/system.devices 2>&1)"; cat /etc/lvm/devices/system.devices 2>/dev/null
qvm-pool add u25lvm lvm_thin -o volume_group=u25data,thin_pool=poolhd0 2>&1
qvm-pool info u25lvm 2>&1 | head -8
NH=--nohints
echo "## pvs/vgs now (guest volatile PV from e2e-u25-vol, if running, shown here when lvm reads it)"
pvs $NH -o pv_name,vg_name 2>&1; vgs $NH -o vg_name,pv_count,lv_count 2>&1
