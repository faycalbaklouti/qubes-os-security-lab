#!/usr/bin/env bash
set -euo pipefail
BUILD="${1:?release|debug}"
echo "dom0_hostname=$(hostname)"
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "dom0_ksm=$(cat /sys/kernel/mm/ksm/run)"
echo "dom0_uname=$(uname -a)"
if command -v rpm >/dev/null 2>&1; then
  echo "rpm_xen=$(rpm -q xen-hypervisor 2>&1 || true)"
else
  echo "rpm_xen=N/A (Debian xenlab dom0)"
fi
echo "=== /boot/xen* ==="
ls -la /boot/xen*
echo "=== /usr/src/xenlab/qubes-xen.config (selected) ==="
grep -E 'CONFIG_PV=|CONFIG_PV32|CONFIG_PV_LINEAR_PT|CONFIG_HVM=|CONFIG_SHADOW_PAGING|CONFIG_GRANT_TABLE|CONFIG_XSM|CONFIG_DEBUG=' /usr/src/xenlab/qubes-xen.config || true
echo "=== xen-syms symbol presence (nm) ==="
if [ "$BUILD" = "debug" ]; then
  SYMS=$(ls /usr/lib/debug/xen-syms-*~debug 2>/dev/null | head -n 1)
else
  SYMS=$(ls /usr/lib/debug/xen-syms-* 2>/dev/null | grep -v '\.map$' | grep -v '~debug$' | head -n 1)
fi
echo "syms_file=$SYMS"
nm "$SYMS" | grep -E ' (put_page_from_l1e|demote_l1_table|mod_l1_entry|put_old_guest_table|_put_page_type|_get_page_type|do_mmu_update|do_mmuext_op|get_pg_owner|set_gpfn_from_mfn|fill_ro_mpt|assign_io_page)$' || true
echo "=== xl info ==="
xl info
