#!/bin/bash
# R4.2.4 as installed: turn on the two storage setups QSB-078 names, and let two qubes build a volume group and
# write it onto their volatile volume at every boot. Lab transport settings are marked as such.
set -u
T=/root/t
. $T/lib.sh
echo "## prep date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q lvm2 qubes-core-dom0 qubes-release | paste -sd' '
echo "## lab transport: Xen console on com1, long qrexec timeouts"
sed -i 's/ console=none / /' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tail -1
grep '^GRUB_CMDLINE_XEN_DEFAULT' /etc/default/grub
qubes-prefs default_qrexec_timeout 600
for q in $(qvm-ls --raw-list | grep -v '^dom0$'); do qvm-prefs "$q" qrexec_timeout 600; done
qvm-ls --raw-data --fields name,klass,state,template,virt_mode | paste -sd' '

echo "## setup (b) of QSB-078: ephemeral volatile volumes on the default pool"
qvm-shutdown --wait --all 2>&1 | tail -1
qvm-pool set vm-pool -o ephemeral_volatile=True
qvm-pool info vm-pool | grep -E '^(driver|ephemeral_volatile|volume_group|thin_pool)' | paste -sd' '
echo "## setup (a) of QSB-078: a qube on the non-LVM pool next to the LVM pool"
qvm-pool info varlibqubes | grep -E '^(driver|dir_path)' | paste -sd' '
qvm-create --class AppVM --template "$(qubes-prefs default_template)" --label red -P varlibqubes --prop netvm= --prop memory=500 --prop maxmem=500 work; echo "create work rc=$?"
qvm-volume info work:volatile | grep -E '^(pool|vid)' | paste -sd' '

vg_writer() {  # <qube> <volume group name>
    echo "## $1 builds the volume group $2 and writes it onto /dev/xvdc at every boot"
    timeout 900 qvm-start --skip-if-running "$1"; echo "start $1 rc=$?"
    wait_qrexec "$1"
    timeout 60 qvm-run -p -u root "$1" 'rpm -q lvm2; mkdir -p /rw/hdr /rw/config; cat > /rw/hdr/build-vg.sh; chmod +x /rw/hdr/build-vg.sh' < $T/qube-build-vg.sh
    timeout 300 qvm-run -p -u root "$1" "/rw/hdr/build-vg.sh $2 /rw/hdr/pv.img" 2>&1; echo "build rc=$?"
    timeout 60 qvm-run -p -u root "$1" 'cat > /rw/config/rc.local; chmod +x /rw/config/rc.local; /rw/config/rc.local; dmesg | grep "volume group written" | tail -1' < $T/qube-rc.local
}
vg_writer sys-net qube_netvg
vg_writer work qube_workvg
qvm-prefs work autostart True
timeout 900 qvm-start --skip-if-running sys-firewall sys-usb 2>&1; echo "start sys-firewall sys-usb rc=$?"
echo "## network from sys-firewall: HTTP status $(timeout 120 qvm-run -p -u root sys-firewall 'curl -sS -o /dev/null -w "%{http_code}" https://yum.qubes-os.org/r4.3/current/dom0/fc41/repodata/repomd.xml' 2>&1)"
echo "PREP DONE $(date -u +%FT%TZ)"
