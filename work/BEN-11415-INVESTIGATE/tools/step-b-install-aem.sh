#!/bin/sh
W=/root/completion-20261212/BEN-11415-INVESTIGATE
cd $W
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
rpm -q anti-evil-maid grub2-tools xen-hypervisor
script -q -e -c "stty rows 24 cols 80; qubes-dom0-update --enablerepo=qubes-dom0-current-testing -y anti-evil-maid" $W/aem-install.typescript > /dev/null 2>&1
echo "script rc=$?"
rpm -q anti-evil-maid tboot tpm-extra trousers-changer
ls -la /etc/grub.d/
sha256sum /etc/grub.d/19_linux_xen_tboot
echo "raw stream counts in aem-install.typescript:"; sh $W/counts.sh $W/aem-install.typescript
echo "STEP_B_DONE $(date -u +%FT%TZ)"
