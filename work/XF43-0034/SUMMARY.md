# Summary — XF43-0034 (Chunk X43-0034)

- **Chunk:** `X43-0034` (`r43`, class `G`, `xen/common/grant_table.c:1406-2588`, 1183 lines, 15 functions)
- **Counts:**
  - Functions: 15
  - `clean`: 11
  - `lead`: 1 (`unmap_common`, with 2 distinct defects logged in `FINDINGS.md`)
  - `unreachable`: 3 (`gnttab_populate_status_frames`, `gnttab_unpopulate_status_frames`, `grant_table_init`)
  - `not-built`: 0

## Leads by Confidence

- **High defect / Low trigger under Qubes defaults:**
  - `X43-0034-02` (`xen/common/grant_table.c:1448`) — `unmap_common()` returns after `domain_crash(ld)` without setting `op->status`, causing `gnttab_unmap_grant_ref()` / `gnttab_unmap_and_replace()` to copy 2 uninitialized Xen stack bytes (`common[].status`) into guest memory `uop->status`. Identical in `r44` and upstream `dev-qubes` (`HEAD 119f9b8f47`); duplicate of `X44-0097-03` (`work/XV-011`).
- **Medium defect / Low trigger under Qubes defaults:**
  - `X43-0034-01` (`xen/common/grant_table.c:1467`) — `unmap_common()` double-reads unlocked `map->ref` into `op->ref` and `ref` without `ACCESS_ONCE`/`read_atomic`, validating only `ref` while passing `op->ref` unchecked to `unmap_common_complete()`. Source-level fragility (GCC 14.3.1 `-O2` coalesced the two loads in `r44` per `work/XV-011`). Identical in `r44` and upstream `dev-qubes` (`HEAD 119f9b8f47`); duplicate of `X44-0097-01`.

## Reachability Check Against `scope.tsv`

`scope.tsv` labels `xen/common/grant_table.c` as class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"). Class `G` is accurate at file level, with four function-level refinements for this chunk under Qubes OS defaults:

1. `unmap_and_replace`, `gnttab_unmap_and_replace`, `gnttab_prepare_for_transfer`, and `gnttab_transfer` are rejected with `-ENOSYS` for HVM/PVH qubes by `hvm_grant_table_op` (`xen/arch/x86/hvm/hypercall.c:44-58`) and are reachable only by PV64 guests (PV64 Linux stub domains; `CONFIG_PV32` is off).
2. `gnttab_populate_status_frames` and `gnttab_unpopulate_status_frames` (plus v2 status/transitive branches in `gnttab_grow_table`, `gnttab_transfer`, and `release_grant_for_copy`) are unreachable under Qubes defaults because Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`xen/common/grant_table.c:186`) sets `GNTTAB_MAX_VERSION = 1` (`opt_gnttab_max_version = 1`).
3. `grant_table_init` is D0/BOOT-only (called solely from `domain_create` at `xen/common/domain.c:744`).
4. The PV IOMMU branch in `unmap_common:1561-1594` (`gnttab_need_iommu_mapping(ld)`) requires `!paging_mode_translate(ld) && need_iommu_pt_sync(ld)`, which is false for HVM/PVH driver domains and PV64 stub domains (no PCI passthrough), restricting it to dom0 under Qubes defaults.

## Verification & Model Record

- `ledger_check.py X43-0034 LEDGER.tsv`: `OK X43-0034 rows=15`
- All steps (source review, caller tracing, bug-class checklist, duplicate/r44/variant checks, and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session transcript, 0 refusal-fallback turns).
