#!/usr/bin/env python3
import sys

import numpy as np

sys.path.insert(0, "/srv/lanes/xenwave")
import xenidx  # noqa: E402

K = 10
W = "r44:xen/arch/x86/mm/"

LEADS = [
    ("X44-0115-01", "r44:xen/arch/x86/mm.c:__set_fixmap",
     "fixmap or page-table mapping helper that ignores the map_pages_to_xen error and returns void",
     "caller dereferences a newly mapped hypervisor virtual address without checking that the mapping succeeded"),
    ("X44-0116-01", W + "altp2m.c:p2m_reset_altp2m",
     "free and reallocate a per-p2m cpumask while other vCPUs read it without a lock on VM entry",
     "free p2m page-table pages back to the pool without flushing the TLB of vCPUs that may still use them"),
    ("X44-0116-02", W + "altp2m.c:p2m_change_altp2m_gfn",
     "remove an entry from an alternate p2m view with a helper that also clears the machine-to-phys entry",
     "clear the M2P entry of a page that is still mapped in the host p2m"),
    ("X44-0116-03", W + "altp2m.c:p2m_set_suppress_ve_multi",
     "loop over a 64-bit guest frame range whose counter wraps past the maximum value",
     "hypercall restarted from its original arguments after -ERESTART so the operation never finishes"),
    ("X44-0116-04", W + "altp2m.c:p2m_altp2m_propagate_change",
     "propagate a host p2m change to other views by checking only the first frame of a large range",
     "stale alternate p2m mapping left after a host superpage remap or removal"),
    ("X44-0116-05", W + "altp2m.c:p2m_switch_vcpu_altp2m_by_id",
     "switch a vCPU to a p2m view after checking the wrong array of valid views",
     "guest-controlled view index bounds-checked but used without array_index_nospec"),
    ("X44-0116-06", W + "altp2m.c:p2m_change_altp2m_gfn",
     "error return of set_entry ignored and success returned to the caller",
     "rc left from an earlier successful call is returned after a later operation failed"),
    ("X44-0116-08", W + "guest_walk.c:guest_walk_tables",
     "32-bit PAE page walk indexes the 4-entry PDPT with a 9-bit index from the linear address",
     "32-bit guest pointer plus offset computed in 64-bit arithmetic crosses 4 GiB before copying from guest memory"),
    ("X44-0117-01", W + "hap/guest_walk.c:hap_p2m_ga_to_gfn",
     "page fault error code returned to the caller still contains an internal input-only flag bit",
     "early error exit skips the normalisation of the pfec output"),
    ("X44-0117-02", W + "hap/hap.c:hap_track_dirty_vram",
     "allocate a per-domain structure after an unlocked is_dying check, racing with domain teardown",
     "state allocated after teardown already freed it is never freed again"),
    ("X44-0117-03", W + "p2m.c:p2m_log_dirty_range",
     "per-page loop over a large guest frame range under the p2m lock without a preemption check",
     "device model operation iterating over up to a gigabyte of guest frames in one call"),
    ("X44-0118-01", W + "hap/nested_hap.c:nestedhvm_hap_nested_page_fault",
     "look up the host mapping, drop the lock, then install the mfn into another p2m",
     "time of check to time of use between a gfn lookup and installing a p2m entry"),
    ("X44-0118-02", W + "hap/nested_hap.c:nestedhap_walk_L0_p2m",
     "copy a p2m type into a nested or alternate p2m whose per-p2m flags differ from the host p2m",
     "ioreq server write interception lost when an entry is copied to another p2m"),
    ("X44-0118-03", W + "hap/nested_hap.c:nestedhvm_hap_nested_page_fault",
     "assertion bound on the p2m access type is stale after a new enum value was added",
     "error message prints a variable after it was overwritten"),
    ("X44-0119-01", W + "p2m-basic.c:p2m_init",
     "error path frees the parent structure before children that unlink themselves from a list in the parent",
     "list_del of an element after the list head was freed during teardown"),
    ("X44-0119-02", W + "mem_access.c:p2m_set_mem_access_multi",
     "copy_from_guest while holding the p2m or mm lock of another domain",
     "guest memory access under the altp2m lock violates the mm lock order"),
    ("X44-0119-03", W + "mem_access.c:p2m_set_mem_access",
     "default access updated on the host p2m when an alternate view index was requested",
     "xenmem access default translated with the wrong p2m"),
    ("X44-0120-02", W + "p2m-ept.c:ept_walk_table",
     "lockless page-table walk reads the same live entry several times",
     "debug dump walking live EPT or NPT tables without the p2m lock"),
    ("X44-0120-03", W + "p2m-ept.c:ept_free_entry",
     "replacing an intermediate page table with a superpage frees the subtree without per-entry accounting",
     "ioreq server entry count not decremented when an L1 table is freed"),
    ("X44-0120-04", W + "p2m-ept.c:ept_next_level",
     "non-present superpage entry treated as a missing table and replaced by a new table",
     "present check done before the superpage check while walking page tables"),
    ("X44-0120-05", W + "p2m-ept.c:ept_p2m_type_to_flags",
     "access permission sets a hardware permission bit without checking what the p2m type allows",
     "paging-write bit set on a read-only p2m type"),
    ("X44-0121-01", W + "p2m-ept.c:p2m_init_altp2m_ept",
     "write into a per-domain array that teardown frees without a lock or a dying-domain check",
     "hypercall on a dying domain uses a freed altp2m eptp page"),
    ("X44-0122-01", W + "p2m-pod.c:p2m_pod_zero_check_superpage",
     "restore a 2M superpage entry with a p2m type that is only valid for 4K entries",
     "p2m_is_ram accepts ioreq server or read-only types in a memory reclaim path"),
    ("X44-0122-02", W + "p2m-pod.c:p2m_pod_set_cache_target",
     "preemption inside the loop freeing the pages of one superpage leaves the remaining pages unaccounted",
     "hypercall continuation after a partial superpage release"),
    ("X44-0122-03", W + "p2m-pod.c:p2m_pod_set_mem_target",
     "read the domain page count twice without the page_alloc lock and compute a target from both",
     "assertion on the cache size violated by a clamp to the entry count"),
    ("X44-0122-04", W + "p2m-pod.c:decrease_reservation",
     "free an unbounded number of pages in one non-preemptible call under the p2m lock",
     "cache drain proportional to domain memory without hypercall preemption"),
    ("X44-0122-05", W + "p2m-pod.c:p2m_pod_zero_check",
     "map many pages with map_domain_page at once, exhausting mapcache slots",
     "batch mapping of guest pages held across p2m updates"),
    ("X44-0122-06", W + "p2m-pod.c:guest_physmap_mark_populate_on_demand",
     "chunk order computed once before a loop over an unaligned large range",
     "extent order up to MAX_ORDER accepted from a non-control domain"),
    ("X44-0123-01", W + "p2m-pt.c:p2m_find_entry",
     "page-table index truncated to 32 bits so high gfn bits alias low gfns",
     "missing upper bound check on the guest frame number before a p2m walk"),
    ("X44-0123-02", W + "p2m-pt.c:do_recalc",
     "lazy type recalculation changes the p2m type without updating IOMMU mappings",
     "IOMMU mapping not restored when an ioreq server type reverts to RAM"),
    ("X44-0123-03", W + "p2m-pt.c:p2m_free_entry",
     "free intermediate p2m tables without accounting their leaf entries",
     "foreign mapping reference or ioreq count leaked when a superpage overwrites a table"),
    ("X44-0124-01", W + "p2m.c:p2m_get_page_from_gfn",
     "lock taken on one p2m but the unlock goes to the host p2m",
     "put_gfn on the domain's host p2m after get_gfn on a nested or alternate p2m"),
    ("X44-0124-02", W + "p2m.c:p2m_add_page",
     "error path after clearing M2P entries skips restoring them",
     "goto out before undoing earlier partial updates of the machine-to-phys table"),
    ("X44-0124-03", W + "p2m.c:p2m_flush_table_locked",
     "free p2m pages back to the pool without a TLB flush for a non-nested p2m",
     "zap a p2m table then free its pages while vCPUs may still run on it"),
]


def show(title, hits):
    print(f"### {title}")
    xenidx.print_hits(hits)
    sys.stdout.flush()


def main():
    idx = xenidx.Index()
    enc = idx.encoder()
    for lead, spec, q1, q2 in LEADS:
        try:
            hits = idx.find(spec)
        except SystemExit as e:
            print(f"### {lead} similar {spec}\nERROR {e}")
            hits = None
        if hits:
            vec = np.asarray(idx.vectors[[int(r["vector"]) for r in hits]],
                             dtype=np.float32).mean(0)
            vec /= np.linalg.norm(vec) or 1.0
            show(f"{lead} similar {spec} -k {K}", idx.rank(vec, hits[0]["tree"], K))
        for q in (q1, q2):
            qv = enc.encode([q], query=True)[0]
            show(f'{lead} query --tree r44 "{q}" -k {K}', idx.rank(qv, "r44", K))


if __name__ == "__main__":
    main()
