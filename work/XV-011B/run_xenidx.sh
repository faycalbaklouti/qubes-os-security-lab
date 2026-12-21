#!/bin/bash
X=/srv/lanes/xenwave
PY="$X/venv/bin/python $X/xenidx.py"
OUT=/srv/lanes/XV-011B/scratch/out/xenidx-runs.txt
: > "$OUT"
run() {
    echo "### $*" >> "$OUT"
    $PY "$@" -k 12 >> "$OUT" 2>&1
    echo >> "$OUT"
}
sim() { run similar "$1"; }
q() { run query --tree r44 "$1"; }

echo "WORKING: XV-011B - xenidx variant runs"

sim r44:xen/arch/x86/pv/grant_table.c:replace_grant_pv_mapping
q "ASSERT_UNREACHABLE on a value that comes from a guest hypercall argument"
q "PV page table entry replacement that trusts a guest-supplied machine address alignment"

sim r44:xen/common/compat/grant_table.c:compat_grant_table_op
q "compat translation macro writes an error status into the source structure after the status field was already copied"
q "32-bit compat hypercall result copied back to the guest with a status set too late"

sim r44:xen/arch/x86/mm/guest_walk.c:guest_walk_tables
q "compat 32-bit guest handle plus element offset computed in 64-bit arithmetic exceeding 4 GiB"
q "PAE guest page walk indexes the four-entry PDPT with an unmasked L3 offset"

sim r44:xen/common/grant_table.c:unmap_common
q "reads a maptrack or grant field twice without read_atomic while another CPU may change it"
q "value validated under a lock but an earlier separate read of the same field is used later"

sim r44:xen/common/grant_table.c:gnttab_unpopulate_status_frames
q "error path leaves pages without owner after partial teardown so a later call hits BUG_ON on the page owner"
q "domain_crash on a failure halfway through freeing frames leaving state partially updated"

sim r44:xen/common/grant_table.c:unmap_grant_ref
q "early return path leaves the output status field uninitialised before it is copied to the guest"
q "stack structure field not initialised and copied to guest memory"

sim r44:xen/common/grant_table.c:gnttab_release_mappings
q "domain destruction drops references to foreign pages while device DMA mappings remain"
q "teardown order releases grant mappings before IOMMU page tables are freed"

sim r44:xen/common/event_2l.c:evtchn_2l_set_pending
q "event channel port above the 2-level limit after the guest switched to 32-bit shared info"
q "bit index derived from a port number used on compat shared info arrays without a limit check"

sim r44:xen/common/event_channel.c:evtchn_alloc_unbound
q "hypercall locks and modifies another domain's state before the XSM permission check"
q "allocation in a foreign domain done before access control rejects the caller"

sim r44:xen/common/event_channel.c:evtchn_status
q "hypercall returns different error codes revealing whether a foreign domain or port exists before the permission check"
q "takes another domain's lock and validates a port before XSM denies access"

sim r44:xen/common/event_channel.c:evtchn_destroy
q "domain destroy frees structures without the lock that a concurrent hypercall from another domain takes"
q "FIFO event channel teardown racing with EVTCHNOP_reset from the device model"

sim r44:xen/common/event_fifo.c:evtchn_fifo_word_from_port
q "array_index_nospec bound does not match the array being indexed"
q "speculation barrier clamps a derived index with the wrong size"

sim r44:xen/common/event_fifo.c:add_page_to_event_array
q "re-raises saved pending events without checking whether the channel is usable by the guest"
q "bypasses the generic wrapper check and calls the port operation directly"

echo "DONE xenidx" >> "$OUT"
