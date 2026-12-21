# Summary: XF43-0044 (`X43-0044`, `r43`, `xen/arch/x86/mm/p2m.c:1-1477`)

## Counts
- Functions reviewed: 45
- `clean`: 23
- `lead`: 4 functions (`p2m_get_page_from_gfn`, `p2m_remove_entry`, `p2m_add_page`, `p2m_change_type_range`) yielding 5 distinct leads
- `unreachable`: 17
- `not-built`: 1 (`set_shared_p2m_entry`, `# CONFIG_MEM_SHARING is not set`)
- Ledger gate: `ledger_check.py X43-0044 LEDGER.tsv` -> `OK X43-0044 rows=45`

## Leads by Confidence / Qubes Default Reachability

### High defect, high trigger under Qubes 4.3.2 (`r43`) defaults (r43-only unbackported fixes)
1. **`X43-0044-02` (`xen/arch/x86/mm/p2m.c:554`, `p2m_remove_entry`):** Missing hole check (`!p2m_is_hole(t)`) clears `M2P[mfn]` to `INVALID_M2P_ENTRY` when `XENMEM_remove_from_physmap` races `XENMEM_add_to_physmap` moving the page to another GFN. Breaks P2M/M2P 1:1 invariant and enables special-page multi-GFN aliasing under default Qubes 4.3.2; escalates to guest-to-hypervisor xenheap UAF via `gnttab_unpopulate_status_frames()` if `gnttab=max-ver:2` is enabled. Fixed upstream in `b04114ae2d` (`r44`/4.23-unstable), not backported to `r43` (Xen 4.19.6-9). Not previously in `/srv/qubes-lab/tracker`.
2. **`X43-0044-03` (`xen/arch/x86/mm/p2m.c:540`, `p2m_remove_entry`):** `p2m_is_valid(t)` excludes `p2m_grant_map_rw/ro` and `p2m_map_foreign`, so a racing `XENMEM_remove_from_physmap` skips MFN validation and overwrites an active peer grant mapping with `p2m_invalid` while maptrack remains active (causing permanent `GNTST_general_error` on unmap and pinning the granting domain's page until teardown). Fixed upstream in `b04114ae2d`, not backported to `r43`. Not previously in `/srv/qubes-lab/tracker`.

### Medium defect, medium trigger under Qubes defaults (present in r43, r44, upstream)
3. **`X43-0044-04` (`xen/arch/x86/mm/p2m.c:734`, `p2m_add_page`):** `goto out` on `p2m_remove_entry()` failure bypasses M2P rollback for entries already wiped in Loop 1 (`p2m.c:685`), leaving live P2M mappings with `INVALID_M2P_ENTRY` deterministically via a self-grant (`create_grant_p2m_mapping`) when HAP paging pool exhaustion prevents superpage splitting (escalates to xenheap UAF under non-default `gnttab=max-ver:2`). Duplicate of `XF44-0124` (`X44-0124-02`, with self-grant trigger newly traced here).

### High defect, low trigger under Qubes defaults (optional features disabled by default; present in r43, r44, upstream)
4. **`X43-0044-05` (`xen/arch/x86/mm/p2m.c:936`, `p2m_change_type_range` + siblings `p2m_change_entry_type_global`:104, `p2m_memory_type_changed`:139, `p2m_finish_type_change`:1003):** Walks `d->arch.altp2m_eptp[i]` and `d->arch.altp2m_p2m[i]` without `altp2m_list_lock(d)`, racing `p2m_destroy_altp2m_by_id()` -> `p2m_reset_altp2m()` -> `p2m_free_logdirty()` (which nulls `altp2m->logdirty_ranges` while `domain_pause_except_self(d)` does not pause the stubdom calling `XEN_DMOP_track_dirty_vram`), causing a NULL-pointer dereference host panic in `rangeset_add_range`/`rangeset_remove_range`. Requires `altp2m` (disabled by default in Qubes). New lead, not previously in `/srv/qubes-lab/tracker`.
5. **`X43-0044-01` (`xen/arch/x86/mm/p2m.c:401`, `p2m_get_page_from_gfn`):** Slow path locks parameter `p2m` (`get_gfn_type_access`) but unlocks `hostp2m` via `put_gfn(p2m->domain, ...)` instead of `p2m_put_gfn(p2m, gfn)`, leaking `nestedp2m->lock`, underflowing `hostp2m->defer_flush`/`recurse_count`, and hitting release-build `BUG()` in `_check_lock_level()` on the next lower-order mm lock. Requires `nestedhvm=1` (disabled by default in Qubes). Duplicate of `XF44-0124` (`X44-0124-01`).

## Model Record
- Session model (from `PI_PROVIDER` / `PI_MODEL` / `PI_REASONING_LEVEL` and session transcript): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), zero refusal fallbacks.
- Steps performed by `ai-gateway/gemini/gemini-4-neon`:
  - Source review and caller/input tracing (`LEDGER.tsv`, `LEDGER.times`)
  - 12-bug-class audit and XSA history review (`CHECKLIST.md`)
  - Lead documentation, duplicate search, `r44` comparison, and `xenidx.py` variant search (`FINDINGS.md`)
  - Ledger gate verification (`ledger_check.py`) and summary (`SUMMARY.md`, `STATUS`)
- No patches, upstream texts, or public proof folders were written or queued (source-review finder lane only).
