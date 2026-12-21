#!/bin/bash
# xen-check.sh: print and save the state of the running boot on this host,
# under Xen or plain Ubuntu.  The full report goes to
# /srv/qubes-lab/xenbm/logs/check-<UTC time>-<boot_id>.log.
set -u
B=/srv/qubes-lab/xenbm
boot_id=$(cat /proc/sys/kernel/random/boot_id)
log=$B/logs/check-$(date -u +%Y%m%dT%H%M%SZ)-$boot_id.log
mkdir -p "$B/logs"

section() {
	printf '\n### %s\n' "$1"
}

{
	section "time, boot, kernel"
	date -u +%FT%TZ
	echo "boot_id $boot_id"
	uname -r
	cat /proc/cmdline
	section "hypervisor"
	if [ -r /sys/hypervisor/type ]; then
		echo "type $(cat /sys/hypervisor/type)"
		echo "version $(cat /sys/hypervisor/version/major).$(cat /sys/hypervisor/version/minor)$(cat /sys/hypervisor/version/extra)"
	else
		echo "no /sys/hypervisor/type: plain Linux on the hardware"
	fi
	if [ -e /proc/xen/capabilities ]; then
		section "xl info"
		sudo xl info
		section "xl list"
		sudo xl list
		section "xl dmesg: version and command line"
		sudo xl dmesg | grep -m3 -E "Xen version|Command line|Bootloader"
		section "xl dmesg: microcode"
		sudo xl dmesg | grep -i microcode
		section "xl dmesg: VMX features"
		sudo xl dmesg | sed -n '/VMX: Supported advanced features/,/HVM: /p' | head -40
		section "xl dmesg: speculative mitigations"
		sudo xl dmesg | sed -n '/Speculative mitigation facilities/,/PV L1TF shadowing/p'
		section "xl dmesg: TSX and TAA"
		sudo xl dmesg | grep -iE "tsx|taa|rtm" || echo "(no TSX, TAA or RTM line)"
		section "xl dmesg: IOMMU"
		sudo xl dmesg | grep -iE "iommu|vt-d|intremap|dmar" | head -20
		section "xen-cpuid: rtm and hle in the policies"
		sudo xen-cpuid | grep -E "^(Raw|Host|PV|HVM)|rtm|hle" | head -40
		section "xen services"
		systemctl is-active xenstored xenconsoled xen-init-dom0 xen-qemu-dom0-disk-backend
	fi
	section "network"
	ip -br link
	ip -4 route show default | sed -E 's/[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+/<ip>/g'
	section "ksm"
	echo "ksm/run $(cat /sys/kernel/mm/ksm/run)"
	section "memory"
	free -m
	section "failed units"
	systemctl --failed --no-legend --no-pager
} 2>&1 | tee "$log"
if [ -e /proc/xen/capabilities ]; then
	sudo xl dmesg > "$B/logs/xl-dmesg-$boot_id.log"
fi
sudo dmesg > "$B/logs/dmesg-$boot_id.log"
echo "saved: $log"
