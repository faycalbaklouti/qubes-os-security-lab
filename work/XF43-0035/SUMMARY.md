# Summary — Chunk X43-0035 (`xen/common/grant_table.c:2589-4065`, tree `r43`)

## Counts

- Functions reviewed: 20
- Clean: 18
- Lead: 2 (`_cache_flush`, `gnttab_set_version`, producing 3 leads)
- Unreachable: 0
- Not-built: 0

## Leads by confidence

### High defect / High trigger under Qubes R4.3 defaults (PV64 stubdomains)
1. **X43-0035-01** (`xen/common/grant_table.c:3640`, `_cache_flush`): Unaligned `v += cflush->offset` passed to `clean_dcache_va_range()` / `clean_and_invalidate_dcache_va_range()` -> `flush_area_local(v, FLUSH_CACHE | FLUSH_ORDER(0))` -> `cache_flush(v, 4096)`, issuing unguarded Ring-0 `clflush`/`clflushopt` past the end of `mfn` into `mfn + 1` and causing a fatal `#PF` host crash when `mfn + 1` is unmapped in Xen's directmap. Duplicate of `EXP-U67-01`; removed on x86 in Xen 4.21+ / `r44` (`5642a6055c`), still present in `r43` (`xen-hypervisor-4.19.6-9`).
2. **X43-0035-02** (`xen/common/grant_table.c:3619`, `_cache_flush`): Missing `put_page(page)` when `page_get_owner_and_reference(page)` returns a non-NULL system-domain `owner` with `owner->grant_table == NULL` (`dom_io` low-1 MiB pages or `dom_xen` M2P/trace pages), permanently leaking one page reference per hypercall. Duplicate of `XSA-520` (`d543746a48` / `stable-4.19` `3fce8895d9`, tracker `EXP-U24` / `EXP-U67-D02`), not applied in `r43` (`4.19.6-9`), removed on x86 in `r44` (`5642a6055c`).

### Medium defect / Low trigger under Qubes R4.3 defaults (requires `gnttab=max-ver:2`)
3. **X43-0035-03** (`xen/common/grant_table.c:3240`, `gnttab_set_version`): `gt->gt_version == op.version` is checked before `grant_write_lock(gt)` and not re-checked under the lock, allowing concurrent same-version switches to populate `gt->status[]` while remaining in v1 or to clear `shared_raw[]` while already in v2. Fixed in upstream / `r44` by commit `c0e548d920`, unpatched in `r43`, and unreachable under Qubes R4.3 defaults due to patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` (`GNTTAB_MAX_VERSION 1`).

## Scope check (`scope.tsv`)

`scope.tsv` marks `xen/common/grant_table.c` as class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"). Verified accurate overall, with three chunk-level refinements:
- `GNTTABOP_cache_flush` (`_cache_flush`, `gnttab_cache_flush`) is excluded by `hvm_grant_table_op()` (`xen/arch/x86/hvm/hypercall.c:44-58`), so HVM/PVH guests receive `-ENOSYS`; only PV64 domains (including PV Linux stubdomains `*-dm` under Qubes R4.3 defaults) reach it.
- Grant table v2 code paths are disabled under Qubes defaults by patch `1015` (`GNTTAB_MAX_VERSION 1`).
- `grant_table_warn_active_grants` is dom0-only (`domain_soft_reset` via `XEN_DOMCTL_soft_reset`).

## Model record

- Finding, source review, bug-class pass, duplicate checks, and deliverable authoring: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from session env `PI_PROVIDER=ai-gateway`, `PI_MODEL=gemini/gemini-4-neon`, `PI_REASONING_LEVEL=xhigh`, and session transcript — no refusal fallback occurred).
