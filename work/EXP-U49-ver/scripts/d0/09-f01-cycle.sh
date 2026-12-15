#!/bin/bash
ARM=${1:-stock}
echo "### 09-f01-cycle arm=$ARM $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
H=/usr/lib/udev/zvol_is_qubes_volume
if [ "$ARM" = patched ]; then
  cp -a $H /root/exp-u49-ver/zvol_is_qubes_volume.stock
  sed -i -e 's|^if \[ "\$ret" != "0" \] ; then echo 0 ; exit ; fi|if [ "$ret" != "0" ] ; then exit 1 ; fi|' -e 's|^if \[ -z "\$dataset" \] ; then echo 0 ; exit ; fi|if [ -z "$dataset" ] ; then exit 1 ; fi|' $H
  diff -u /root/exp-u49-ver/zvol_is_qubes_volume.stock $H
fi
sha256sum $H
for q in $(qvm-ls --raw-list | grep '^e2e-u49v-att'); do qvm-check -q --running $q && qvm-shutdown --wait $q; done
udevadm control --log-level=debug
S=$(date '+%F %T')
echo "--- trigger: zpool export zp; zpool import -d /dev/disk/by-id zp (reimport of the host pool, as at boot)"
time zpool export zp
time zpool import -d /dev/disk/by-id zp
for i in $(seq 1 60); do [ $(ls /sys/class/block | grep -c '^zd') -ge 202 ] && break; sleep 5; done
udevadm settle --timeout=600
udevadm control --log-level=info
bash /root/exp-u49-ver/run/obs-f01.sh "cycle-$ARM" "$S"
if [ "$ARM" = patched ]; then
  cp -a /root/exp-u49-ver/zvol_is_qubes_volume.stock $H
  rpm -V qubes-core-dom0-linux && echo "restored: rpm -V qubes-core-dom0-linux clean"
fi
