#!/bin/sh
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run 2>/dev/null) at $(date -u +%FT%TZ)"
rpm -q xen-hypervisor qubes-core-dom0 libvirt-daemon-driver-libxl 2>/dev/null
for d in $(xl list | awk 'NR>1 {print $1}'); do
  id=$(xl domid "$d")
  t=$(xl list -l "$d" 2>/dev/null | grep -m1 -o '"type": "[a-z]*"')
  tgt=$(xenstore-read /local/domain/$id/target 2>/dev/null)
  echo "domain $d id=$id $t target=${tgt:-none}"
done
xl dmesg | grep -i -E "Shared EPT|I/O virtualisation|Interrupt remapping|VT-d" | head -8
xl info | grep -E "virt_caps|xen_version|xen_extra"
