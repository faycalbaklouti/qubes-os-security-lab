#!/bin/bash
set -euo pipefail

R=/srv/qubes-lab/runs/completion-20261212/XL-012N
mkdir -p "$R/logs" "$R/scripts"

cleanup_vms() {
    xenlab stop XL-012N-r44 2>/dev/null || true
    xenlab stop XL-012N-r43 2>/dev/null || true
}
trap cleanup_vms EXIT

{
    echo "=== AWS HOST ==="
    hostname
    cat /proc/sys/kernel/random/boot_id
    cat /sys/kernel/mm/ksm/run
    uname -a
    lscpu | grep -E "Architecture|Vendor ID|Model name|CPU\(s\)|CPU family|Model:|Stepping:"
    sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 12
    xenlab list --running
} > "$R/logs/00-host-env.log" 2>&1

capture_codegen() {
    local vm=$1 ver=$2 out=$3
    xenlab ssh "$vm" bash -s "$ver" <<'EOS' > "$out" 2>&1
set -euo pipefail
VER=$1
REL="/usr/lib/debug/xen-syms-${VER}"
DBG="/usr/lib/debug/xen-syms-${VER}~debug"

echo "=== SYMS FILES ==="
ls -la "$REL" "$DBG"
sha256sum "/boot/xen-${VER}.gz" "/boot/xen-${VER}~debug.gz"

echo "=== [X44-0111-01] RELEASE get_page_from_l1e & _get_page_type & cleanup_page_mappings ==="
objdump -d -l --disassemble=get_page_from_l1e "$REL" | grep -A 14 -E "mm\.c:10(2[5-9]|3[01])" || true
echo "--- _get_page_type non-atomic |= PGT_validated ---"
objdump -d -l --disassemble=_get_page_type "$REL" | grep -A 14 -E "mm\.c:31(05|12|2[123])" || true
echo "--- cleanup_page_mappings _PGT_non_coherent check ---"
objdump -d -l --disassemble=cleanup_page_mappings "$REL" | grep -A 14 -E "mm\.c:25(0[5-9]|1[01])" || true

echo "=== [X44-0111-01] DEBUG get_page_from_l1e & _get_page_type ==="
objdump -d -l --disassemble=get_page_from_l1e "$DBG" | grep -A 14 -E "mm\.c:10(2[5-9]|3[01])" || true
objdump -d -l --disassemble=_get_page_type "$DBG" | grep -A 14 -E "mm\.c:31(05|12|2[123])" || true

echo "=== [X44-0112-01] RELEASE devalidate_page (demote_l3/4_table), _put_page_type (_put_final_page_type), put_old_guest_table ==="
objdump -d -l --disassemble=devalidate_page "$REL" | grep -A 14 -E "mm\.c:(195[2-8]|198[3-9])" || true
echo "--- _put_page_type ---"
objdump -d -l --disassemble=_put_page_type "$REL" | grep -A 12 -E "mm\.c:(276[7-9]|277[0-4]|281[3-6]|283[6-9]|2889|289[01])" || true
echo "--- put_old_guest_table ---"
objdump -d -l --disassemble=put_old_guest_table "$REL"

echo "=== [X44-0112-01] DEBUG demote_l3_table, demote_l4_table, _put_final_page_type ==="
objdump -d -l --disassemble=demote_l3_table "$DBG" | grep -A 14 -E "mm\.c:195[2-9]" || true
objdump -d -l --disassemble=demote_l4_table "$DBG" | grep -A 14 -E "mm\.c:198[3-9]" || true
objdump -d -l --disassemble=_put_final_page_type "$DBG" | grep -A 14 -E "mm\.c:27(6[7-9]|7[0-5])" || true

echo "=== [X44-0112-02] RELEASE get_page_and_type_from_mfn & _get_page_type (promote_l3/4_table, validate_page) ==="
objdump -d -l --disassemble=get_page_and_type_from_mfn "$REL"
echo "--- _get_page_type promote_l3/4_table & validate_page ---"
objdump -d -l --disassemble=_get_page_type "$REL" | grep -A 14 -E "mm\.c:(158[89]|159[0-3]|160[4-9]|179[5-9]|180[01]|265[2-6]|266[5-9])" || true

echo "=== [X44-0112-02] DEBUG promote_l3_table & promote_l4_table ==="
objdump -d -l --disassemble=promote_l3_table "$DBG" | grep -A 14 -E "mm\.c:(158[89]|159[0-4]|160[4-9])" || true
objdump -d -l --disassemble=promote_l4_table "$DBG" | grep -A 14 -E "mm\.c:(179[5-9]|180[0-3])" || true
EOS
}

run_normal_suite() {
    local vm=$1 out=$2
    {
        echo "=== VM RECORD & VERSIONS ($vm) ==="
        cat "/srv/qubes-lab/xenlab/run/$vm/info"
        cat "/srv/qubes-lab/xenlab/run/$vm/boot"
        echo "host_ksm=$(cat /sys/kernel/mm/ksm/run)"
        xenlab ssh "$vm" "
            hostname
            cat /proc/sys/kernel/random/boot_id
            echo dom0_ksm=\$(cat /sys/kernel/mm/ksm/run)
            uname -a
            rpm -q xen-hypervisor 2>&1 || true
            xl info
            xl list
        " < /dev/null

        echo "=== STOCK XTF BASELINES ==="
        xenlab xtf "$vm" test-pv64-example
        xenlab xtf "$vm" test-hvm64-example

        echo "=== 3x BENIGN test-pv64-xl012n-norm RUNS ==="
        for run_idx in 1 2 3; do
            echo "--- run $run_idx ---"
            xenlab xtf "$vm" test-pv64-xl012n-norm
            xenlab ssh "$vm" "tail -n 15 /var/log/xen/console/guest-test-pv64-xl012n-norm.log; xl list" < /dev/null
        done

        echo "=== XL DMESG TAIL ==="
        xenlab ssh "$vm" "xl dmesg | tail -n 35" < /dev/null
    } > "$out" 2>&1
}

xenlab start XL-012N-r44 xen44 release >> "$R/logs/00-host-env.log" 2>&1
capture_codegen XL-012N-r44 4.22.0 "$R/logs/01-codegen-xen44.log"
xenlab ssh XL-012N-r44 "rm -rf /opt/xtf/tests/xl012n-norm" < /dev/null
xenlab copy XL-012N-r44 "$R/scripts/xl012n-norm" /opt/xtf/tests/
xenlab ssh XL-012N-r44 "make -C /opt/xtf -j4" < /dev/null
run_normal_suite XL-012N-r44 "$R/logs/02-xen44-release-normal.log"
xenlab reboot XL-012N-r44 debug >> "$R/logs/00-host-env.log" 2>&1
run_normal_suite XL-012N-r44 "$R/logs/03-xen44-debug-normal.log"
xenlab stop XL-012N-r44 > "$R/logs/06-cleanup.log" 2>&1

xenlab start XL-012N-r43 xen43 release >> "$R/logs/00-host-env.log" 2>&1
capture_codegen XL-012N-r43 4.19.6 "$R/logs/01-codegen-xen43.log"
xenlab ssh XL-012N-r43 "rm -rf /opt/xtf/tests/xl012n-norm" < /dev/null
xenlab copy XL-012N-r43 "$R/scripts/xl012n-norm" /opt/xtf/tests/
xenlab ssh XL-012N-r43 "make -C /opt/xtf -j4" < /dev/null
run_normal_suite XL-012N-r43 "$R/logs/04-xen43-release-normal.log"
xenlab reboot XL-012N-r43 debug >> "$R/logs/00-host-env.log" 2>&1
run_normal_suite XL-012N-r43 "$R/logs/05-xen43-debug-normal.log"
xenlab stop XL-012N-r43 >> "$R/logs/06-cleanup.log" 2>&1

xenlab list --running >> "$R/logs/06-cleanup.log" 2>&1
