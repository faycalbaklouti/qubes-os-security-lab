# Summary — XF44-0096 (`X44-0096`, `xen/common/grant_table.c:1-1407`)

## Function Counts
- Total functions: 37
- `clean`: 26
- `lead`: 2 (`get_paged_frame`, `map_grant_ref`)
- `unreachable`: 7 (`update_gnttab_par` [116-121], `gnttab_max_frames_init`, `max_maptrack_frames_init`, `parse_gnttab_limit`, `parse_gnttab_max_frames`, `parse_gnttab_max_maptrack_frames`, `parse_gnttab`)
- `not-built`: 2 (`update_gnttab_par` [137-140, `!CONFIG_HYPFS`], `grant_map_exists` [`CONFIG_HAS_GRANT_CACHE_FLUSH`])
- `ledger_check.py`: `OK X44-0096 rows=37`

## Leads by Confidence
- **high (0):** none
- **medium (1):**
  - `X44-0096-01` (`xen/common/grant_table.c:1362`): Stale v2 `shah` pointer in `map_grant_ref()` `undo_out` corrupts `shared_v1[2 * ref].flags` after `v2 -> v1` switch (incomplete XSA-501/XSA-517 fix; unfixed in upstream `4.23-unstable`; requires `gnttab=max-ver:2` under Qubes).
- **low (3):**
  - `X44-0096-02` (`xen/common/grant_table.c:1341`): `map_grant_ref()` `undo_out` ignores `replace_grant_host_mapping()` error before dropping page/type references (unfixed upstream; requires non-default PV domain with IOMMU plus `radix_tree_insert`/`iommu_legacy_map` failure).
  - `X44-0096-03` (`xen/common/grant_table.c:1353`): Unpatched XSA-517 (`v2 -> v1 -> v2` status frame UAF write) in `r44`/`r43` (fixed upstream by `e0a0823ee0`; already recorded in tracker; requires `gnttab=max-ver:2` under Qubes).
  - `X44-0096-04` (`xen/common/grant_table.c:506`): `get_paged_frame()` missing `!readonly` check for `p2m_ram_ro`/`p2m_ioreq_server` and missing `case -EPERM:` before `ASSERT_UNREACHABLE()` (already recorded in tracker; debug-only crash and intra-domain trap bypass).

## Scope Note Verification
- `scope.tsv` class `G` and reachability note are accurate for lines 290–1407; lines 116–230 are boot-only or dom0-only (`XSM_PRIV` hypfs), two functions are not built, and grant table v2 is disabled by default in Qubes via patch `1015`.

## Models Used
- Source audit, variant search, and lane deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No subagents or refusal fallbacks were invoked.
