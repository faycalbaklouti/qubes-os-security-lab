#!/bin/bash
# finding-02 source evidence: applies the shipped release4.3 patch queue (9a0e6ec, = xen-4.19.6-7)
# to the Xen 4.19.6 tarball and prints the exact lines that decide what happens to an
# HVM write on a sub-page read-only MMIO page on AMD (SVM) and on Intel (VMX).
set -euo pipefail
cd "$(dirname "$0")"
SRC=${1:?usage: $0 <xen-4.19.6 tarball dir> <qubes-vmm-xen release4.3 checkout>}; REPO=${2:?}
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
cp -a "$SRC" "$work/x"; cd "$work/x"
n=0; for p in $(grep '^Patch[0-9]*:' "$REPO/xen.spec.in" | awk '{print $2}'); do patch -p1 -s -F0 < "$REPO/$p"; n=$((n+1)); done
echo "applied $n patches from qubes-vmm-xen $(git -C "$REPO" rev-parse --short HEAD) (xen.spec.in order) to $(basename "$SRC")"
echo; echo "== 0. 0302/0301 put the XHCI DbC page into mmio_ro_ranges, so its NPT/EPT entry is read-only for any domain it is mapped into"
grep -n "rangeset_add_range(mmio_ro_ranges" xen/arch/x86/mm.c
awk '/p2m_type_to_flags/,/^}/' xen/arch/x86/mm/p2m-pt.c | grep -n "p2m_mmio_direct\|mmio_ro_ranges\|_PAGE_RW" | head -8
echo; echo "== 1. SVM passes no guest linear address (gla = ~0UL) to the nested page fault handler"
grep -n "hvm_hap_nested_page_fault(" xen/arch/x86/hvm/svm/svm.c xen/arch/x86/hvm/vmx/vmx.c
echo; echo "== 2. 0301: non-hwdom HVM writes to a sub-page r/o MMIO page are emulated with cr2 = gla"
grep -n -A3 "(p2mt == p2m_mmio_direct) && npfec.write_access" xen/arch/x86/hvm/hvm.c
grep -n "struct mmio_ro_emulate_ctxt mmio_ro_ctxt = " xen/arch/x86/hvm/emulate.c
echo; echo "== 3. mmio_ro_emulated_write() refuses any store whose address differs from cr2, before subpage_mmio_write_emulate()"
grep -n -B2 -A10 "Only allow naturally-aligned stores at the original %cr2 address" xen/arch/x86/mm.c | sed -n 1,20p
echo; echo "== 4. With the emulation refused, hvm_hap_nested_page_fault() falls through to rc = 0 and SVM crashes the domain"
awk '/^int hvm_hap_nested_page_fault/,/^}/' xen/arch/x86/hvm/hvm.c | grep -n "fall_through\|p2m_mmio_dm) ||\|p2m_is_discard_write\|out_put_gfn:" | head -12
awk '/^static void svm_do_nested_pgfault/,/^}/' xen/arch/x86/hvm/svm/svm.c | grep -n "hvm_hap_nested_page_fault\|case 0\|case 1\|case -1\|domain_crash\|SVM violation" | head
