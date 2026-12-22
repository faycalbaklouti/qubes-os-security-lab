#!/usr/bin/env bash
set -euo pipefail

VM_NAME="$1"
XEN_VER="$2"
OUT_PREFIX="$3"
R="/srv/qubes-lab/runs/completion-20261212/XL-037N"
XENLAB="/srv/qubes-lab/xenlab/bin/xenlab"

REL_SYMS="/usr/lib/debug/xen-syms-${XEN_VER}"
DBG_SYMS="/usr/lib/debug/xen-syms-${XEN_VER}~debug"

"$XENLAB" ssh "$VM_NAME" "
  set -euo pipefail
  echo '=== DOM0 BOOT & KSM ==='
  echo dom0_hostname=\$(hostname)
  echo dom0_boot_id=\$(cat /proc/sys/kernel/random/boot_id)
  echo dom0_ksm_run=\$(cat /sys/kernel/mm/ksm/run)
  uname -a
  xl info
  sha256sum /boot/xen-${XEN_VER}.gz /boot/xen-${XEN_VER}~debug.gz ${REL_SYMS} ${DBG_SYMS}
  echo '=== CONFIG FLAGS ==='
  grep -E '^(# )?CONFIG_(DEBUG|PV|PV32|XSM|SHADOW_PAGING)' /boot/xen-${XEN_VER}.config /boot/xen-${XEN_VER}~debug.config || true
" < /dev/null > "${R}/logs/${OUT_PREFIX}-info.log"

"$XENLAB" ssh "$VM_NAME" "
  set -euo pipefail
  echo '=== DWARF STRUCT LAYOUT (RELEASE) ==='
  gdb -batch ${REL_SYMS} \
    -ex 'ptype /o struct gnttab_unmap_common' \
    -ex 'ptype /o struct gnttab_unmap_grant_ref' \
    -ex 'ptype /o struct gnttab_unmap_and_replace' \
    -ex 'ptype /o struct grant_mapping'
  echo '=== DWARF STRUCT LAYOUT (DEBUG) ==='
  gdb -batch ${DBG_SYMS} \
    -ex 'ptype /o struct gnttab_unmap_common'
" < /dev/null > "${R}/logs/${OUT_PREFIX}-dwarf.log"

"$XENLAB" ssh "$VM_NAME" "
  set -euo pipefail
  for SYM in ${REL_SYMS} ${DBG_SYMS}; do
    echo \"================ \$SYM ================\"
    nm -n \"\$SYM\" | grep -E ' (unmap_common|gnttab_unmap_grant_ref|gnttab_unmap_and_replace|put_page_from_l1e)' || true
    for FN in unmap_common.constprop.0 unmap_common unmap_common.constprop.0.cold unmap_common.cold gnttab_unmap_grant_ref gnttab_unmap_and_replace put_page_from_l1e; do
      echo \"--- \$FN ---\"
      objdump -d -l --disassemble=\"\$FN\" \"\$SYM\" 2>/dev/null || true
    done
  done
" < /dev/null > "${R}/logs/${OUT_PREFIX}-disasm.log"

"$XENLAB" copy "$VM_NAME" "${R}/scripts/x43-0034-02-norm" /opt/xtf/tests/
"$XENLAB" ssh "$VM_NAME" "make -C /opt/xtf TESTS=tests/x43-0034-02-norm -j4" < /dev/null > "${R}/logs/${OUT_PREFIX}-build.log" 2>&1

{
  "$XENLAB" xtf "$VM_NAME" test-pv64-example
  "$XENLAB" xtf "$VM_NAME" test-pv64-xsa-224
  "$XENLAB" xtf "$VM_NAME" test-pv64-xsa-234
  "$XENLAB" xtf "$VM_NAME" test-pv64-x43-0034-02-norm
} > "${R}/logs/${OUT_PREFIX}-normal-xtf.log" 2>&1

"$XENLAB" dmesg "$VM_NAME" > "${R}/logs/${OUT_PREFIX}-dmesg.log" 2>&1
