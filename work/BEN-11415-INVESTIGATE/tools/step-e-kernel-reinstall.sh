#!/bin/sh
W=/root/completion-20261212/BEN-11415-INVESTIGATE
cd $W
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
rpm -q anti-evil-maid grub2-tools kernel
script -q -e -c "stty rows 24 cols 80; qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y kernel-6.18.66-2.qubes.33.fc41" $W/kernel-reinstall.typescript > /dev/null 2>&1
echo "script rc=$?"
echo "raw stream counts in kernel-reinstall.typescript:"; sh $W/counts.sh $W/kernel-reinstall.typescript
echo "Generating-grub lines (raw): $(grep -a -o 'Generating grub configuration file' $W/kernel-reinstall.typescript | wc -l)"
echo "STEP_E_DONE $(date -u +%FT%TZ)"
