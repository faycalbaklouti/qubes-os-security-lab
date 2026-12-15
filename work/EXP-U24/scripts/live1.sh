#!/bin/bash
# EXP-U24 live check: does an HVM qube's Linux stubdomain (kernel shipped in xen-hvm-stubdom-linux) hold a PV network
# frontend whose backend is the net qube?  Throwaway qubes only, removed at the end.
set -u
D=/root/e2e/EXP-U24; mkdir -p $D
LOG=$D/live-stubdom-vif.log
NET=e2e-u24-net; HVM=e2e-u24-hvm
cleanup() {
  for q in $HVM $NET; do qvm-kill $q >/dev/null 2>&1; done
  sleep 2
  for q in $HVM $NET; do qvm-remove -f $q >/dev/null 2>&1; done
  echo "== cleanup: remaining e2e-u24 qubes: $(qvm-ls --raw-list 2>/dev/null | grep -c '^e2e-u24-')"
}
{
echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
cat /etc/qubes-release
rpm -q xen-hypervisor xen-hvm-stubdom-linux kernel-qubes-vm libvirt-daemon-xen | tr '\n' ' '; echo
echo "KSM: $(cat /sys/kernel/mm/ksm/run 2>/dev/null)"
xl info | grep -E "free_memory|xen_version|xen_extra"
echo "== pre: domains"; xl list
cleanup >/dev/null 2>&1
T=$(qubes-prefs default_template); echo "template=$T default_kernel=$(qubes-prefs default_kernel)"
qvm-create --class AppVM --template "$T" --label red --property provides_network=True --property netvm= --property memory=500 --property maxmem=0 --property vcpus=1 $NET && echo "created $NET"
qvm-create --class AppVM --template "$T" --label red --property virt_mode=hvm --property netvm=$NET --property memory=800 --property maxmem=0 --property vcpus=1 --property qrexec_timeout=150 $HVM && echo "created $HVM"
qvm-prefs $HVM | grep -E "^(virt_mode|netvm|kernel|kernelopts|ip|stubdom_mem|memory) " 
echo "== start $NET"; timeout 200 qvm-start $NET; echo "rc=$?"
echo "== start $HVM (background)"; (timeout 220 qvm-start $HVM > $D/hvm-start.out 2>&1; echo "qvm-start rc=$?" >> $D/hvm-start.out) &
ok=0
for i in $(seq 1 60); do
  sleep 3
  if xl list | grep -q "^$HVM-dm "; then
    st=$(xl network-list $HVM-dm 2>/dev/null | awk 'NR==2{print $5}')
    [ "$st" = "4" ] && { ok=1; break; }
  fi
done
echo "== waited $((i*3))s, stubdom vif connected=$ok"
echo "== xl list"; xl list
echo "== xl network-list $HVM-dm (stubdomain)"; xl network-list $HVM-dm
echo "== xl network-list $HVM (guest)"; xl network-list $HVM
sid=$(xl domid $HVM-dm 2>/dev/null); nid=$(xl domid $NET 2>/dev/null); gid=$(xl domid $HVM 2>/dev/null)
echo "domids: guest=$gid stubdom=$sid net=$nid"
echo "== xenstore: stubdomain vif frontend"
xenstore-ls -f /local/domain/$sid/device/vif 2>/dev/null | grep -E "backend|state|mac" 
echo "== xenstore: backend entries in net qube for the stubdomain"
xenstore-ls -f /local/domain/$nid/backend/vif/$sid 2>/dev/null | grep -E "frontend-id|state|/script|/ip|handle" | head -12
echo "== stubdomain type"; xl list -l $HVM-dm 2>/dev/null | grep -m3 -E '"type"|"kernel"|"domid"'
echo "== stubdomain console log (kernel version, network)"
grep -a -m1 "Linux version" /var/log/xen/console/guest-$HVM-dm.log
grep -a -i -E "xen_netfront|netfront|eth0|br0|vif" /var/log/xen/console/guest-$HVM-dm.log | head -12
wait
echo "== qvm-start output"; cat $D/hvm-start.out
echo "== post-start: xl network-list $HVM-dm"; xl network-list $HVM-dm 2>&1 | head -3
cleanup
echo "== post: domains"; xl list
echo "== end $(date -u +%FT%TZ)"
} > $LOG 2>&1
cat $LOG
