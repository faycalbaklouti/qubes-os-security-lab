# Summary — XF43-0038 (chunk `X43-0038`, `r43`, `xen/arch/x86/mm.c:1-1408`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 38 |
| `clean` | 20 |
| `lead` | 2 |
| `unreachable` | 11 |
| `not-built` | 5 |

`ledger_check.py X43-0038 LEDGER.tsv`: `OK X43-0038 rows=38`.

## Leads by Confidence

1. **Defect: high / Trigger under Qubes defaults: medium** — `X43-0038-01` (`xen/arch/x86/mm.c:1031`, `get_page_from_l1e`)
   - On foreign writable `_PAGE_WC` mappings of `paging_mode_external` (HVM/PVH) pages, `get_page_from_l1e()` skips `get_page_type()` (`write == false`) yet calls `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` without holding a type reference on CPUs without `X86_FEATURE_XEN_SELFSNOOP` (AMD). This races with the non-atomic `page->u.inuse.type_info |= PGT_validated;` in `_get_page_type()` (`mm.c:3123`), which can silently drop `PGT_non_coherent` and skip the XSA-402 `cache_flush()` in `cleanup_page_mappings()` (`mm.c:2509`).
   - Reachable under Qubes OS 4.3 defaults from PCI-passthrough PV64 stub domains (`sys-net-dm`, `sys-usb-dm`, which receive `iomem_caps`/`ioport_caps` via `libxl_dm.c:2494` / `libxl_pci.c:1459,1469`) on AMD hosts.
   - Present identically in `r43`, `r44`, and upstream `dev-qubes` (`HEAD`). Duplicate of `X44-0111-01` (`XF44-0111`).

2. **Defect: high / Trigger under Qubes defaults: medium** — `X43-0038-02` (`xen/arch/x86/mm.c:1241`, `put_page_from_l1e`)
   - When a PV64 domain implicitly unmaps or overwrites a writable foreign/grant L1 PTE mapping another PV64 domain's page (`l1e_owner != pg_owner && !paging_mode_external(pg_owner)`), `put_page_from_l1e()` drops `PGT_writable_page` via `put_page_and_type(page)` without flushing `l1e_owner`'s TLB (`_PAGE_GNTTAB == 0` in release builds, and even in debug builds it falls through after injecting `#GP`). When `pg_owner` subsequently retypes the page (e.g. to `PGT_l1_page_table`), `_get_page_type()` (`mm.c:3051`) flushes only `pg_owner->dirty_cpumask`, leaving `l1e_owner` with a live writable TLB translation to a validated page table.
   - Triggerable under Qubes OS 4.3 defaults by two cooperating compromised PV64 stub domains (dummy XSM `xsm_grant_mapref` uses `XSM_HOOK`, sequential domids from patch `1011`).
   - Present identically in `r43`, `r44`, and upstream `dev-qubes` (`HEAD`). Same root cause as caller-site leads `X44-0094-01`, `X44-0094-02`, `X44-0112-04`, and `V-012-10` (`XV-011`/`XV-012`).

## Scope Note and Out-of-Chunk XSA Check

- `scope.tsv` class `G` for `xen/arch/x86/mm.c` is accurate. Nuances noted in `CHECKLIST.md`: `XENMEM_access_op` is blocked at `xen/common/mem_access.c:55-56` unless a `vm_event_monitor` ring is configured; `page_is_ram_type` is indirectly reachable from `sys-usb` only on `xhci-dbc` subpage RO writes with boot-registered MFNs; PCI-passthrough PV64 stub domains receive `iomem_caps`/`ioport_caps` from Qubes `libxl`, enabling `PAGE_CACHE_ATTRS` in `l1_disallow_mask()`.
- Unpatched **XSA-516 / CVE-2026-79609** (`288fb61585`): the buggy out-of-bounds directmap dereference of `VCPU_cr3` sits outside this chunk in `xen/arch/x86/x86_64/entry.S:170-186` (already recorded as `X44-0014-03` for both `r44` and `r43`), while upstream's fix adds per-domain L4 mapping in `make_cr3()` (`mm.c:520-527`). Recorded in `CHECKLIST.md` class `l` rather than duplicated as a lead on `make_cr3()`.

## Model Record

- Model used for all steps (metadata setup, line-by-line source audit of all 38 functions, bug-class sweep `a`–`l`, `xenidx.py` variant search, upstream/`r44`/tracker duplicate checks, and internal deliverable notes `LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallback was triggered. No submitted code or public prose was written.
