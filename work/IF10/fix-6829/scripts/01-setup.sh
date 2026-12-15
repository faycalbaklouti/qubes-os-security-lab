#!/bin/bash
# IF10 / qubes-issues#6829: create throwaway qubes in the private lab if10
set -u
L=/root/completion-20261212/IF10; mkdir -p $L
exec > >(tee -a $L/01-setup.log) 2>&1
echo "== 01-setup $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0 xen-runtime xen-libs xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full libvirt-daemon-driver-libxl kernel-qubes-vm
for q in fwa fwb; do
  qvm-check -q e2e-if10-$q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red \
     --prop provides_network=True --prop netvm=sys-net --prop memory=500 --prop maxmem=800 --prop vcpus=1 e2e-if10-$q
done
# HVM whose guest kernel does not use its PV network driver (keeps the emulated NIC, like an OS without Xen PV drivers)
qvm-check -q e2e-if10-hvm 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label orange \
   --prop virt_mode=hvm --prop memory=1200 --prop maxmem=1200 --prop vcpus=2 --prop netvm=e2e-if10-fwa e2e-if10-hvm
case "$(qvm-prefs e2e-if10-hvm kernelopts)" in
  *xen_emul_unplug=*) ;;
  *) qvm-prefs e2e-if10-hvm kernelopts "$(qvm-prefs e2e-if10-hvm kernelopts) xen_emul_unplug=ide-disks" ;;
esac
# control HVM with normal PV drivers (regression check)
qvm-check -q e2e-if10-hvmpv 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label yellow \
   --prop virt_mode=hvm --prop memory=1000 --prop maxmem=1000 --prop vcpus=1 --prop netvm=e2e-if10-fwa e2e-if10-hvmpv
for q in e2e-if10-fwa e2e-if10-fwb e2e-if10-hvm e2e-if10-hvmpv; do qvm-prefs $q qrexec_timeout 600; done
for q in e2e-if10-hvm e2e-if10-hvmpv; do echo "-- $q"; qvm-prefs $q | grep -E '^(virt_mode|kernel|kernelopts|netvm|ip|mac|memory) '; qvm-features $q; done
echo "== starting $(date -u +%T)"
qvm-start e2e-if10-fwa && qvm-start e2e-if10-fwb && echo FW_STARTED
qvm-start e2e-if10-hvm && echo HVM_STARTED
xl list
echo "== 01-setup done $(date -u +%FT%TZ)"
