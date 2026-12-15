#!/bin/bash
# R4.2.4 as installed on Btrfs, no LVM in dom0: sys-net and a qube "work" write a prepared volume group onto their
# volatile volume at every boot. Lab transport settings are marked as such.
set -u
T=/root/t
. $T/lib.sh
echo "## prep date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release; uname -r; rpm -q lvm2 qubes-core-dom0 qubes-release | paste -sd' '
echo "root filesystem: $(findmnt -no SOURCE,FSTYPE /)"; qvm-pool list
echo "## lab transport: Xen console on com1, root console on hvc1, long qrexec timeouts"
sed -i 's/ console=none / /' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tail -1
grep '^GRUB_CMDLINE_XEN_DEFAULT' /etc/default/grub
mkdir -p /etc/systemd/system/getty.target.d
printf '[Unit]\nWants=serial-getty@hvc1.service\n' > /etc/systemd/system/getty.target.d/lab-transport.conf
qubes-prefs default_qrexec_timeout 600
for q in $(qvm-ls --raw-list | grep -v '^dom0$'); do qvm-prefs "$q" qrexec_timeout 600; done
qvm-ls --raw-data --fields name,klass,state,template,virt_mode | paste -sd' '
qvm-create --class AppVM --template "$(qubes-prefs default_template)" --label red --prop netvm= --prop memory=500 --prop maxmem=500 work; echo "create work rc=$?"
qvm-volume info work:volatile | grep -E '^(pool|vid)' | paste -sd' '
sha256sum $T/vg-qube_netvg.img $T/vg-qube_workvg.img
vg_writer() {  # <qube> <image>
    echo "## $1 writes $(basename "$2") onto /dev/xvdc at every boot"
    timeout 900 qvm-start --skip-if-running "$1"; echo "start $1 rc=$?"
    wait_qrexec "$1"
    timeout 60 qvm-run -p -u root "$1" 'mkdir -p /rw/hdr /rw/config; cat > /rw/hdr/pv.img; sha256sum /rw/hdr/pv.img' < "$2"
    timeout 60 qvm-run -p -u root "$1" 'cat > /rw/config/rc.local; chmod +x /rw/config/rc.local; cat /rw/config/rc.local' < $T/qube-rc.local
}
vg_writer sys-net $T/vg-qube_netvg.img
vg_writer work $T/vg-qube_workvg.img
qvm-prefs work autostart True
echo "## all qubes restarted, as after a boot"
qvm-shutdown --wait --all 2>&1 | tail -1
timeout 1200 qvm-start sys-net sys-firewall sys-usb work; echo "start rc=$?"
wait_written sys-net; wait_written work
echo "## network from sys-firewall: HTTP status $(timeout 120 qvm-run -p -u root sys-firewall 'curl -sS -o /dev/null -w "%{http_code}" https://yum.qubes-os.org/r4.3/current/dom0/fc41/repodata/repomd.xml' 2>&1)"
bash $T/observe.sh R4.2-ON-BTRFS-PREPARED
echo "PREP DONE $(date -u +%FT%TZ)"
