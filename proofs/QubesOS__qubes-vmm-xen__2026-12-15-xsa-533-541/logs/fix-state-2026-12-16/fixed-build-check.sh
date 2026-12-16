#!/bin/sh
# Check the shipped xen-hypervisor RPMs of Qubes OS R4.3 for the XSA-537 and
# XSA-538 fixes. Run in a directory that holds the three RPMs from
# https://yum.qubes-os.org/r4.3/security-testing/dom0/fc41/rpm/
#
# XSA-537 fix: xenmem_add_to_physmap() calls iommu_iotlb_flush_all() instead
# of two iommu_iotlb_flush() calls.
# XSA-538 fix: p2m_pt_set_entry() returns -EINVAL when gfn >> 36 is non-zero
# (L4_PAGETABLE_SHIFT + PAGETABLE_ORDER - PAGE_SHIFT = 39 + 9 - 12 = 36 = 0x24).
set -eu
date -u +'checked %Y-%m-%dT%H:%M:%SZ'
for rel in 7 8 9; do
    rpmf=xen-hypervisor-4.19.6-$rel.fc41.x86_64.rpm
    echo "=== $rpmf"
    sha256sum "$rpmf"
    rpm -qp --changelog "$rpmf" 2>/dev/null | grep -m3 -i -E 'XSA-5(37|38|52)' || echo "(no XSA-537/538/552 line in the changelog)"
    rm -rf "x$rel" && mkdir "x$rel"
    (cd "x$rel" && rpm2cpio "../$rpmf" | cpio -idm --quiet)
    syms="x$rel/usr/lib/debug/xen-syms-4.19.6"
    readelf -n "$syms" | grep 'Build ID'
    echo "--- calls made by xenmem_add_to_physmap (XSA-537)"
    objdump -d --no-show-raw-insn --disassemble=xenmem_add_to_physmap "$syms" \
        | grep -E 'call.*<(iommu_iotlb_flush|iommu_iotlb_flush_all)>' | sed 's/^ *[0-9a-f]*:\s*//'
    echo "--- shr \$0x24 in p2m_pt_set_entry (XSA-538)"
    objdump -d --no-show-raw-insn --disassemble=p2m_pt_set_entry "$syms" \
        | grep -c 'shr *\$0x24' || true
done
