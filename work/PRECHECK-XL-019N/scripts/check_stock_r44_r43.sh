#!/bin/bash
set -euo pipefail
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 16

cleanup() {
  xenlab stop XL-019N-r44 2>/dev/null || true
  xenlab stop XL-019N-r43 2>/dev/null || true
}
trap cleanup EXIT

xenlab start XL-019N-r44 xen44 debug >/dev/null
xenlab start XL-019N-r43 xen43 debug >/dev/null

echo "================ STOCK XEN44 (r44) ================"
xenlab ssh XL-019N-r44 '
  set -euo pipefail
  cat /proc/sys/kernel/random/boot_id
  cat /sys/kernel/mm/ksm/run
  xl info | grep -E "xen_version|virt_caps|xen_commandline|build_id|cc_compiler"
  sha256sum /boot/xen-4.22.0.gz /boot/xen-4.22.0~debug.gz /usr/lib/debug/xen-syms-4.22.0 /usr/lib/debug/xen-syms-4.22.0~debug
  echo "--- r44 debug: pci_get_real_pdev ---"
  objdump -d --disassemble=pci_get_real_pdev /usr/lib/debug/xen-syms-4.22.0~debug
  echo "--- r44 debug: alloc_remap_entry ---"
  objdump -d --disassemble=alloc_remap_entry /usr/lib/debug/xen-syms-4.22.0~debug
  echo "--- r44 debug: msi_msg_to_remap_entry (head 85) ---"
  objdump -d --disassemble=msi_msg_to_remap_entry /usr/lib/debug/xen-syms-4.22.0~debug | head -85
  echo "--- r44 debug: __do_iommu_page_fault ---"
  objdump -d --disassemble=__do_iommu_page_fault /usr/lib/debug/xen-syms-4.22.0~debug
' </dev/null
xenlab xtf XL-019N-r44 test-pv64-example
xenlab xtf XL-019N-r44 test-hvm64-selftest
xenlab stop XL-019N-r44

echo "================ STOCK XEN43 (r43) ================"
xenlab ssh XL-019N-r43 '
  set -euo pipefail
  cat /proc/sys/kernel/random/boot_id
  cat /sys/kernel/mm/ksm/run
  xl info | grep -E "xen_version|virt_caps|xen_commandline|build_id|cc_compiler"
  sha256sum /boot/xen-4.19.6.gz /boot/xen-4.19.6~debug.gz /usr/lib/debug/xen-syms-4.19.6 /usr/lib/debug/xen-syms-4.19.6~debug
  echo "--- r43 debug: pci_get_real_pdev ---"
  objdump -d --disassemble=pci_get_real_pdev /usr/lib/debug/xen-syms-4.19.6~debug
  echo "--- r43 debug: alloc_remap_entry ---"
  objdump -d --disassemble=alloc_remap_entry /usr/lib/debug/xen-syms-4.19.6~debug
  echo "--- r43 debug: msi_msg_to_remap_entry (head 85) ---"
  objdump -d --disassemble=msi_msg_to_remap_entry /usr/lib/debug/xen-syms-4.19.6~debug | head -85
  echo "--- r43 debug: __do_iommu_page_fault ---"
  objdump -d --disassemble=__do_iommu_page_fault /usr/lib/debug/xen-syms-4.19.6~debug
' </dev/null
xenlab xtf XL-019N-r43 test-pv64-example
xenlab xtf XL-019N-r43 test-hvm64-selftest
xenlab stop XL-019N-r43
xenlab list --running
