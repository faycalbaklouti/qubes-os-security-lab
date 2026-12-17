#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
P=$V/proof-for-publish/xenproject__xen__gnttab-cache-flush-page-overrun
exec > >(tee $V/logs/14-proof-assembly.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
rm -rf $P && mkdir -p $P/poc/exp-u67-ver-cflush $P/poc/exp-u67-ver-cflush-ctl $P/poc/exp-u67-ver-cflush-blind $P/poc/lab $P/logs $P/maps
scrub() { sed -e "s|$V/|<lab>/|g" -e 's|/srv/qubes-lab/runs/completion-20261212/[A-Za-z0-9_.-]*/|<lab>/|g' -e 's/l0_host=[^ ]*/l0_host=<KVM host>/' ; }
for r in H5-shipped-release-uefi-s3on-low-offset4095 H6-shipped-release-uefi-s3on-low-ctl-offset0 H7-shipped-release-uefi-s3on-low-blind-offset4095 R1-selfbuilt-release-uefi-s3on-blind D2-selfbuilt-fix-uefi-s3on-blind H3-shipped-release-uefi-s3on-allmem-offset4095 A2-shipped-release-offset4095 B2-shipped-release-ctl-offset0 C-selfbuilt-debug-offset4095 G1-shipped-release-bios-probe E-shipped-release-uefi-offset4095; do
  [ -d $V/runs/$r ] || { echo "missing $r"; continue; }
  tr -d '\r' < $V/runs/$r/serial.log | scrub > $P/logs/$r.serial.txt
  scrub < $V/runs/$r/run-info.txt > $P/logs/$r.run-info.txt
done
tr -d '\r' < $V/runs/H5-shipped-release-uefi-s3on-low-offset4095/serial.log | sed -n "/EFI RAM map/,/BSP microcode/p" > $P/maps/uefi-s3on-efi-ram-map.txt
tr -d '\r' < $V/runs/H5-shipped-release-uefi-s3on-low-offset4095/serial.log | grep -E " type=[0-9]+ attr=" > $P/maps/uefi-s3on-efi-descriptors.txt
tr -d '\r' < $V/runs/A2-shipped-release-offset4095/serial.log | sed -n "/Xen-e820 RAM map/,/BSP microcode/p" > $P/maps/seabios-e820-map.txt
B=/srv/lanes/EXP-U67-ver/build

cp -r $V/poc/src/* $P/poc/
cp $V/lab/init $P/poc/lab/init
scrub < $V/lab/run_one_v3.sh > $P/poc/lab/run_one.sh
cp $V/builds/backport-5642a6055c-to-4.19.6-9.diff $P/backport-5642a6055c-to-4.19.6-9.diff
{
  echo "Shipped hypervisor package: xen-hypervisor-4.19.6-9.fc41.x86_64.rpm (Qubes OS R4.3 current-testing)"
  echo "  rpm sha256 $(sha256sum $V/shipped/xen-hypervisor-4.19.6-9.fc41.x86_64.rpm | cut -c1-64), equal to the checksum in the repository metadata"
  echo "  /boot/xen-4.19.6.gz sha256 $(sha256sum $V/shipped/boot/xen-4.19.6.gz | cut -c1-64) (CONFIG_DEBUG not set)"
  echo "Self-built from RELEASE-4.19.6 (54ee7c511a) plus the 84 patches of qubes-vmm-xen release4.3 (60777e871b), shipped .config:"
  echo "  release, unmodified: xen.gz sha256 $(sha256sum $V/builds/x-rel-n/xen.gz | cut -c1-64)"
  echo "  release, plus backport of 5642a6055c: xen.gz sha256 $(sha256sum $V/builds/x-fix-n/xen.gz | cut -c1-64)"
  echo "  debug (CONFIG_DEBUG=y), unmodified: xen.gz sha256 $(sha256sum $V/builds/x-dbg-y/xen.gz | cut -c1-64)"
  echo "  compiler: gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0; the shipped build used gcc 14.3.1 (Fedora 41)"
  echo "Dom0 kernels: 6.18.64-1.qubes.fc41 (SeaBIOS and S3-off runs), Ubuntu 7.0.0-1021-aws (S3-on runs; it loads at 16 MiB, so OVMF's ACPI NVS at 8 MiB doesn't collide with it)"
  echo "Toolstack in dom0: xen-runtime and xen-libs 4.19.6-7.fc41 (xl)"
  echo "XTF: upstream 453490df6f65 plus the three tests in poc/"
  echo "QEMU: $(qemu-system-x86_64 --version | head -1); OVMF_CODE_4M.fd sha256 $(sha256sum /usr/share/OVMF/OVMF_CODE_4M.fd | cut -c1-64)"
  echo "Outer host: KVM with nested virtualization, KSM off (/sys/kernel/mm/ksm/run = $(cat /sys/kernel/mm/ksm/run))"
} > $P/versions.txt
cat $P/versions.txt
ls -la $P $P/logs $P/maps $P/poc/*
grep -l -E "ip-10-|10\.77\.|/srv/qubes-lab|aws" -r $P || echo "scrub check: no lab identifiers found"
