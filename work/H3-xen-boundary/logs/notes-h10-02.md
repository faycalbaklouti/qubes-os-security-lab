# h10-02 physmap M2P race (staging fd1959f8f6f5)

## Code
- guest_physmap_add_page(), xen/arch/x86/mm/physmap.c:18-53, PV branch (:23-50):
  when !need_iommu_pt_sync(d) no reference is taken; otherwise a writable type
  ref is taken and dropped again BEFORE set_gpfn_from_mfn() (:47).
- Callers for PV: populate_physmap() xen/common/memory.c:392 (page was just
  given to d by alloc_domheap_pages()/assign_page()), memory_exchange() :900,
  gnttab_transfer() xen/common/grant_table.c:2503/2511.
- Between assign_pages() and :47 the page is on d's list with PGC_allocated and
  no extra reference. A second vCPU of the same PV domain that knows or guesses
  the MFN can XENMEM_decrease_reservation it (guest_remove_page(),
  xen/common/memory.c:493 get_page, then drops the allocation ref), so the
  page can be freed, and free_heap_pages() resets its M2P entry to
  INVALID_M2P_ENTRY (xen/common/page_alloc.c:1553-1554).
- The first vCPU then writes M2P[mfn] = guest-chosen gpfn for a page the domain
  no longer owns.

## What was looked for and not found
- No lock is held across assign and M2P write in populate_physmap(); no ref.
  So the interleaving is possible by reading.

## Effect: not shown to cross a boundary
- M2P is read-only for guests. A stale value on a free page is overwritten
  when the next owner maps it as guest RAM (PV: physmap.c:47; HVM:
  p2m_add_page() xen/arch/x86/mm/p2m.c:593-596). For the stale write to land
  AFTER the next owner's write, free + realloc + map by another domain all have
  to happen inside a window of a few instructions on the first vCPU.
- Xen's own uses of M2P for a page it does not track otherwise:
  paging_mark_dirty() xen/arch/x86/mm/paging.c:343-355 checks owner, then uses
  the M2P value as a log-dirty index (masked per level). Worst case found by
  reading: a wrong dirty bit for the victim during log-dirty.
- PV guests themselves treat M2P as a hint and cross-check with their P2M.
- No memory corruption or information leak in Xen was found on this path.

## Preconditions
- PV guest with >= 2 vCPUs. Qubes OS runs no PV guests by default (PVH/HVM;
  PV only for stubdomains: MiniOS stubdom has 1 vCPU; Linux stubdom is PV with
  1 vCPU). 5.1 step 1 is met in Xen terms (unprivileged PV guest).
- 5.1 step 3 (effect crosses a boundary) is NOT established.

## Verdict: HOLD
Interleaving shown by reading only; window not hit; no cross-domain effect
demonstrated. The earlier "pthreads model" is a model, not evidence about Xen.
Also the published patch adds get_page() per page on the hot populate path and
changes gnttab_transfer() error handling in the same patch (two changes).
Missing: (1) a concrete consumer of the wrong M2P value that harms Xen or
another domain, (2) a run on a booted Xen (XTF PV test with 2 vCPUs) hitting the
window. Without (1) this would be at most an ordinary robustness patch.
