# 11327-08, L1 superpage part (staging fd1959f8f6f5)

The PoD half of the patch is upstream (ca76983599, 4.20+). This note is about
the other half: freeing an L1 table when a 2M entry replaces it.

- ept_free_entry(), xen/arch/x86/mm/p2m-ept.c:231-247, and p2m_free_entry(),
  xen/arch/x86/mm/p2m-pt.c:187-206, free the L1 page without calling
  p2m_entry_modify() for its leaf entries. True by reading.
- p2m_entry_modify(), xen/arch/x86/include/asm/p2m.h:1045-1117, does per-leaf
  accounting for two types only: p2m_ioreq_server (ioreq.entry_count) and
  p2m_map_foreign (page reference + nr_foreign).

Guards found:
- p2m_map_foreign leaves cannot be covered by a new superpage:
  p2m_add_page() refuses any range containing a special type
  (xen/arch/x86/mm/p2m.c:688-700, P2M_SPECIAL_TYPES = grant | foreign |
  mmio_direct, asm/p2m.h:151-153), set_typed_p2m_entry() refuses at :1085,
  guest_physmap_mark_populate_on_demand() returns -EBUSY for anything that is
  not invalid / mmio_dm / PoD (xen/arch/x86/mm/p2m-pod.c:1329-1339).
  So the foreign-page reference leak claimed in the patch text is NOT reachable.
- p2m_ioreq_server leaves can be covered (not a special type), e.g. by
  XENMEM_populate_physmap with extent_order 9 over the range. Then
  p2m->ioreq.entry_count stays too high.

What a too-high entry_count does:
- xen/arch/x86/mm/hap/hap.c:183: hap_enable_log_dirty() returns -EBUSY (no
  live migration of that domain).
- xen/arch/x86/hvm/dm.c:423: XEN_DMOP_map_mem_type_to_ioreq_server sweep runs
  to max_mapped_pfn with preemption checks, then stops. Bounded.
- xen/arch/x86/hvm/ioreq.c:256: one extra global type change.
All effects stay with the one domain.

Who can reach it: p2m_ioreq_server entries only exist after a device model
used XEN_DMOP_map_mem_type_to_ioreq_server + XEN_DMOP_set_mem_type
(HVMMEM_ioreq_server). In-tree QEMU never does; this is the XenGT interface.
5.1 step 1: needs device-model privilege over the target. Step 3: effect stays
in the domain. Not a security issue.

Verdict: HOLD (no kit). It is a real accounting gap for p2m_ioreq_server, but
nothing was run, no in-tree user sets that type, the published patch text
overstates it (foreign leak, which is guarded), and the published diff does not
apply to 4.20+. Missing before anything is sent: a run on real code showing
entry_count drift, and a rewritten patch for staging.
