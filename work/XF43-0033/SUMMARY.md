# Summary — XF43-0033 (`X43-0033`, `r43`, `xen/common/grant_table.c:1-1405`)

## Function Counts (`LEDGER.tsv`)
- Total functions: 37 (`ledger_check.py`: `OK X43-0033 rows=37`)
- `clean`: 25
- `lead`: 3 (`get_paged_frame`, `grant_map_exists`, `map_grant_ref` — 5 distinct leads in `FINDINGS.md`)
- `unreachable`: 8 (7 boot/dom0 parameter helpers; 1 grant table v2 helper `_set_status_v2`, disabled by Qubes patch 1015 `GNTTAB_MAX_VERSION 1`)
- `not-built`: 1 (`update_gnttab_par` 137–140, `#else` of `CONFIG_HYPFS`)

## Scope Note Verification (`scope.tsv`)
`scope.tsv` marks `xen/common/grant_table.c` as class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"). That class is accurate for the file overall, with three narrower boundaries in lines 1–1405 under Qubes 4.3 defaults:
1. Parameter parsers (`116–230`) are `__init` boot-only or dom0 `XSM_PRIV`-only (`hypfs.c:686`, `sysctl.c:45`).
2. Grant table v2 paths (`_set_status_v2` and v2 branches) are disabled by Qubes patch 1015 (`GNTTAB_MAX_VERSION 1`, `grant_table.c:186`).
3. `grant_map_exists` (`GNTTABOP_cache_flush`) is blocked for HVM/PVH guests by `hvm_grant_table_op` (`xen/arch/x86/hvm/hypercall.c:57`) and reachable only by PV domains (including PV64 stub domains `<name>-dm`); `r44` disables it on x86 via `CONFIG_HAS_GRANT_CACHE_FLUSH`.

## Leads by Confidence

### High defect / High trigger under Qubes 4.3 defaults
None (the directly Qubes-default-reachable lead is medium defect: Spectre v1 hardening gap).

### Medium defect / High trigger under Qubes 4.3 defaults
- `X43-0033-03` (`xen/common/grant_table.c:967`, `grant_map_exists`): guest-controlled continuation offset `*cur_ref` indexes `rgt->active[]` via `active_entry_acquire()` without `block_speculation()` or `array_index_nospec()`, unlike all sibling callers. Reachable in `r43` from any PV64 stub domain (`<name>-dm`) under Qubes 4.3 defaults; disabled on x86 in `r44`/upstream (`5642a6055c`), unhardened on ARM.

### High defect / Low trigger under Qubes 4.3 defaults
- `X43-0033-01` (`xen/common/grant_table.c:1361`, `map_grant_ref`): novel incomplete fix of XSA-501/XSA-517 (present in `r43`, `r44`, and upstream `HEAD` `119f9b8f47`). After a v2->v1 switch on reserved `ref` (`1..7`), `undo_out` sets `status = &shah->flags` without recomputing `shah` for v1's 8-byte stride, clearing `GTF_reading`/`GTF_writing` on wrong entry `2 * ref` (`2, 4, 6, 8, 10, 12, 14`) and leaving `ref` stuck. Gated on grant table v2 (disabled by Qubes patch 1015).
- `X43-0033-02` (`xen/common/grant_table.c:1351`, `map_grant_ref`): unbackported XSA-517 (`e0a0823ee0`, CVE-2026-79610) in both `r43` and `r44` (noted in tracker `EXP-U67/covered-clean.md:72`). A v2->v1->v2 cycle across dropped `grant_read_lock(rgt)` leaves `status` pointing to a freed xenheap status frame, causing an atomic `lock andw` UAF write. Gated on grant table v2 (disabled by Qubes patch 1015).
- `X43-0033-04` (`xen/common/grant_table.c:1339`, `map_grant_ref`): novel unfixed bug in `r43`, `r44`, and upstream `HEAD`. `undo_out` discards `replace_grant_host_mapping()`'s error return before calling `put_page_type`, `put_page`, and decrementing `act->pin`. In a PV domain with `gnttab_need_iommu_mapping(ld)`, a non-crashing `maptrack_tree` (`-ENOMEM`/`-EBUSY`) or IOTLB flush failure raced with detaching a pinned L1 page table from L2 leaves a dangling writable PV grant PTE after dropping references. Low trigger under Qubes defaults because untrusted driver domains are HVM and PV stubdoms have no PCI passthrough.

### Medium defect / Low trigger under Qubes 4.3 defaults
- `X43-0033-05` (`xen/common/grant_table.c:515`, `get_paged_frame`): missing `case -EPERM:` for `p2m_mmio_direct` from `check_get_page_from_gfn()` hits `ASSERT_UNREACHABLE()` (present in `r43`, `r44`, upstream `HEAD`; duplicate of tracker `11327-09` / `EXP-U67-D03`). Reached by `sys-net`/`sys-usb`, but Qubes ships `# CONFIG_DEBUG is not set`, compiling `ASSERT_UNREACHABLE()` to a no-op returning `GNTST_bad_page`.

## Model Record (from session transcript)
- All steps (source review, ledger creation, 12-class checklist pass, duplicate/r44/variant analysis, findings write-up, validation): `ai-gateway/gemini/gemini-4-neon` (`xhigh`; 100% of assistant turns, no refusal fallback).
- No code patches, PRs, issues, comments, or mails were written or queued (source review lane only).
