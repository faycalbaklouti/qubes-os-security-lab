#!/bin/bash
# EXP-U24 read-only dom0 facts (Qubes OS 4.3.2 bare metal)
D=/root/e2e/EXP-U24; mkdir -p $D; L=$D/dom0-facts.log
{
echo "== host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
cat /etc/qubes-release; echo "KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "== packages"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} buildtime=%{BUILDTIME:date} sig=%{SIGPGP:pgpsig}\n' xen-hypervisor xen-runtime xen-libs python3-xen xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full kernel kernel-qubes-vm libvirt-daemon-xen qubes-core-dom0 qubes-core-dom0-linux
echo "== enabled repos"; grep -E "^\[|^enabled" /etc/yum.repos.d/qubes-dom0.repo | paste - - 
echo "== uname"; uname -r
echo "== rpm -q --changelog xen-hypervisor (top 30)"; rpm -q --changelog xen-hypervisor | head -30
echo "== rpm -q --changelog kernel-6.18.66-2.qubes.fc41 (top 14)"; rpm -q --changelog kernel-6.18.66-2.qubes.fc41 | head -14
echo "== rpm -q --changelog xen-hvm-stubdom-linux (top 8)"; rpm -q --changelog xen-hvm-stubdom-linux | head -8
echo "== stubdom kernel image"; file /usr/libexec/xen/boot/qemu-stubdom-linux-kernel /usr/libexec/xen/boot/qemu-stubdom-linux-full-kernel | cut -c1-260
echo "== xl info"; xl info | grep -E "xen_version|xen_extra|xen_commandline|cc_compiler|virt_caps|total_memory|xen_scheduler"
echo "== xl dmesg (boot settings)"; xl dmesg | grep -E "Xen version|Built-in command line|Command line|Scrubbing|Speculative mitigation|Hardware hints|Hardware features|Compiled-in support|Xen settings|Support for HVM|Support for PV|XPTI|PV L1TF"
echo "== /boot/xen-4.19.6.config"; grep -vE "^$" /boot/xen-4.19.6.config | grep -E "PV32|PV_LINEAR|SHADOW_PAGING|HVM_FEP|MEM_PAGING|MEM_SHARING|XSM|ARGO|KEXEC|LIVEPATCH|TRACEBUFFER|SCRUB_DEBUG|CMDLINE|BIGMEM|GRANT_TABLE|SPECULATIVE|THUNK|IOMMU_QUARANTINE|CONFIG_DEBUG|XEN_SHSTK|XEN_IBT"
echo "== /etc/default/grub"; cat /etc/default/grub
echo "== xen.cfg"; ls -la /boot/efi/EFI/qubes/xen.cfg 2>&1
echo "== xenstored"; ps -eo args | grep -E "^/usr/sbin/[o]?xenstored" | head -2; ls /usr/sbin/oxenstored 2>&1
echo "== libvirt soft reset strings"; strings /usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so | grep -i "soft reset"
echo "== VM kernel default options"; for f in /var/lib/qubes/vm-kernels/*/default-kernelopts-common.txt; do echo "$f: $(cat $f)"; done
sed -n '72,80p' /usr/lib/python3.13/site-packages/qubes/config.py
echo "== dom0/VM kernel config (6.18.66-2)"; grep -E "INIT_ON_FREE|INIT_ON_ALLOC|XEN_SCRUB_PAGES|XEN_PVCALLS|NET_9P_XEN|XEN_SCSI_BACKEND|XEN_PCIDEV_BACKEND|XEN_NETDEV_BACKEND|XEN_BLKDEV_BACKEND|CONFIG_XEN_PRIVCMD|CPU_MITIGATIONS=" /boot/config-6.18.66-2.qubes.fc41.x86_64
echo "== libvirt template features"; sed -n '77,93p' /usr/share/qubes/templates/libvirt/xen.xml
echo "== dom0 kernel view of CPU vulnerabilities"; grep . /sys/devices/system/cpu/vulnerabilities/* | sed 's#/sys/devices/system/cpu/vulnerabilities/##'
echo "== end $(date -u +%FT%TZ)"
} > $L 2>&1
wc -l $L
