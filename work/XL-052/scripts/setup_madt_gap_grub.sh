#!/bin/bash
set -euo pipefail
python3 /root/make_madt_gap.py /sys/firmware/acpi/tables/APIC /boot/madt_gap.aml 1 0xfec01000 32

cat > /boot/grub/custom.cfg <<'EOF'
menuentry 'Xen 4.22.0 release (GSI gap MADT, release default loglvl)' --id xen-release-gap {
	insmod part_gpt
	insmod ext2
	insmod acpi
	search --no-floppy --fs-uuid --set=root 59afd750-18ea-47fb-ae09-c2e0e3318cd2
	echo 'Loading ACPI MADT with GSI gap ...'
	acpi --exclude=APIC /boot/madt_gap.aml
	echo 'Loading Xen 4.22.0 release (default loglvl) ...'
	multiboot2 /boot/xen-4.22.0.gz placeholder console=com1 com1=115200,8n1 console_timestamps=boot noreboot dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
	echo 'Loading Linux 6.12.122+deb13-amd64 ...'
	module2 /boot/vmlinuz-6.12.122+deb13-amd64 placeholder root=UUID=59afd750-18ea-47fb-ae09-c2e0e3318cd2 ro console=hvc0 earlyprintk=xen
	module2 --nounzip /boot/initrd.img-6.12.122+deb13-amd64
}
EOF

grub-reboot xen-release-gap
grub-editenv list
