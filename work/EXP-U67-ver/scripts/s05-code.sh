#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
X=$V/src/xen.git
T=$V/src/x-4.19.6-9
exec > >(tee $V/logs/05-directmap-tail-libxl-destroy.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
echo "######## 4.19.6-9 setup.c 1582-1650: how RAM heads/tails are mapped"
sed -n 1582,1650p $T/xen/arch/x86/setup.c | nl -v 1582 -ba
echo "######## 4.19.6-9 libxl_domain.c: libxl__destroy_domid and destroy_domid_pci_done"
F=$T/tools/libs/light/libxl_domain.c
s=$(grep -n '^void libxl__destroy_domid' $F | cut -d: -f1); sed -n "${s},$((s+75))p" $F | nl -v $s -ba
echo "######## 4.19.6-9 libxl_pci.c: pci_remove_detached"
F=$T/tools/libs/light/libxl_pci.c
s=$(grep -n '^static void pci_remove_detached' $F | tail -1 | cut -d: -f1); sed -n "${s},$((s+80))p" $F | nl -v $s -ba
echo "######## libxl_pci.c: libxl__device_pci_destroy_all"
s=$(grep -n '^void libxl__device_pci_destroy_all' $F | cut -d: -f1); sed -n "${s},$((s+30))p" $F | nl -v $s -ba
echo "######## Qubes patches that touch pci_remove_detached or destroy_domid:"
grep -l -E "pci_remove_detached|destroy_domid_pci_done|xc_deassign_device" $V/src/vmm-r43/*.patch
echo "######## staging libxl_pci.c pci_remove_detached (diff vs Qubes tree)"
git -C $X show staging:tools/libs/light/libxl_pci.c > /tmp/exp-u67-ver-p.c
s=$(grep -n '^static void pci_remove_detached' /tmp/exp-u67-ver-p.c | tail -1 | cut -d: -f1); sed -n "${s},$((s+70))p" /tmp/exp-u67-ver-p.c | grep -n -E "deassign|rc = 0|out:|force" 
rm -f /tmp/exp-u67-ver-p.c
echo "######## when did grant release move before relinquish? (2005-2012 history)"
git -C $X log --format='%h %ad %s' --date=short -G'gnttab_release_mappings' -- xen/common/domain.c | tail -12
