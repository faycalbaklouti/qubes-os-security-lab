#!/bin/bash
# Stage 5 run again on the system that was upgraded with this change. Each run is the real --finalize of the
# installed package; --skip-template-upgrade --skip-standalone-upgrade only leaves out its per-template step.
set -u
T=/root/t
. $T/lib.sh
OFF=$T/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm; PAT=$T/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm
use() { rpm -U --oldpackage --quiet "$1"; echo "   installed: $(rpm -q qubes-dist-upgrade)"; }
fresh() { rm -f $DF /run/lvm/hints; echo "   devices file removed"; }
sysnet_write() { timeout 120 qvm-run -p -u root sys-net "cat > /tmp/vg.img && dd if=/tmp/vg.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo '   sys-net wrote $(basename "$1")'" < "$1"; }
echo "## stage 5 cases start=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
wait_written sys-net; wait_written work
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"
echo "devices file at the start:"; devfile
echo "every PV dom0 could scan: $(pvs "${NH[@]}" --devicesfile '' --noheadings -o pv_name,vg_name 2>&1 | sed 's/^ *//' | paste -sd';')"

echo; echo "=== 1: devices file removed, official package"
fresh; use $OFF; finalize; echo "devices file:"; devfile
echo; echo "=== 2: devices file removed, this change"
fresh; use $PAT; finalize; echo "devices file:"; devfile
echo; echo "=== 3: this change again, on the file it has just written"
finalize; echo "devices file:"; devfile
echo "   lines that mention global_filter in the output of that run: $(python3 $T/clean-log.py $T/run/finalize.raw 2>/dev/null | grep -c -i global_filter)"
echo; echo "=== 4: this change on an empty devices file"
: > $DF; rm -f /run/lvm/hints; echo "   devices file emptied"
finalize; echo "devices file:"; devfile

echo; echo "=== 5: a second LUKS volume group exists when the import runs"
rm -f $T/second.img; truncate -s 1G $T/second.img; SL=$(losetup -f --show $T/second.img)
echo -n secondpass | cryptsetup luksFormat -q --batch-mode "$SL" -
echo -n secondpass | cryptsetup open "$SL" second-luks -
udevadm settle
pvcreate /dev/mapper/second-luks 2>&1 | sed 's/^/   /'; vgcreate second_vg /dev/mapper/second-luks 2>&1 | sed 's/^/   /'
lvcreate -an -Zn -n data -L 64M second_vg 2>&1 | sed 's/^/   /'
fresh; finalize; echo "devices file:"; devfile

echo; echo "=== 6: a volume group on a device the R4.2 default rejects (a plain loop device)"
rm -f $T/plain.img; truncate -s 256M $T/plain.img; PL=$(losetup -f --show $T/plain.img)
pvcreate "$PL" 2>&1 | sed 's/^/   /'; vgcreate plain_vg "$PL" 2>&1 | sed 's/^/   /'
lvcreate -an -Zn -n data -L 64M plain_vg 2>&1 | sed 's/^/   /'
echo "--- 6a: no global_filter in lvm.conf"
fresh; finalize; echo "devices file:"; devfile
echo "--- 6b: lvm.conf sets a global_filter that accepts LUKS devices and that loop device"
cp -a /etc/lvm/lvm.conf $T/lvm.conf.saved
sed -i "0,/^devices {/s##devices {\n\tglobal_filter = [ \"a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|\", \"a|^$PL\$|\", \"r|.*|\" ]#" /etc/lvm/lvm.conf
echo "   lvm.conf now has: $(lvmconfig --typeconfig current | grep '^\s*global_filter=')"
fresh; finalize; echo "devices file:"; devfile
cp -a $T/lvm.conf.saved /etc/lvm/lvm.conf
echo "   lvm.conf put back: global_filter set: $(lvmconfig --typeconfig current | grep -c '^\s*global_filter=')"
vgremove -ff -y plain_vg 2>&1 | tail -1 | sed 's/^/   /'; pvremove -ff -y "$PL" 2>&1 | tail -1 | sed 's/^/   /'; losetup -d "$PL"; rm -f $T/plain.img
vgremove -ff -y second_vg 2>&1 | tail -1 | sed 's/^/   /'; pvremove -ff -y /dev/mapper/second-luks 2>&1 | tail -1 | sed 's/^/   /'
cryptsetup close second-luks; losetup -d "$SL"; rm -f $T/second.img

echo; echo "=== 7: sys-net shows a volume group that is also named qubes_dom0 while the import runs"
sysnet_write $T/vg-qubes_dom0.img
echo "   every PV dom0 could scan: $(pvs "${NH[@]}" --devicesfile '' --noheadings -o pv_name,vg_name 2>&1 | sed 's/^ *//' | paste -sd';')"
echo "--- 7a: official package"
fresh; use $OFF; finalize; echo "devices file:"; devfile
echo "--- 7b: this change"
fresh; use $PAT; finalize; echo "devices file:"; devfile
sysnet_write $T/vg-qube_netvg.img

echo; echo "=== end state"
fresh; finalize; echo "devices file:"; devfile
lvmdevices --check 2>&1 | sed 's/^ */   | /'; echo "   lvmdevices --check rc=${PIPESTATUS[0]}"
pvs "${NH[@]}" -o pv_name,vg_name 2>&1 | sed 's/^/   /'
echo "STAGE 5 CASES DONE $(date -u +%FT%TZ)"
