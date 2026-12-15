#!/bin/bash
# EXP-U25-ver, finding 01: cases the upgrade run itself did not exercise, run by hand on the patched-upgraded system
# (arm 2) with the import code of both packages (stage5-stock.sh and stage5-patched.sh, cut verbatim from the
# packages and run with bash -e, as the upgrade script runs them). The devices file is saved first and put back.
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices
state() {
  if [ -e $DF ]; then echo "   devices file entries: $(grep -cE '^IDTYPE=' $DF)"; grep -E '^IDTYPE=' $DF | sed -E 's/ DEVNAME=[^ ]+//; s/^/     /'
  else echo "   devices file: absent"; fi
  echo "   dom0 pvs: $(pvs --nohints --noheadings -o pv_name,vg_name 2>&1 | sed 's/^ *//' | paste -sd';')"; }
run() { echo "-- run $1"; bash -e "$R/$1" 2>&1 | sed 's/^/   | /'; echo "   exit status: ${PIPESTATUS[0]}"; state; }
sysnet_write() { timeout 120 qvm-run -p -u root sys-net "cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo $2" < "$1"; }

echo "## TAG=VU-06-IMPORT-CASES start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
sha256sum $R/stage5-stock.sh $R/stage5-patched.sh
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"
timeout 60 qvm-run -p -u root sys-net 'dmesg | grep "ver: guest PV" | tail -1' 2>&1
cp -a $DF $R/system.devices.saved
state
echo "   without the devices file dom0 would see: $(pvs --nohints --noheadings --devicesfile '' -o pv_name,vg_name 2>&1 | sed 's/^ *//' | paste -sd';')"

echo; echo "=== F1: a second LVM disk (LUKS, VG ver_secvg) exists when the import runs: it must be imported too ==="
rm -f /root/ver-sec2.img; truncate -s 1G /root/ver-sec2.img
SL=$(losetup -f --show /root/ver-sec2.img)
echo -n verpass | cryptsetup luksFormat -q --batch-mode "$SL" -
echo -n verpass | cryptsetup open "$SL" ver-sec2-luks -
udevadm settle
pvcreate /dev/mapper/ver-sec2-luks 2>&1 | sed 's/^/   /'
vgcreate ver_secvg /dev/mapper/ver-sec2-luks 2>&1 | sed 's/^/   /'
lvcreate -an -Zn -n data -L 64M ver_secvg 2>&1 | sed 's/^/   /'
rm -f $DF /run/lvm/hints
echo "--- patched code"; run stage5-patched.sh
rm -f $DF /run/lvm/hints
echo "--- official code"; run stage5-stock.sh
rm -f $DF /run/lvm/hints

echo; echo "=== F2: lvm.conf carries its own global_filter (only the root LUKS device): the import must keep it ==="
cp -a /etc/lvm/lvm.conf $R/lvm.conf.saved
ROOTPV=$(pvs --nohints --noheadings -o pv_name -S vg_name=qubes_dom0 | tr -d ' ')
python3 - "$ROOTPV" <<'PY'
import re
import sys
p = "/etc/lvm/lvm.conf"
s = open(p).read()
flt = '\tglobal_filter = [ "a|^%s$|", "r|.*|" ]\n' % sys.argv[1]
assert re.search(r"^devices \{\n", s, re.M)
open(p, "w").write(re.sub(r"^devices \{\n", "devices {\n" + flt, s, count=1, flags=re.M))
PY
echo "   lvm.conf now: $(lvmconfig --typeconfig current devices/global_filter 2>&1)"
echo "--- patched code"; run stage5-patched.sh
cp -a $R/lvm.conf.saved /etc/lvm/lvm.conf
echo "   lvm.conf restored: $(lvmconfig --typeconfig current devices/global_filter 2>&1 | paste -sd' ')"
rm -f $DF /run/lvm/hints

echo; echo "=== F3: sys-net shows a VG that is also named qubes_dom0 while the import runs ==="
sysnet_write $R/pv-ver-qubes-dom0.img SYSNET_WROTE_VG_NAMED_qubes_dom0
echo "   without a devices file dom0 sees:"; pvs --nohints --devicesfile '' -o pv_name,vg_name,vg_uuid 2>&1 | sed 's/^/     /'
echo "--- official code"; run stage5-stock.sh
rm -f $DF /run/lvm/hints
echo "--- patched code"; run stage5-patched.sh
sysnet_write $R/pv-ver-guestvg.img SYSNET_RESTORED_PAYLOAD

echo; echo "## cleanup: remove the second disk, put the saved devices file back"
vgremove -ff -y ver_secvg 2>&1 | tail -1
pvremove -ff -y /dev/mapper/ver-sec2-luks 2>&1 | tail -1
cryptsetup close ver-sec2-luks; losetup -d "$SL"; rm -f /root/ver-sec2.img
cp -a $R/system.devices.saved $DF; rm -f /run/lvm/hints
lvmdevices --check 2>&1 | sed 's/^/   /'; echo "lvmdevices --check rc=${PIPESTATUS[0]}"
state
echo "VU-06 DONE $(date -u +%FT%TZ)"
