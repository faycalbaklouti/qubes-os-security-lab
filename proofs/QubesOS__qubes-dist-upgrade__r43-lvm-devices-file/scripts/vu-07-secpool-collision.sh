#!/bin/bash
# EXP-U25-ver, finding 01: what sys-net can do after the upgrade. A second LVM disk is set up as the secondary-storage
# guide describes (LUKS, pvcreate, vgcreate, lvcreate -T, qvm-pool add); then sys-net, whose encrypted volatile volume
# the stock upgrade put into the devices file, writes a VG with the same name onto that volume.
# Run unchanged on the stock-upgraded system (arm 1) and on the patched-upgraded system (arm 2).
set -u
R=/root/ver; DF=/etc/lvm/devices/system.devices; T=$(qubes-prefs default_template)
wait_qrexec() { local i; for i in $(seq 1 120); do
    if [ -S "/var/run/qubes/qrexec.$1" ] && timeout 15 qvm-run -p -u root "$1" true >/dev/null 2>&1; then return 0; fi; sleep 2; done
  echo "WARN: qrexec wait timed out for $1"; return 1; }
stop_vm() { qvm-shutdown --wait --timeout 120 "$1" 2>/dev/null || qvm-kill "$1" 2>/dev/null || true; udevadm settle; sleep 1; }
dfile() { echo "   devices file:"; grep -E '^IDTYPE=' $DF 2>&1 | sed -E 's/ DEVNAME=[^ ]+//; s/^/     /'; }
sysnet_write() { timeout 120 qvm-run -p -u root sys-net "cat > /tmp/blob.img; swapoff -a 2>/dev/null; dd if=/tmp/blob.img of=/dev/xvdc bs=1M conv=notrunc,fsync oflag=direct status=none && echo $2" < "$1"; }

echo "## TAG=${1:-VU-07-SECPOOL} start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; rpm -q lvm2 qubes-core-dom0 qubes-dist-upgrade | paste -sd' '
echo "running: $(qvm-ls --running --raw-list | paste -sd' ')"; echo "default template: $T"
qvm-pool info vm-pool | grep -E '^(driver|ephemeral_volatile)' | paste -sd' '
dfile
echo "## 1. second LVM disk as in the secondary-storage guide"
rm -f /root/ver-sec.img; truncate -s 4G /root/ver-sec.img
SL=$(losetup -f --show /root/ver-sec.img)
echo -n verpass | cryptsetup luksFormat -q --batch-mode "$SL" -
echo -n verpass | cryptsetup open "$SL" ver-sec-luks -
udevadm settle
pvcreate /dev/mapper/ver-sec-luks 2>&1 | sed 's/^/   /'
vgcreate ver_secpool /dev/mapper/ver-sec-luks 2>&1 | sed 's/^/   /'
lvcreate -T -n poolhd0 -l 85%FREE ver_secpool 2>&1 | sed 's/^/   /'
dfile
qvm-pool add verlvm lvm_thin -o volume_group=ver_secpool -o thin_pool=poolhd0 2>&1 | tail -1
qvm-create --class AppVM --template "$T" --label green -P verlvm --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 e2e-u25v-lvmq 2>&1 | tail -1
timeout 900 qvm-start e2e-u25v-lvmq; echo "start of a qube in the second pool, before: rc=$?"
wait_qrexec e2e-u25v-lvmq; stop_vm e2e-u25v-lvmq
echo "## 2. sys-net writes a VG named ver_secpool onto its own volatile volume"
sysnet_write $R/pv-ver-secpool.img SYSNET_WROTE_COLLIDING_VG
rm -f /run/lvm/hints
echo "   dom0 pvs:"; pvs --nohints -o pv_name,vg_name,vg_uuid 2>&1 | sed 's/^/     /'
echo "## 3. qube operations on the second pool"
timeout 300 qvm-start e2e-u25v-lvmq 2>&1 | sed 's/^/   /'; echo "start rc=${PIPESTATUS[0]}"
stop_vm e2e-u25v-lvmq
qvm-create --class AppVM --template "$T" --label green -P verlvm --prop netvm= e2e-u25v-lvmq2 2>&1 | sed 's/^/   /'; echo "create rc=${PIPESTATUS[0]}"
qvm-volume extend e2e-u25v-lvmq:private 2684354560 2>&1 | sed 's/^/   /'; echo "extend rc=${PIPESTATUS[0]}"
echo "## 4. the default pool (vm-pool) at the same time"
qvm-create --class AppVM --template "$T" --label blue --prop netvm= --prop memory=500 --prop maxmem=500 --prop qrexec_timeout=600 e2e-u25v-dflt 2>&1 | sed 's/^/   /'; echo "create on vm-pool rc=${PIPESTATUS[0]}"
timeout 900 qvm-start e2e-u25v-dflt 2>&1 | sed 's/^/   /'; echo "start on vm-pool rc=${PIPESTATUS[0]}"
stop_vm e2e-u25v-dflt
echo "## 5. sys-net goes back to its earlier payload (VG ver_guestvg); the second pool works again?"
sysnet_write $R/pv-ver-guestvg.img SYSNET_RESTORED_PAYLOAD
rm -f /run/lvm/hints
timeout 900 qvm-start e2e-u25v-lvmq 2>&1 | sed 's/^/   /'; echo "start rc=${PIPESTATUS[0]}"
stop_vm e2e-u25v-lvmq
echo "## cleanup"
for q in e2e-u25v-lvmq e2e-u25v-lvmq2 e2e-u25v-dflt; do qvm-check -q $q 2>/dev/null && qvm-remove -f $q 2>&1 | tail -1; done
qvm-pool remove verlvm 2>&1 | tail -1
vgremove -ff -y ver_secpool 2>&1 | tail -1
pvremove -ff -y /dev/mapper/ver-sec-luks 2>&1 | tail -1
lvmdevices --deldev /dev/mapper/ver-sec-luks 2>&1 | tail -1
cryptsetup close ver-sec-luks; losetup -d "$SL"; rm -f /root/ver-sec.img
dfile
echo "   dom0 pvs:"; pvs --nohints -o pv_name,vg_name 2>&1 | sed 's/^/     /'
echo "VU-07 DONE $(date -u +%FT%TZ)"
