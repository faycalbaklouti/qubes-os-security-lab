#!/bin/bash
echo "### 14-f01-injected $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
H=/usr/lib/udev/zvol_is_qubes_volume
Z=/usr/lib/udev/zvol_id
D=$(readlink -f /dev/zvol/zp/qubes/e2e-u49v-att1/private)
B=$(basename $D)
echo "e2e-u49v-att1 private volume: $D (holds the ext4 the qube wrote, label U49V-QUBE-WRITTE)"
cp -a $H /root/exp-u49-ver/zvol_is_qubes_volume.stock
show() {
  udevadm trigger --action=change --subsystem-match=block --sysname-match=$B
  udevadm settle --timeout=60
  p=$(udevadm info --query=property --name=$D)
  echo "  [$1] QUBES_IS_PART_OF_QVM_POOL=$(sed -n 's/^QUBES_IS_PART_OF_QVM_POOL=//p' <<<"$p") DM_UDEV_DISABLE_DISK_RULES_FLAG=$(sed -n 's/^DM_UDEV_DISABLE_DISK_RULES_FLAG=//p' <<<"$p") ID_FS_TYPE=$(sed -n 's/^ID_FS_TYPE=//p' <<<"$p") ID_FS_LABEL=$(sed -n 's/^ID_FS_LABEL=//p' <<<"$p")"
  echo "  [$1] /dev/disk/by-label/U49V-QUBE-WRITTE -> $(readlink /dev/disk/by-label/U49V-QUBE-WRITTE 2>/dev/null || echo none)"
  echo "  [$1] qvm-block: $(qvm-block ls 2>/dev/null | grep "^dom0:$B " || echo 'no dom0 entry')"
}
fail_zvol_id() { mount --bind /bin/false $Z; }
heal_zvol_id() { umount $Z; }
echo "=== 0. stock helper, zvol_id works"
show stock-ok
echo "=== 1. stock helper, zvol_id fails (exit 1, as on an open that times out)"
fail_zvol_id; echo "  helper output: [$($H $D)] rc=$?"; show stock-fail; heal_zvol_id; show stock-ok-again
echo "=== 2. patched helper, zvol_id fails"
sed -i -e 's|^if \[ "\$ret" != "0" \] ; then echo 0 ; exit ; fi|if [ "$ret" != "0" ] ; then exit 1 ; fi|' -e 's|^if \[ -z "\$dataset" \] ; then echo 0 ; exit ; fi|if [ -z "$dataset" ] ; then exit 1 ; fi|' $H
diff -u /root/exp-u49-ver/zvol_is_qubes_volume.stock $H | sed 's/^/  /'
fail_zvol_id; echo "  helper output: [$($H $D)] rc=$?"; show patched-fail; heal_zvol_id; show patched-ok
echo "=== 3. stock helper restored, zvol_id fails again"
cp -a /root/exp-u49-ver/zvol_is_qubes_volume.stock $H
rpm -V qubes-core-dom0-linux && echo "  rpm -V qubes-core-dom0-linux: clean"
fail_zvol_id; show reverted-fail; heal_zvol_id; show reverted-ok
mountpoint -q $Z && echo "WARNING zvol_id still bind-mounted" || echo "zvol_id restored"
