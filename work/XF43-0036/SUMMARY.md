# Summary: XF43-0036 (Chunk `X43-0036`, `xen/common/grant_table.c:4066-4452`, tree `r43`)

## Counts

- Functions reviewed: 12 (`LEDGER.tsv`, validated with `ledger_check.py`: `OK X43-0036 rows=12`)
- `clean`: 5 (`grant_table_destroy`, `gnttab_get_status_frame_mfn`, `gnttab_get_shared_frame_mfn`, `gnttab_resource_max_frames`, `gnttab_map_frame_end`)
- `lead`: 2 functions (`gnttab_acquire_resource`, `gnttab_map_frame_begin`), producing 3 leads (`X43-0036-01`, `X43-0036-02`, `X43-0036-03`)
- `unreachable`: 4 (`grant_table_init_vcpu`, `gnttab_usage_print`, `gnttab_usage_print_all`, `gnttab_usage_init`)
- `not-built`: 1 (`mem_sharing_gref_to_gfn`, `# CONFIG_MEM_SHARING is not set`)

## Leads by Confidence

### High defect / Low trigger under Qubes defaults
- `X43-0036-01` (`xen/common/grant_table.c:4296`, `gnttab_acquire_resource`): returns v2 status frame MFNs without taking a `get_page()` reference across `grant_write_unlock()` (`4302`), allowing a concurrent `GNTTABOP_set_version(1)` -> `gnttab_unpopulate_status_frames()` (`1907`) to free the status page back to the buddy allocator before `acquire_resource()` calls x86 `set_foreign_p2m_entry()` (`xen/arch/x86/mm/p2m.c:1150`), which ignores `fd` and calls `page_get_owner_and_reference()` (`xen/arch/x86/include/asm/p2m.h:1054`), permitting a translated caller to map a reallocated page of another domain read-write.
  - Qubes `r43` reachability: blocked under Qubes defaults by two independent controls — Qubes patch `1015-gnttab-disable-grant-tables-v2-by-default.patch` compiles `GNTTAB_MAX_VERSION` to `1` (making `gnttab_resource_max_frames()` return `0` for status frames even if `gnttab=max-ver:2` is passed), and Qubes dom0/stub domains are untranslated PV64.
  - Tracker overlap / note: matches `r44` lead `X44-0099-02` in `work/XV-011/VERIFY.md` (which also notes upstream `XSA-540` commit `d2cb35d1b1cc`, absent from `r43`, `r44`, and `/srv/qubes-lab/repos/xen` `dev-qubes` `119f9b8f47`). This review additionally identifies that x86 `set_foreign_p2m_entry()` drops `fd` (unlike Arm's `get_page(page, fd)`) and flags the same lock-drop/no-ref pattern in `acquire_ioreq_server()` -> `ioreq_server_get_frame()` (`xen/common/ioreq.c:791-840`) as an out-of-chunk variant.

### Medium defect / High trigger under Qubes defaults
- `X43-0036-02` (`xen/common/grant_table.c:4296`, `gnttab_acquire_resource`): indexes `vaddrs[frame + i]` (`gt->shared_raw` / `gt->status`) with an unsanitized 32-bit guest-controlled `frame` after `if ( rc ) goto out;` (`4292`) without `block_speculation()` or `array_index_nospec()`, unlike `gnttab_get_status_frame_mfn()` (`4186`) and `gnttab_get_shared_frame_mfn()` (`4217`) on the same arrays. Reachable under Qubes 4.3 defaults from any PV64 stub domain (`XSM_DM_PRIV`) via `XENMEM_acquire_resource` with `id = XENMEM_resource_grant_table_id_shared`; hardware measurement is needed to determine whether the speculative load and `__virt_to_maddr()` branch yield an observable cache signal.
  - Tracker overlap: matches `r44` lead `X44-0099-01` in `work/XV-011/VERIFY.md` (`needs-lab`).

### Low defect / High trigger under Qubes defaults
- `X43-0036-03` (`xen/common/grant_table.c:4324`, `gnttab_map_frame_begin`): silently truncates 64-bit guest `unsigned long idx` (`xatp.idx` / `xatpb.idxs[]`) to 32-bit `unsigned int` when calling `gnttab_get_shared_frame_mfn()` (`4330`) or `gnttab_get_status_frame_mfn()` (`4327`, after `idx &= ~XENMAPIDX_grant_table_status` clears bits 32..63 via 32-bit `~0x80000000U`), mapping frame `(uint32_t)idx` instead of returning `-EINVAL`. Trivially reachable by any 64-bit PVH/HVM qube, but has no security impact (no out-of-bounds access, crash, leak, or cross-domain impact).

## Scope Check

- `scope.tsv` marks `xen/common/grant_table.c` as class `G` ("grant table hypercalls, mapping and copy paths, used by every qube and by its backends"). That class is accurate for this chunk (`gnttab_map_frame_begin`/`gnttab_map_frame_end`/`gnttab_get_shared_frame_mfn` are reached by every PVH/HVM qube via `XENMEM_add_to_physmap[_batch]`, and `gnttab_resource_max_frames`/`gnttab_acquire_resource` by stub domains via `XENMEM_acquire_resource`), while `grant_table_init_vcpu`, `gnttab_usage_print*`, and `gnttab_usage_init` are dom0/boot-only and `mem_sharing_gref_to_gfn` is not built.

## Model Record (from session transcript)

- Source reading, caller/lock/refcount tracing, bug-class checklist, duplicate/`r44`/variant investigation, and internal lane deliverables (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), 100% of assistant turns in session transcript (including refusal-fallback retries on the same model). No submitted code or public prose was written.
