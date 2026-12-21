# Findings: X43-0044 (`xen/arch/x86/mm/p2m.c:1-1477`, tree `r43`)

## LEAD X43-0044-01 | xen/arch/x86/mm/p2m.c:401 | p2m_get_page_from_gfn slow path locks parameter p2m but unlocks hostp2m via put_gfn

- **Path from attacker to line:**
  1. Nested HVM guest (`nestedhvm=1`) running an L2 guest triggers instruction emulation / GVA translation -> `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1605-1630`).
  2. When `nestedhvm_is_n2(v)` is true, `p2m = p2m_get_nestedp2m(v)` (`p2m.c:1628`) passes a nested p2m (not `hostp2m`) to `mode->gva_to_gfn(v, p2m, va, pfec)` (`p2m.c:1630`).
  3. `hap_gva_to_gfn_*` (`xen/arch/x86/mm/hap/guest_walk.c:32`) -> `hap_p2m_ga_to_gfn_*` (`hap/guest_walk.c:49,80,91`) -> `p2m_get_page_from_gfn(p2m, ...)` (`xen/arch/x86/mm/p2m.c:366-404`) (also via `guest_walk_tables` -> `map_domain_gfn` `guest_walk.c:547`).
- **Attacker control and defect:**
  The guest controls L2 CR3/page-table GFNs and concurrent P2M/memory operations (e.g. `XENMEM_decrease_reservation` causing `get_page()` in the fast path to return `NULL` while `*t` is `p2m_is_ram(*t)` or `p2m_is_pod(*t)`). When the slow path runs at `p2m.c:398-402`:
  ```c
      /* Slow path: take the write lock and do fixups */
      mfn = get_gfn_type_access(p2m, gfn_x(gfn), t, a, q, NULL);
      page = get_page_from_mfn_and_type(p2m->domain, mfn, *t);
      put_gfn(p2m->domain, gfn_x(gfn));
  ```
  Line 399 acquires `p2m_lock(p2m)` (the nested p2m), whereas line 401 calls `put_gfn(p2m->domain, ...)` (`asm/p2m.h:518`), which always calls `p2m_put_gfn(p2m_get_hostp2m(d), gfn)` instead of `p2m_put_gfn(p2m, gfn)`.
  Consequences:
  - `shown`: `nestedp2m->lock` is never released (`recurse_count == 1`, `defer_flush == 1`), and `this_cpu(mm_lock_level)` remains at `MM_LOCK_ORDER_p2m` (16).
  - `shown`: `hostp2m->defer_flush` underflows from `0` to `UINT_MAX` (`mm-locks.h:325`) and `hostp2m->lock.recurse_count` underflows (`mm-locks.h:147`), suppressing deferred EPT TLB flushes (`--defer_flush == 0` never triggers).
  - `shown`: On the next `mm_lock` with order < 16 on that PCPU (such as `nestedp2m_lock(d)` at `MM_LOCK_ORDER_nestedp2m = 8`), `_check_lock_level()` (`mm-locks.h:65-68`) triggers release-build `BUG()` (host panic); on debug builds, `ASSERT(gfn_locked_by_me(...))` at `p2m.c:326` panics immediately; another CPU attempting to lock the leaked `nestedp2m` (e.g. `p2m_flush_nestedp2m`) deadlocks.
- **Preconditions under Qubes defaults:**
  Requires an HVM guest with `nestedhvm=1` enabled by dom0/toolstack (disabled by default in Qubes), plus hitting the slow path (`page == NULL` on a RAM/PoD GFN or `p2m_locked_by_me(p2m)` true). No extra XSM permission needed.
- **Decisive observation for a lab test:**
  With `nestedhvm=1` on a test HVM guest, trigger `p2m_get_page_from_gfn()` slow path during an L2 GVA walk (e.g. concurrent `XENMEM_decrease_reservation` on the L2 page-table GFN); observe an immediate Xen `mm locking order violation: 16 > 8` `BUG()` panic in `_check_lock_level` on release builds (or `ASSERT(gfn_locked_by_me)` in `p2m_put_gfn` on debug builds).
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): `git log -L 413,418:xen/arch/x86/mm/p2m.c` shows `a8325f981c` (2025-03-31) touched line 415 but kept `put_gfn(p2m->domain, gfn_x(gfn))` at line 416; not fixed upstream.
  - `xsa-history.tsv`: not covered by any historical XSA.
  - Tracker `/srv/qubes-lab/tracker`: previously recorded on `r44` in `work/XF44-0124/FINDINGS.md` (`X44-0124-01`) and noted in `work/XF44-0108/CHECKLIST.md:35`.
- **Other tree (`r44`):**
  Same buggy code at `r44/xen/arch/x86/mm/p2m.c:414-416`.
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:p2m_get_page_from_gfn`: checked `get_page_from_gfn` (`asm/p2m.h:562`, passes `hostp2m`), `map_domain_gfn` (`guest_walk.c:547`, delegates to `p2m_get_page_from_gfn`), `p2m_get_gfn_type_access` (`p2m.c:280`, callers must unlock matching `p2m`).
  - `xenidx.py query --tree r43 "lock p2m or gfn on parameter p2m and unlock hostp2m via put_gfn"`: checked `p2m_put_gfn` (`p2m.c:324`), `put_gfn` (`asm/p2m.h:512`), `p2m_change_altp2m_gfn` (`altp2m.c:504`, properly uses `p2m_unlock(ap2m)`/`p2m_unlock(hp2m)`). No other mismatched `put_gfn` found in this chunk.
- **Optional features/modes:**
  - `nestedhvm`: Qubes default is `false` (`tools/libs/light/libxl_create.c:437` `libxl_defbool_setdefault(&b_info->nested_hvm, false)`; `qubes-core-admin` does not enable it). Guest cannot change it.
- **Ratings:**
  - `defect: high` — clear lock/unlock target mismatch producing lock leak, `defer_flush` underflow, and release-build `BUG()` host crash.
  - `trigger under Qubes defaults: low` — requires `nestedhvm=1`, which is disabled by default in Qubes OS and cannot be enabled by a guest.

---

## LEAD X43-0044-02 | xen/arch/x86/mm/p2m.c:554 | p2m_remove_entry clears M2P on a hole (p2m_invalid), desynchronizing M2P/P2M and enabling grant-v2 xenheap UAF

- **Path from attacker to line:**
  1. Any unprivileged HVM or PVH qube `d` (>= 2 vCPUs) invokes `HYPERVISOR_memory_op(XENMEM_remove_from_physmap, {domid = DOMID_SELF, gpfn = G1})` (`xen/common/memory.c:1617-1654`), allowed by `xsm_remove_from_physmap(XSM_TARGET, d, d)` (`xen/include/xsm/dummy.h:539-544`).
  2. `memory.c:1641` calls `page = get_page_from_gfn(d, G1, NULL, P2M_ALLOC)`, which returns `page(M1)` with a page ref and drops `p2m_read_lock`.
  3. Concurrently on another vCPU, `d` moves `M1` from `G1` to `G2` via `XENMEM_add_to_physmap` (`XENMAPSPACE_gmfn`, `XENMAPSPACE_shared_info`, or `XENMAPSPACE_grant_table` -> `xenmem_add_to_physmap_one()` `p2m.c:1985-2104`), leaving `P2M[G1] = p2m_invalid`, `P2M[G2] = (M1, p2m_ram_rw)`, and `M2P[M1] = G2`.
  4. The first vCPU resumes at `memory.c:1644`: `guest_physmap_remove_page(d, _gfn(G1), M1, 0)` (`physmap.c:64`) -> `p2m_remove_page()` (`p2m.c:598`) -> `p2m_remove_entry(p2m, G1, M1, 0)` (`p2m.c:523-582`).
- **Attacker control and defect:**
  The guest controls `G1`, `G2`, the page type mapped at `G1` (normal RAM, `shared_info`, or grant table shared/status frame), and concurrent hypercall timing. In `p2m_remove_entry()` (`p2m.c:534-557`):
  ```c
      for ( i = 0; i < (1UL << page_order); )
      {
          unsigned int cur_order;
          mfn_t mfn_return = p2m->get_entry(p2m, gfn_add(gfn, i), &t, &a, 0,
                                            &cur_order, NULL);

          if ( p2m_is_valid(t) &&
               (!mfn_valid(mfn) || t == p2m_mmio_direct ||
                !mfn_eq(mfn_add(mfn, i), mfn_return)) )
              return -EILSEQ;
          ...
      }

      if ( mfn_valid(mfn) )
      {
          for ( i = 0; i < (1UL << page_order); i++ )
          {
              p2m->get_entry(p2m, gfn_add(gfn, i), &t, &a, 0, NULL, NULL);
              if ( !p2m_is_special(t) && !p2m_is_shared(t) )
                  set_gpfn_from_mfn(mfn_x(mfn) + i, INVALID_M2P_ENTRY);
          }
      }
  ```
  Because `P2M[G1]` is now `p2m_invalid`, `p2m_is_valid(p2m_invalid)` is false at line 540 (bypassing `-EILSEQ`), and line 554 omits `!p2m_is_hole(t)` (unlike the error-rollback loop at line 574). Line 555 therefore overwrites `M2P[M1]` with `INVALID_M2P_ENTRY` while `P2M[G2]` still maps `M1` read/write.
  Consequences:
  - `shown`: Permanent M2P/P2M desynchronization (`P2M[G2] == (M1, p2m_ram_rw)` with `M2P[M1] == INVALID_M2P_ENTRY`) for any RAM, `shared_info`, or grant-table frame under default Qubes 4.3.2 config; allows a guest to alias `shared_info` or grant-table frames at multiple GFNs via `XENMEM_add_to_physmap` (since `old_gfn == INVALID_M2P_ENTRY` skips `p2m_remove_page` at `p2m.c:2098`) and breaks `arch_domain_soft_reset()` (`domain.c:1011`), dirty tracking (`paging.c:340`), and MCE poisoning (`mcaction.c:86`).
  - `shown`: If grant tables v2 are enabled (`gnttab=max-ver:2`) and `M1` is a v2 status frame (`XENMAPIDX_grant_table_status`), switching back to v1 via `GNTTABOP_set_version(1)` runs `gnttab_unpopulate_status_frames()` (`common/grant_table.c:1854-1909`), which reads `gfn = gnttab_get_frame_gfn()` -> `INVALID_GFN`, skips `gnttab_set_frame_gfn()` (leaving `P2M[G2] -> M1` mapped RW), drops the allocation ref (`pg->count_info == PGC_xen_heap`), and calls `free_xenheap_page(gt->status[i])` — a guest-to-hypervisor xenheap use-after-free.
- **Preconditions under Qubes defaults:**
  - M2P/P2M corruption and special-page multi-GFN aliasing: ANY unprivileged HVM or PVH qube with >= 2 vCPUs under 100% default Qubes OS 4.3.2 (`r43`, Xen 4.19.6-9) configuration and default dummy XSM.
  - Xenheap UAF via `gnttab_unpopulate_status_frames`: additionally requires `gnttab=max-ver:2` on Xen cmdline (disabled by default in Qubes).
- **Decisive observation for a lab test:**
  On Qubes 4.3.2 (`r43`), race `XENMEM_remove_from_physmap(DOMID_SELF, G1)` against `XENMEM_add_to_physmap(XENMAPSPACE_grant_table, 0, G2)` from a 2-vCPU PVH/HVM guest; observe that `G2` remains readable/writable while a subsequent `XENMEM_add_to_physmap(XENMAPSPACE_grant_table, 0, G3)` leaves both `G2` and `G3` simultaneously mapped to the same grant-table page (and with `gnttab=max-ver:2` on a status frame, `GNTTABOP_set_version(1)` returns 0 and frees the xenheap frame without crashing the domain while `G2` remains accessible).
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **FIXED upstream** by commit `b04114ae2d` (`x86/P2M: correct old entry checking in p2m_remove_entry()`, 2025-03-11), which changed lines 540-543 so holes require `mfn == INVALID_MFN` (returning `-EILSEQ` when `mfn_valid(mfn)`). **NOT backported to `r43` (Xen 4.19.6-9)!**
  - `xsa-history.tsv`: not assigned an XSA; XSA-384 (`eb6bbf7b30`) and XSA-486 (`02708d3b51`) fixed other grant-v2 status-frame mapping races in `xenmem_add_to_physmap_one`.
  - Tracker `/srv/qubes-lab/tracker`: not found (grep for `p2m_remove_entry` returned no match for this `r43`-specific bug; `XF44-0124` audited `r44` where `b04114ae2d` was already present).
- **Other tree (`r44`):**
  Fixed in `r44/xen/arch/x86/mm/p2m.c:555-558` (carries `b04114ae2d`). Present in `r43` only.
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:p2m_remove_entry`: checked `p2m_remove_page` (wrapper), `clear_mmio_p2m_entry` (`p2m.c:1201`, rejects non-`p2m_mmio_direct`, no M2P touch), `p2m_remove_identity_entry` (`p2m.c:1279`, checks exact type and MFN), `set_typed_p2m_entry` (`p2m.c:1125`, clears M2P only when `p2m_is_ram(ot)`).
  - `xenidx.py query --tree r43 "clear M2P entry with set_gpfn_from_mfn INVALID_M2P_ENTRY on p2m hole or mismatch"`: checked `set_typed_p2m_entry`, `set_shared_p2m_entry` (`not-built`), and `p2m_change_altp2m_gfn` (`altp2m.c:528`, calls `p2m_remove_entry(ap2m, ...)` which clears M2P even though `hostp2m` still maps the frame — noted in `XV-013/VERIFY.md:71`).
- **Optional features/modes:**
  - M2P/P2M corruption: none (default HVM/PVH qube with >= 2 vCPUs).
  - Grant v2 xenheap UAF escalation: `gnttab=max-ver:2`. Qubes default is `1` via `qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION = 1`); guest cannot change it.
- **Ratings:**
  - `defect: high` — missing hole check wipes live M2P entries, breaking P2M/M2P 1:1 invariant and causing guest-to-hypervisor xenheap UAF when grant v2 is enabled; fixed in Xen 4.20+ (`b04114ae2d`) but unbackported to Xen 4.19 (`r43`).
  - `trigger under Qubes defaults: high` — M2P corruption and special-page aliasing are reachable by any default 2-vCPU HVM/PVH qube in Qubes 4.3.2 (xenheap UAF escalation requires non-default `gnttab=max-ver:2`).

---

## LEAD X43-0044-03 | xen/arch/x86/mm/p2m.c:540 | p2m_remove_entry skips MFN validation for grant and foreign P2M types, clobbering active grant/foreign mappings

- **Path from attacker to line:**
  1. Any unprivileged HVM or PVH qube `d` (>= 2 vCPUs) has RAM page `M1` mapped at GFN `G1`.
  2. vCPU 0 calls `HYPERVISOR_memory_op(XENMEM_remove_from_physmap, {domid = DOMID_SELF, gpfn = G1})` (`xen/common/memory.c:1617-1654`), gets `page(M1)` via unlocked `get_page_from_gfn()` (`memory.c:1641`), and pauses before line 1644.
  3. vCPU 1 unmaps `G1` (`XENMEM_remove_from_physmap`) and calls `GNTTABOP_map_grant_ref` (`GNTMAP_host_map`) mapping a peer domain's granted frame `M_peer` at `G1` (`create_grant_p2m_mapping()` `arch/x86/hvm/grant_table.c:29` -> `p2m_add_page(d, G1, M_peer, 0, p2m_grant_map_rw)`).
  4. vCPU 0 resumes at `memory.c:1644`: `guest_physmap_remove_page(d, _gfn(G1), M1, 0)` -> `p2m_remove_page()` (`p2m.c:598`) -> `p2m_remove_entry(p2m, G1, M1, 0)` (`p2m.c:523-582`).
- **Attacker control and defect:**
  The guest controls `G1`, grant mapping at `G1`, and concurrent hypercall timing. In `p2m_remove_entry()` (`p2m.c:540-543,561-562`):
  ```c
          if ( p2m_is_valid(t) &&
               (!mfn_valid(mfn) || t == p2m_mmio_direct ||
                !mfn_eq(mfn_add(mfn, i), mfn_return)) )
              return -EILSEQ;
      ...
      rc = p2m_set_entry(p2m, gfn, INVALID_MFN, page_order, p2m_invalid,
                         p2m->default_access);
  ```
  `p2m_is_valid(t)` (`asm/p2m.h:171`) expands to `P2M_RAM_TYPES | P2M_MMIO_TYPES` and excludes `P2M_GRANT_TYPES` (`p2m_grant_map_rw`, `p2m_grant_map_ro`) and `p2m_map_foreign`. Thus line 540 skips checking `mfn_eq(M1, M_peer)` when `t` is a grant or foreign type, and line 561 overwrites `P2M[G1]` with `p2m_invalid`.
  Consequences:
  - `shown`: Active `p2m_grant_map_rw/ro` entry at `G1` is silently replaced with `p2m_invalid` while `d->grant_table->maptrack` retains `GNTMAP_host_map`; subsequent `GNTTABOP_unmap_grant_ref` fails permanently in `replace_grant_p2m_mapping()` (`arch/x86/hvm/grant_table.c:50-56`, `type != exp_type`) with `GNTST_general_error`, leaving the granting domain's page pinned until `d` is destroyed (`gnttab_release_mappings` releases it on teardown).
  - `shown`: For a translated domain holding `p2m_map_foreign` entries (non-default in Qubes), overwriting `p2m_map_foreign` with a mismatched `mfn` causes `p2m_entry_modify()` (`asm/p2m.h:1078`) to call `put_page(mfn_to_page(ofn))` and decrement `p2m->nr_foreign` before the deferred EPT TLB flush without the caller holding a reference on `ofn`.
- **Preconditions under Qubes defaults:**
  Any unprivileged 2-vCPU HVM or PVH qube under 100% default Qubes OS 4.3.2 (`r43`) config that has at least one active grant from another domain (e.g. dom0, sys-net, sys-usb, or qrexec/vchan peer). Default dummy XSM allows both hypercalls.
- **Decisive observation for a lab test:**
  On Qubes 4.3.2 (`r43`), race `XENMEM_remove_from_physmap(DOMID_SELF, G1)` against unmapping `G1` and `GNTTABOP_map_grant_ref(..., host_addr = G1 << 12)`; observe `XENMEM_remove_from_physmap` return `0` instead of `-EILSEQ`, `P2M[G1]` become `p2m_invalid`, and `GNTTABOP_unmap_grant_ref` subsequently fail with `GNTST_general_error` while Xen logs `old mapping invalid (type 0, ...)`.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **FIXED upstream** by commit `b04114ae2d` (2025-03-11), which replaced `p2m_is_valid(t)` with `p2m_is_any_ram(t) || p2m_is_broken(t)` (`P2M_RAM_TYPES | P2M_GRANT_TYPES | p2m_map_foreign`). **NOT backported to `r43` (Xen 4.19.6-9)!**
  - `xsa-history.tsv`: not assigned an XSA.
  - Tracker `/srv/qubes-lab/tracker`: not found (grep for `p2m_remove_entry` returned no match for this `r43`-only bug).
- **Other tree (`r44`):**
  Fixed in `r44/xen/arch/x86/mm/p2m.c:555-558` (carries `b04114ae2d`). Present in `r43` only.
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:p2m_remove_entry`: checked `p2m_remove_page`, `clear_mmio_p2m_entry`, `p2m_remove_identity_entry`, `set_typed_p2m_entry`, `relinquish_p2m_mapping` (`p2m.c:2146`).
  - `xenidx.py query --tree r43 "check p2m_is_valid before removing grant or foreign p2m mapping"`: checked `replace_grant_p2m_mapping` (`arch/x86/hvm/grant_table.c:50`, checks exact `type == exp_type` and `mfn_eq`), `p2m_add_page` (`p2m.c:669`, rejects `p2m_is_special(ot)`), `set_typed_p2m_entry` (`p2m.c:1061`, checks `p2m_is_special(ot)`). No sibling defect in this chunk.
- **Optional features/modes:**
  - None (default 2-vCPU HVM/PVH qube on Qubes OS 4.3.2 with any peer grant).
- **Ratings:**
  - `defect: high` — bypasses MFN verification for grant/foreign P2M entries and clobbers active mappings; fixed in Xen 4.20+ (`b04114ae2d`) but unbackported to `r43`.
  - `trigger under Qubes defaults: high` — reachable by any default 2-vCPU HVM/PVH qube on Qubes 4.3.2 with an active grant.

---

## LEAD X43-0044-04 | xen/arch/x86/mm/p2m.c:734 | p2m_add_page goto out on p2m_remove_entry failure skips M2P rollback for already-wiped target entries

- **Path from attacker to line:**
  1. Any unprivileged HVM or PVH qube `d` grants one of its own RAM pages `M_self` (currently mapped inside a 2 MiB superpage at `ogfn`) to itself (`dom = own domid`) and calls `GNTTABOP_map_grant_ref` (`GNTMAP_host_map`) targeting another GFN `gfn` (`gfn != ogfn`) that currently maps a RAM/special page `omfn` (`p2m_ram_rw`), after exhausting its HAP paging pool (by populating sparse GFNs).
  2. `map_grant_ref()` (`common/grant_table.c:1051-1250`, self-grant `rd == ld` allowed) -> `create_grant_host_mapping()` -> `create_grant_p2m_mapping()` (`arch/x86/hvm/grant_table.c:29`) -> `p2m_add_page(d, gfn, M_self, PAGE_ORDER_4K, p2m_grant_map_rw)` (`xen/arch/x86/mm/p2m.c:605-794`).
- **Attacker control and defect:**
  The guest controls `gfn`, `M_self` (at `ogfn` inside a superpage), `omfn` mapped at `gfn`, and HAP paging-pool exhaustion. In `p2m_add_page()`:
  ```c
      /* First, remove m->p mappings for existing p->m mappings */
      for ( i = 0; i < (1UL << page_order); i++ )
      {
          ...
          else if ( p2m_is_ram(ot) && !p2m_is_paged(ot) )
          {
              ASSERT(mfn_valid(omfn));
              set_gpfn_from_mfn(mfn_x(omfn), INVALID_M2P_ENTRY);
          }
      ...
      /* Then, look for m->p mappings for this range and deal with them */
      for ( i = 0; i < (1UL << page_order); i++ )
      {
          ...
          if ( owner != d )
              continue;
          ogfn = mfn_to_gfn(d, mfn_add(mfn, i));
          if ( !gfn_eq(ogfn, _gfn(INVALID_M2P_ENTRY)) &&
               !gfn_eq(ogfn, gfn_add(gfn, i)) )
          {
              ...
              if ( p2m_is_ram(ot) && !p2m_is_paged(ot) )
              {
                  if ( mfn_eq(omfn, mfn_add(mfn, i)) &&
                       (rc = p2m_remove_entry(p2m, ogfn, omfn, 0)) )
                      goto out;
              }
          }
      }
  ```
  Loop 1 (`p2m.c:685`) clears `M2P[omfn]` to `INVALID_M2P_ENTRY` before Loop 2 attempts `p2m_remove_entry(p2m, ogfn, omfn, 0)` (`p2m.c:733`). When `p2m_remove_entry` fails with `-ENOMEM` (splitting the 2 MiB superpage at `ogfn` cannot allocate a new L1 table from the exhausted HAP paging pool), `goto out` (`p2m.c:734`) skips the M2P/PoD rollback loop at `p2m.c:753-780` (added by XSA-389 only for `p2m_set_entry` failure).
  Consequences:
  - `shown`: `P2M[gfn]` still maps `omfn` (`p2m_ram_rw`), while `M2P[omfn]` is permanently `INVALID_M2P_ENTRY` (deterministic, no race needed), enabling special-page (`shared_info` / grant-table) multi-GFN aliasing and breaking M2P-dependent Xen paths.
  - `shown`: If `gnttab=max-ver:2` is enabled and `omfn` is a grant v2 status frame, `GNTTABOP_set_version(1)` -> `gnttab_unpopulate_status_frames()` (`common/grant_table.c:1854-1909`) reads `INVALID_GFN`, skips unmapping `gfn`, and frees the xenheap status frame while `P2M[gfn]` still maps it RW (deterministic guest-to-hypervisor xenheap UAF).
- **Preconditions under Qubes defaults:**
  - Deterministic M2P/P2M desync: any unprivileged HVM/PVH qube under 100% default Qubes config (self-grants allowed in `grant_table.c`, HAP paging pool is fixed-size per domain and exhaustible by sparse GFN population).
  - Xenheap UAF escalation: requires non-default `gnttab=max-ver:2`.
  - Could not establish without a live test the exact sparse GFN count needed to exhaust default Qubes HAP paging pool on 4.3.2, though `p2m_alloc_ptp` returning `INVALID_MFN` -> `-ENOMEM` in `ept_split_super_page` / `p2m_next_level` is statically confirmed.
- **Decisive observation for a lab test:**
  In an HVM/PVH guest, exhaust the HAP paging pool by mapping sparse GFNs, place a target page `omfn` at `gfn`, grant a page `M_self` inside an intact 2 MiB superpage at `ogfn` to self, and map it at `gfn` via `GNTTABOP_map_grant_ref`. Observe `GNTST_general_error` (`-ENOMEM` from `p2m_remove_entry`), `gfn` still mapping `omfn`, and `M2P[omfn] == INVALID_M2P_ENTRY` (observable by remapping a grant-table frame to `G3` without unmapping `gfn`, or freeing a v2 status frame if `gnttab=max-ver:2`).
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): `git log -L 748,755:xen/arch/x86/mm/p2m.c` shows `a6b051a87a` introduced `goto out` and XSA-389 (`74a11c43fd`) did not cover it; still unfixed upstream.
  - `xsa-history.tsv`: incomplete coverage of XSA-389 (`74a11c43fd`).
  - Tracker `/srv/qubes-lab/tracker`: previously recorded on `r44` in `work/XF44-0124/FINDINGS.md` (`X44-0124-02`, reviewed in `work/XV-013/VERIFY.md:202`, which did not trace the self-grant `create_grant_p2m_mapping` + grant-v2 status-frame path). Also note `work/XF44-0108/FINDINGS.md` separately recorded `p2m_add_page` overwriting 4 KiB `p2m_ioreq_server` entries with a 2 MiB superpage leaking `p2m->ioreq.entry_count` (`p2m_entry_modify` in `asm/p2m.h:1034`).
- **Other tree (`r44`):**
  Same buggy code at `r44/xen/arch/x86/mm/p2m.c:700-755`.
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:p2m_add_page`: checked `xenmem_add_to_physmap_one` (`p2m.c:1985`, removes `prev_mfn` and `old_gfn` before calling `p2m_add_page`), `set_typed_p2m_entry` (`p2m.c:1036`, clears M2P only after `p2m_set_entry`), `p2m_remove_entry` (covered in LEAD-02/03).
  - `xenidx.py query --tree r43 "clear M2P entry then goto out error path without restoring M2P"`: checked `p2m_remove_entry`, `clear_mmio_p2m_entry`, `destroy_m2p_mapping` (`x86_64/mm.c:265`, dom0/boot). Note `p2m_add_page` line 712 (`owner == dom_cow`) has the same `return -EINVAL` without M2P restore (`CONFIG_MEM_SHARING` is off).
- **Optional features/modes:**
  - M2P desync: none (default HVM/PVH qube).
  - Xenheap UAF escalation: `gnttab=max-ver:2` (Qubes default is `1` via `qubes-vmm-xen/1015-gnttab-disable-grant-tables-v2-by-default.patch`; guest cannot change it).
- **Ratings:**
  - `defect: medium` — incomplete XSA-389 rollback path deterministically corrupts M2P/P2M consistency (and yields xenheap UAF under grant v2).
  - `trigger under Qubes defaults: medium` — deterministic via self-grant + HAP paging-pool exhaustion under default Qubes config, but impact under default grant v1 is limited to M2P desync / special-page aliasing within the attacker domain rather than xenheap UAF.

---

## LEAD X43-0044-05 | xen/arch/x86/mm/p2m.c:936 | p2m_change_type_range walks altp2m_eptp/altp2m_p2m without altp2m_list_lock, racing teardown to NULL deref in rangeset_{add,remove}_range

- **Path from attacker to line:**
  1. Stub domain for an HVM target domain `d` (with `altp2m` enabled) calls `HYPERVISOR_dm_op(XEN_DMOP_track_dirty_vram)` (`xen/arch/x86/hvm/dm.c:458`) -> `track_dirty_vram()` (`dm.c:47-66`) -> `hap_track_dirty_vram()` (`xen/arch/x86/mm/hap/hap.c:98,105,151`) -> `p2m_change_type_range()` (`xen/arch/x86/mm/p2m.c:916-951`).
  2. Concurrently, `d` (under `altp2m=mixed`) or a control/monitoring domain destroys altp2m view `i` via `HVMOP_altp2m` (`HVMOP_altp2m_destroy_p2m`) -> `p2m_destroy_altp2m_by_id(d, i)` (`xen/arch/x86/mm/altp2m.c:435-465`) -> `p2m_reset_altp2m(d, i, ALTP2M_DEACTIVATE)` (`altp2m.c:304-327`) -> `p2m_free_logdirty(altp2m)` (`p2m.c:60-67`).
- **Attacker control and defect:**
  `p2m_destroy_altp2m_by_id()` calls `domain_pause_except_self(d)` (`altp2m.c:443`), which pauses only `d`'s vCPUs and does **not** pause `d`'s stub domain executing `XEN_DMOP_track_dirty_vram`. `p2m_destroy_altp2m_by_id()` acquires `altp2m_list_lock(d)` (not `hostp2m` lock), calls `p2m_reset_altp2m()` — which acquires `p2m_lock(altp2m)`, frees `altp2m->logdirty_ranges` and sets it to `NULL` (`p2m.c:65-66`), and unlocks `altp2m` — and only afterwards sets `d->arch.altp2m_eptp[i] = mfn_x(INVALID_MFN)` (`altp2m.c:458`).
  Meanwhile, `p2m_change_type_range()` (`p2m.c:930-945`) reads `d->arch.altp2m_eptp[i]` without `altp2m_list_lock(d)` (violating `mm-locks.h:290`):
  ```c
      if ( unlikely(altp2m_active(d)) )
      {
          unsigned int i;

          for ( i = 0; i < MAX_ALTP2M; i++ )
          {
              if ( d->arch.altp2m_eptp[i] != mfn_x(INVALID_MFN) )
              {
                  struct p2m_domain *altp2m = d->arch.altp2m_p2m[i];

                  p2m_lock(altp2m);
                  change_type_range(altp2m, start, end, ot, nt);
                  p2m_unlock(altp2m);
              }
          }
      }
  ```
  If `p2m_change_type_range()` observes `d->arch.altp2m_eptp[i] != INVALID_MFN` before `altp2m.c:458` and acquires `p2m_lock(altp2m)` after `p2m_reset_altp2m()` releases it, `change_type_range(altp2m, ...)` runs with `altp2m->logdirty_ranges == NULL` and calls `rangeset_add_range(NULL, start, end)` (`p2m.c:903`) or `rangeset_remove_range(NULL, start, end)` (`p2m.c:899`). Neither `rangeset_add_range()` (`common/rangeset.c:123`) nor `rangeset_remove_range()` (`common/rangeset.c:191`) checks `if ( !r )`.
  Consequences:
  - `shown`: Immediate `write_lock(&((struct rangeset *)NULL)->lock)` NULL-pointer dereference in Xen (`common/rangeset.c:123,191`), causing a host crash / panic.
  - `shown`: Same missing `altp2m_list_lock(d)` pattern exists in `p2m_change_entry_type_global` (`p2m.c:104-119`), `p2m_memory_type_changed` (`p2m.c:139-154`), and `p2m_finish_type_change` (`p2m.c:1003-1021`), racing `p2m_reset_altp2m()` -> `ept_p2m_uninit()`/`ept_p2m_init()` (where `ept_p2m_init` `-ENOMEM` leaves `ept->invalidate` freed/NULL).
- **Preconditions under Qubes defaults:**
  Requires `altp2m` enabled on the HVM domain (e.g. `altp2m=mixed` or external monitor destroying views while the stubdom calls `XEN_DMOP_track_dirty_vram`). `altp2m` is disabled by default in Qubes OS.
- **Decisive observation for a lab test:**
  On an HVM guest with `altp2m=mixed` and a stubdom, concurrently loop `HVMOP_altp2m_create_p2m`/`HVMOP_altp2m_destroy_p2m` from the guest against `XEN_DMOP_track_dirty_vram` from the stubdom; observe a Xen page fault (NULL dereference in `rangeset_add_range` or `rangeset_remove_range`) crashing the host.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): `git log -L 948,965:xen/arch/x86/mm/p2m.c` shows only `8f694f789e` (`#ifdef CONFIG_ALTP2M`) and `06cf6cdab4` (`d->nr_altp2m`); `altp2m_list_lock(d)` is still missing upstream.
  - `xsa-history.tsv`: not covered by any historical XSA.
  - Tracker `/srv/qubes-lab/tracker`: not found (not reported in `XF44-0124` or anywhere else in `/srv/qubes-lab/tracker`).
- **Other tree (`r44`):**
  Same buggy code at `r44/xen/arch/x86/mm/p2m.c:949-964` (and siblings `p2m_change_entry_type_global`, `p2m_memory_type_changed`, `p2m_finish_type_change`), wrapped in `#ifdef CONFIG_ALTP2M`.
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm/p2m.c:p2m_change_type_range`: directly flagged the 3 sibling functions in `p2m.c` (`p2m_finish_type_change`:1003, `p2m_memory_type_changed`:139, `p2m_change_entry_type_global`:104) — all omit `altp2m_list_lock(d)`.
  - `xenidx.py query --tree r43 "iterate altp2m_eptp and lock altp2m_p2m without altp2m_list_lock"`: checked `p2m_find_altp2m_by_eptp` (`p2m-ept.c:1590`, properly holds `altp2m_list_lock`), `p2m_flush_altp2m`/`p2m_destroy_altp2m_by_id`/`p2m_init_next_altp2m` (`altp2m.c`, all hold `altp2m_list_lock`). Also checked `ept_set_ad_sync` (`p2m-ept.c:1297-1314`) and `p2m_change_altp2m_gfn` (`altp2m.c:513-522`), which also read `altp2m_eptp[]` without `altp2m_list_lock(d)` (outside this chunk).
- **Optional features/modes:**
  - `altp2m`: Qubes default is disabled (`tools/libs/light/libxl_create.c:454-461` `LIBXL_ALTP2M_MODE_DISABLED`, `altp2m_count = 0`; `qubes-core-admin` never enables it). Guest cannot change it.
- **Ratings:**
  - `defect: high` — missing `altp2m_list_lock(d)` violates documented lock discipline (`mm-locks.h:290`) and directly triggers a Xen NULL-pointer dereference crash in `rangeset_{add,remove}_range` when racing altp2m view destruction against `XEN_DMOP_track_dirty_vram`.
  - `trigger under Qubes defaults: low` — requires `altp2m` enabled on the target HVM domain, which is off by default in Qubes OS and cannot be enabled by a guest.
