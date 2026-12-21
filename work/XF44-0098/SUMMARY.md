# Summary: XF44-0098 (`X44-0098`, `xen/common/grant_table.c:2591-4073`)

## Counts
- Chunk: `X44-0098` (tree `r44`, class `G`, `xen/common/grant_table.c:2591-4073`, 1,483 lines)
- Functions reviewed: `20`
- `clean`: `17`
- `lead`: `1`
- `unreachable`: `0`
- `not-built`: `2` (`_cache_flush`, `gnttab_cache_flush` — guarded by `#ifdef CONFIG_HAS_GRANT_CACHE_FLUSH`, ARM-only, unset in Qubes x86_64 `xen/.config`)
- Ledger gate: `OK X44-0098 rows=20` (`ledger_check.py`)

## Leads by confidence
1. **`X44-0098-01`** (`xen/common/grant_table.c:3887`, `gnttab_release_mappings`)
   - Ratings: `defect: high`, `trigger under Qubes defaults: low`
   - Summary: `domain_kill()` runs `domain_teardown()` -> `gnttab_release_mappings(d)` before `domain_relinquish_resources()` runs `pci_release_devices(d)` and `iommu_free_pgtables(d)`, dropping foreign page/type references and clearing `GTF_reading | GTF_writing` while `d`'s P2M/IOMMU grant mappings remain active. Normal Qubes/libxl teardown calls `xc_deassign_device()` before `xc_domain_destroy()`, though `libxl_pci.c:2172-2175, 2195` swallows `xc_deassign_device()` failures.
   - Duplicate check: Unfixed in `r43` (`3880-4020`), `r44` (`3887-4027`), and newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`). Already recorded in the tracker as `EXP-U67-02` (`/srv/qubes-lab/tracker/work/EXP-U67/finding-02/report.md`); no upstream submission found in `docs/submissions.md` or `JUDGE-QUEUE/`.

## `scope.tsv` reachability check
`scope.tsv` marks `xen/common/grant_table.c` as class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"). That classification is accurate overall, with three chunk-level refinements:
- `_cache_flush` (`3590-3666`) and `gnttab_cache_flush` (`3669-3700`) are not built on x86_64 (`CONFIG_HAS_GRANT_CACHE_FLUSH` is ARM-only).
- Grant table v2 paths (sub-page grants, transitive grants in `acquire_grant_for_copy`, status-frame population in `gnttab_set_version`/`gnttab_get_status_frames`) are disabled by Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION 1`).
- `gnttab_release_mappings` (`3887-4027`) and `grant_table_warn_active_grants` (`4030-4073`) are invoked only from dom0 `domctl` (`XEN_DOMCTL_destroydomain`, `XEN_DOMCTL_soft_reset`), operating on guest-populated maptrack and active grant state.

## Non-lead notes recorded in `CHECKLIST.md`
- `acquire_grant_for_copy` (`2659-2792`, v2-only, disabled by Qubes patch 1015): concurrent transitive callers dropping locks with `old_pin == 0` can clear `rd`'s `*status` via `reduce_status_for_pin` (`2727`) before a winning caller increments `act->pin` (`td`'s page ref and status entry stay intact); `act->start:15` truncates bit 15 of `uint16_t sha2->sub_page.page_off` (`2841`).
- `_cache_flush` (`3622-3627`, not built on x86_64): ARM-only missing `put_page(page)` when `owner != NULL && !owner->grant_table` (already fixed upstream in `d543746a48`).
- `gnttab_get_status_frames` (`3424-3436`): lacks `block_speculation()` before sequential `i = 0 .. op.nr_frames - 1` loop (`gt->status` is NULL-initialized under Qubes v1 defaults).

## Models used (verified from session transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XF44-0098--/2026-12-21T01-35-41-516Z_01a2963d-7bcc-78c1-9263-6e292248a07c.jsonl`
- Source audit, per-function ledgering, 12 bug-class passes, duplicate/variant checks, and report drafting (100% of assistant turns, no refusal fallbacks): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- No patches, upstream submissions, or user-facing docs were authored.
