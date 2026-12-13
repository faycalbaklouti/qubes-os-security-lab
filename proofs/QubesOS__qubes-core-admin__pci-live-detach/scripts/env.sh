#!/bin/bash
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname) date=$(date -u +%FT%TZ)"
echo "nested Qubes OS 4.3.2 lab under KVM (intel-iommu, 4x emulated e1000e), KSM on at L0"
rpm -q qubes-core-dom0 qubes-core-dom0-linux xen-libs xen-hypervisor libvirt-daemon-driver-libxl python3-libvirt
xl info | grep -E '^(xen_version|virt_caps)'
