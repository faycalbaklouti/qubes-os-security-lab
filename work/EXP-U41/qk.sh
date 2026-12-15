#!/bin/bash
cd /srv/qubes-lab/repos/qubes-linux-kernel
for b in origin/stable-6.18 origin/main; do
  echo "===== $b $(git rev-parse --short $b) version $(git show $b:version)-$(git show $b:rel)"
  echo "--- series.conf"; git show $b:series.conf | grep -v '^#' | grep -v '^$' | tr '\n' ' '; echo
  for p in $(git show $b:series.conf | grep -v '^#' | grep -v '^$'); do
    f=$(git show $b:$p | grep '^+++ b/' | sed 's,^+++ b/,,' | tr '\n' ' ')
    case "$f" in *xen-pciback*|*drivers/pci/*|*drivers/gpu/drm/xe*|*drivers/xen/pci.c*|*include/xen/interface/io/pciif.h*|*arch/x86/pci/xen.c*) echo "PATCH $p -> $f";; esac
  done
  echo "--- config-base diffs of interest"; git show $b:config-base | grep -n -E '^CONFIG_(PCI_IOV|XEN_PCIDEV_BACKEND|XEN_PCIDEV_FRONTEND|DRM_XE|XE_VFIO_PCI|IGB|IGBVF|PCI_REALLOC_ENABLE_AUTO|PCIE_ECRC|PCI_QUIRKS|XEN_ACPI|INTEL_IOMMU|XEN_PCI_STUB|PCI_STUB|PCI_PF_STUB)='
  git show $b:config-qubes 2>/dev/null | grep -n -E 'PCI|XE|IOV|PCIBACK' | head -20
done
echo "===== patch 0014 / 0015 (main)"; git show origin/main:0014-xen-pcifront-pciback-Update-pciif.h-with-err-and-res.patch | sed -n '1,200p'; git show origin/main:0015-xen-pciback-add-attribute-to-allow-MSI-enable-flag-w.patch | sed -n '1,200p'
