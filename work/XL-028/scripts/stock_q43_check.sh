#!/bin/bash
set -euo pipefail

date -u
hostname
cat /proc/sys/kernel/random/boot_id
echo "KSM: $(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A)"
rpm -q xen-hypervisor xen-libs xen-runtime libvirt-daemon-driver-libxl qubes-core-dom0
xl info | grep -E "xen_version|xen_extra|xen_scheduler|virt_caps|cc_compiler|total_memory|nr_cpus"

cleanup() {
  for vm in e2e-xl028-app1 e2e-xl028-net2 e2e-xl028-net1 e2e-xl028-debnet; do
    qvm-kill "$vm" 2>/dev/null || true
  done
  sleep 2
  for vm in e2e-xl028-app1 e2e-xl028-net2 e2e-xl028-net1 e2e-xl028-debnet; do
    qvm-remove -f "$vm" 2>/dev/null || true
  done
}
trap cleanup EXIT

qvm-create --template fedora-44-xfce --label red e2e-xl028-net1
qvm-prefs e2e-xl028-net1 provides_network True
qvm-prefs e2e-xl028-net1 netvm ""
qvm-prefs e2e-xl028-net1 memory 400
qvm-prefs e2e-xl028-net1 maxmem 800

qvm-create --template fedora-44-xfce --label orange e2e-xl028-net2
qvm-prefs e2e-xl028-net2 provides_network True
qvm-prefs e2e-xl028-net2 netvm ""
qvm-prefs e2e-xl028-net2 memory 400
qvm-prefs e2e-xl028-net2 maxmem 800

qvm-create --template debian-13-xfce --label yellow e2e-xl028-debnet
qvm-prefs e2e-xl028-debnet provides_network True
qvm-prefs e2e-xl028-debnet netvm ""
qvm-prefs e2e-xl028-debnet memory 400
qvm-prefs e2e-xl028-debnet maxmem 800

qvm-create --template fedora-44-xfce --label blue e2e-xl028-app1
qvm-prefs e2e-xl028-app1 netvm e2e-xl028-net1
qvm-prefs e2e-xl028-app1 memory 400
qvm-prefs e2e-xl028-app1 maxmem 800

qvm-start e2e-xl028-net1
qvm-start e2e-xl028-net2
NET1_XID=$(qvm-prefs e2e-xl028-net1 xid)
qvm-run --pass-io -u root e2e-xl028-net1 '
  rpm -q xen-libs xen-runtime qubes-core-agent-networking nftables
  mkdir -p /rw/config/network-hooks.d
  printf "#!/bin/bash\nprintf \"%%s args: %%s\n\" \"\$(date -u +%%Y-%%m-%%dT%%H:%%M:%%SZ)\" \"\$*\" >> /tmp/xl028-vif-hooks.log\n" > /rw/config/network-hooks.d/99-log-xl028.sh
  chmod +x /rw/config/network-hooks.d/99-log-xl028.sh
'

LIBXL_LINES=$(wc -l < /var/log/libvirt/libxl/libxl-driver.log 2>/dev/null || echo 0)
qvm-start e2e-xl028-app1
qvm-run --pass-io -u root e2e-xl028-app1 'GW=$(ip -4 route | awk "/default/{print \$3}"); ping -c 2 -W 2 "$GW"'
qvm-prefs e2e-xl028-app1 netvm e2e-xl028-net2
qvm-run --pass-io -u root e2e-xl028-net1 "cat /var/log/xen/xldevd.log; cat /tmp/xl028-vif-hooks.log; nft list set ip qubes allowed; nft list set ip qubes downstream; xenstore-ls /local/domain/$NET1_XID/backend/vif 2>&1 || true"
tail -n +$((LIBXL_LINES + 1)) /var/log/libvirt/libxl/libxl-driver.log 2>/dev/null || true

LOOPDEV=$(qvm-run --pass-io -u root e2e-xl028-net1 'truncate -s 4M /tmp/testblk.img && losetup --find --show /tmp/testblk.img' | tr -d '\r\n' | sed 's|/dev/||')
qvm-block attach e2e-xl028-app1 "e2e-xl028-net1:$LOOPDEV"
qvm-block detach e2e-xl028-app1 "e2e-xl028-net1:$LOOPDEV"
qvm-run --pass-io -u root e2e-xl028-net1 "cat /var/log/xen/xldevd.log; xenstore-ls /local/domain/$NET1_XID/backend/vbd 2>&1 || true; losetup -d /dev/$LOOPDEV 2>/dev/null || true"
