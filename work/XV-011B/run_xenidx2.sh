#!/bin/bash
X=/srv/lanes/xenwave
PY="$X/venv/bin/python $X/xenidx.py"
OUT=/srv/lanes/XV-011B/scratch/out/xenidx-runs2.txt
: > "$OUT"
run() {
    echo "### $*" >> "$OUT"
    $PY "$@" -k 12 >> "$OUT" 2>&1
    echo >> "$OUT"
}
sim() { run similar "$1"; }
q() { run query --tree r44 "$1"; }

echo "WORKING: XV-011B - xenidx variant runs, second set"

sim r44:xen/arch/x86/pv/grant_table.c:create_grant_pv_mapping
q "drops the type reference of a foreign writable PV mapping without flushing the mapping domain TLB"
q "overwrites an existing page table entry and releases its page reference before any TLB flush"

q "error path releases the references of a page table entry it already cleared, without a TLB flush"
q "unmap and replace grant operation drops the transplanted mapping when a later check fails"

sim r44:xen/common/grant_table.c:gnttab_acquire_resource
q "loop indexes an array with a caller-chosen offset after checking only the last element, with no array_index_nospec"
q "speculatively loaded pointer converted with virt_to_mfn through a PDX lookup table"

q "returns frame numbers after dropping the lock without taking page references"
q "status frames freed on a grant version switch while another domain still maps them"

q "per-vCPU state written through the shared dummy vcpu_info for vCPU ids of 32 and above"
q "global placeholder structure used for an unregistered vCPU is written on behalf of one domain and read for another"

sim r44:xen/common/event_channel.c:evtchn_bind_interdomain
q "holds another domain's event lock while allocating a local port before validating the remote port"
q "takes the locks of two domains before checking the remote argument supplied by the caller"

echo "DONE xenidx2" >> "$OUT"
echo "XENIDX2-EXIT=0"
