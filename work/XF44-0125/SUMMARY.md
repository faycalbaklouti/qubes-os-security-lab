# XF44-0125 Summary — Chunk X44-0125 (`xen/arch/x86/mm/p2m.c:1499-2267`, tree `r44`)

## Function Counts

| Metric | Count | Functions |
|---|---:|---|
| Total functions | 15 | `xen/arch/x86/mm/p2m.c:1499-2267` |
| `clean` | 7 | `p2m_get_p2m`, `np2m_schedule`, `paging_gva_to_gfn`, `mmio_order`, `map_mmio_regions`, `unmap_mmio_regions`, `p2m_log_dirty_range` |
| `lead` | 3 | `p2m_add_foreign`, `xenmem_add_to_physmap_one`, `relinquish_p2m_mapping` (5 distinct leads total) |
| `unreachable` | 4 | `nvcpu_flush`, `p2m_get_nestedp2m_locked`, `p2m_get_nestedp2m`, `xenmem_access_to_p2m_access` |
| `not-built` | 1 | `audit_p2m` (`#if P2M_AUDIT`, `CONFIG_DEBUG` unset) |

Gate validation: `python3 /srv/lanes/xenwave/ledger_check.py X44-0125 LEDGER.tsv` -> `OK X44-0125 rows=15`.

## Leads by Confidence

| Lead ID | Location | Defect | Trigger under Qubes defaults | Upstream / Tracker Status | Summary |
|---|---|---|---|---|---|
| `X44-0125-01` | `xen/arch/x86/mm/p2m.c:2083` | `high` | `high` | Fixed upstream in `XSA-535` (`CVE-2026-119782`, `a644c78e9740`) and in `r43` (`0508-xsa535-2.patch`); unpatched in `r44` (known in tracker `rdevel-4.22.0-xsa-gap`) | `xenmem_add_to_physmap_one()` calls `guest_remove_page()` while holding `get_gfn()`'s `p2m_lock` (`defer_flush > 0`) without an extra `prev_page` reference, freeing `prev_mfn` before `put_gfn()` flushes the P2M TLB; reachable by any multi-vCPU HVM/PVH qube on itself. |
| `X44-0125-02` | `xen/arch/x86/mm/p2m.c:1959` | `high` | `low` | Fixed upstream in `XSA-535` (`CVE-2026-119783`, `768deeb73ee9`) and in `r43` (`0509-xsa535-3.patch`); unpatched in `r44` (known in tracker `rdevel-4.22.0-xsa-gap`) | `p2m_add_foreign()` calls `guest_remove_page()` while holding `get_gfn()`'s `p2m_lock` without an extra `prev_page` reference, freeing `prev_mfn` before `put_gfn()` flushes `tdom`'s P2M TLB; requires a translated (`PVH`/`HVM`) domain with `XSM_TARGET` over `fdom` (`tdom != fdom`), whereas Qubes defaults run PV64 stub domains and PV64 dom0. |
| `X44-0125-03` | `xen/arch/x86/mm/p2m.c:2074` | `high` | `low` | Fixed upstream in `4565af21821a` / `stable-4.22` `8d8d8662dd` (non-XSA); unpatched in both `r44` and `r43` (recorded in tracker `EXP-U68-N1`) | `xenmem_add_to_physmap_one()` (`:2074`) and `p2m_add_foreign()` (`:1952`) fail to reject `p2m_is_special()` P2M entries, allowing `p2m_remove_page()` on `p2m_map_foreign` `is_special_page` (IOREQ server) slots (`ASSERT_UNREACHABLE()` / `-EILSEQ` on `r44`, pre-flush UAF on `r43`) when called by a translated stub domain, or self-grant P2M overwrite by an HVM/PVH qube. |
| `X44-0125-04` | `xen/arch/x86/mm/p2m.c:2022` | `high` | `low` | Fixed upstream in `XSA-540` (`CVE-2026-142560`, `d2cb35d1b1cc`); unpatched in both `r44` and `r43` (known in tracker `2026-12-15-xsa-533-541`) | `xenmem_add_to_physmap_one()` (`XENMAPSPACE_gmfn`) moves grant-table v2 status frames and clears M2P without `grant_write_lock`, racing `gnttab_unpopulate_status_frames()` (`2 -> 1`); mitigated under Qubes defaults by `1015-gnttab-disable-grant-tables-v2-by-default.patch` unless booted with `gnttab=max-ver:2`. |
| `X44-0125-05` | `xen/arch/x86/mm/p2m.c:2163` | `high` | `low` | **NEW / UNFIXED UPSTREAM** (still present at `xen.git` `staging` `4d908c5ec8` and `stable-4.22` `59e7e39179`; not in `r43` which lacks `ac607edc2e26`; not in tracker) | `relinquish_p2m_mapping()` calls `p2m_set_entry(..., p2m_invalid)` on `p2m_map_foreign` entries without holding an extra page reference, deterministically tripping `p2m_entry_modify()`'s `(ci & PGC_count_mask) <= (ci & PGC_allocated ? 2 : 1)` guard (`ac607edc2e26`): `ASSERT_UNREACHABLE()` host panic on debug builds, and permanent `-EILSEQ` failure of `XEN_DOMCTL_destroydomain` (leaking the zombie domain and foreign page refs) on release builds; low trigger under Qubes defaults because Qubes runs PV64 stub domains and PV64 dom0. |

## `scope.tsv` Note Verification

`scope.tsv` states `XENMEM_access_op only from the stub domain on its target`; in `xen/common/mem_access.c:50-56`, `xsm_mem_access(XSM_DM_PRIV, d)` indeed permits a stub domain, but line 55 (`!vm_event_check_ring(d->vm_event_monitor)`) immediately rejects `XENMEM_access_op` with `-ENODEV` unless dom0 enabled `vm_event_monitor` via `XEN_DOMCTL_vm_event_op` (off in Qubes OS). `XEN_DMOP_relocate_memory`, `XEN_DMOP_track_dirty_vram`, and `XEN_DOMCTL_memory_mapping` are also reachable from a stub domain into this chunk.

## Models Used (from Session Transcripts)

- **Function-by-function source review & `LEDGER.tsv` / `LEDGER.times` (rows 1–13 in attempt-1; rows 14–15, full re-verification, `CHECKLIST.md`, `FINDINGS.md`, `xenidx.py` variant analysis, duplicate search, and `SUMMARY.md` in resumed run):** `ai-gateway/gemini/gemini-4-neon` (`xhigh`, configured lane model) and `ai-gateway/gemini/gemini-4-carbon` (`high`, automatic retry/fallback model; attempt-1 transcript `attempt-1/out.jsonl`: 195 `gemini-4-neon` / 27 `gemini-4-carbon` assistant events; resumed session transcript: `gemini-4-neon` initial turns followed by `gemini-4-carbon` fallback).
