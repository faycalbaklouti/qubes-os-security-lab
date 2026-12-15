#!/bin/bash
# EXP-U2-02 control on a stock Anaconda LVM install (system.devices present): guest PV on a file-pool volume
Q=e2e-u2v-lvm
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q lvm2 qubes-core-dom0-linux; rpm -qi lvm2 | grep Vendor
r() { echo "\$ $*"; "$@"; echo "[exit $?]"; }
r ls -la /etc/lvm/devices/
r lvmdevices
r lvmconfig --type full devices/use_devicesfile devices/global_filter devices/scan_lvs
qvm-check -q $Q 2>/dev/null && qvm-remove -f $Q
r qvm-create -C AppVM -t fedora-44-xfce -l red -P varlibqubes --prop memory=400 --prop maxmem=400 --prop netvm= --prop vcpus=1 $Q
r qvm-start $Q
echo "\$ losetup -l | grep $Q"; losetup -l -O NAME,BACK-FILE | grep $Q
echo "[$Q]# write the 2 MiB PV image (VG u2v_guestvg) onto xvdc, the qube's own volatile disk"
qvm-run -p -u root $Q 'swapoff -a; cat > /tmp/pv.img; dd if=/tmp/pv.img of=/dev/xvdc bs=1M conv=notrunc oflag=direct 2>&1 | tail -1; sync' < /root/e2e/exp-u2-ver/pv-harmless.img
r pvs --nohints -o pv_name,vg_name
r vgs --nohints -o vg_name,pv_count,lv_count
echo "\$ pvs --nohints --config devices/use_devicesfile=0 -o pv_name,vg_name   (what the same lvm reports without the devices file)"
pvs --nohints --config devices/use_devicesfile=0 -o pv_name,vg_name; echo "[exit $?]"
r qvm-shutdown --wait $Q
r qvm-remove -f $Q
r pvs --nohints -o pv_name,vg_name
