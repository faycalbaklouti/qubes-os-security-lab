# Summary: XF44-0140 (Chunk X44-0140 — `xen/common/ioreq.c:1-1452`, tree `r44`)

## Function Ledger Counts
- Total functions: 42 (`xen/common/ioreq.c:1-1452`, all `built=yes`)
- `clean`: 27
- `lead`: 13 (covering 5 distinct leads in `FINDINGS.md`)
- `unreachable`: 2 (`domain_has_ioreq_server` — Arm/RISC-V only; `is_ioreq_server_page` — `CONFIG_SHADOW_PAGING` disabled in Qubes)
- `not-built`: 0
- `ledger_check.py`: `OK X44-0140 rows=42`

## `scope.tsv` Reachability Check
`scope.tsv` correctly places `xen/common/ioreq.c` in class `G` (PV64 stubdomain targeting its paired HVM qube via `XSM_DM_PRIV`, plus HVM guest I/O emulation). Two refinements noted in `CHECKLIST.md`:
1. Stubdomains also enter this file via `HYPERVISOR_memory_op(XENMEM_acquire_resource)` -> `ioreq_server_get_frame()` (`791`), in addition to `HYPERVISOR_dm_op`.
2. Two compiled non-static functions (`domain_has_ioreq_server` and `is_ioreq_server_page`) are unreachable on Qubes x86_64.

## Leads by Confidence

### High Confidence (4)
1. **X44-0140-01** (`xen/common/ioreq.c:476`, `ioreq_server_alloc_pages` / `ioreq_server_free_mfn` / `ioreq_server_get_frame`): Calling `XENMEM_acquire_resource` after `XEN_DMOP_get_ioreq_server_info` hits `-EPERM` in `ioreq_server_alloc_mfn()`, after which `ioreq_server_alloc_pages()` unconditionally calls `ioreq_server_free_mfn(s, false)`. Because `ioreq_server_free_mfn()` never checks `gfn_eq(iorp->gfn, INVALID_GFN)`, `put_page_alloc_ref()` + `put_page_and_type()` frees a guest RAM page back to Xen while it remains mapped R/W in the target HVM's EPT/P2M and IOMMU (host escape / physical-page UAF). Unfixed in `r44`, `r43`, and `dev-qubes` HEAD. Already tracked as `EXP-U19-01` / `XEN-KITS-ioreq`.
2. **X44-0140-02** (`xen/common/ioreq.c:764`, `ioreq_server_get_info` / `ioreq_server_enable` / `ioreq_server_alloc_mfn` / `ioreq_server_get_frame`): `ioreq_server_enable()` enables a server with `s->ioreq.va == NULL`, and `ioreq_server_get_info()` calls `arch_ioreq_server_map_pages(s)` without checking `s->enabled` or calling `domain_pause(d)`.
   - **NEW (not in tracker, survives upstream `fefe9682f9`):** With 1 free `ioreq_gfn` slot and `handle_bufioreq = 1`, looping `XEN_DMOP_get_ioreq_server_info(flags=0)` on an enabled server maps `s->ioreq.va` and immediately rolls it back via `hvm_unmap_ioreq_gfn()` (`unmap_domain_page_global`, `put_page_and_type`, `s->ioreq.va = NULL`) live under running target vCPUs. This triggers a Ring 0 NULL dereference in `vcpu_ioreq_handle_completion()` -> `get_ioreq()` -> `wait_for_io()` (`ioreq.c:220, 157`, untouched by `fefe9682f9`), a double-fetch NULL dereference in `ioreq_send()`, and a write-after-`put_page_and_type` UAF; `ioreq_server_alloc_mfn()` (`294-299`) also publishes `iorp->va` before `clear_page()`.
   - Also underlies the already-tracked `#11325` legacy GFN P2M re-insertion UAF (`QubesOS/qubes-issues#11325`, still unfixed in `r44`, `r43`, and `dev-qubes`).
3. **X44-0140-03** (`xen/common/ioreq.c:1275`, `ioreq_send` / `get_ioreq` / `ioreq_server_enable` / `ioreq_server_map_mem_type`): `get_ioreq()` guards `s->ioreq.va != NULL` only with `ASSERT(p != NULL)` (compiled out in Qubes release builds). Deterministic Ring 0 NULL pointer dereference host crash via either an enabled unmapped server (`ioreq_send` / `ioreq_broadcast`) or `ioreq_server_map_mem_type()` + `XEN_DMOP_set_mem_type(..., HVMMEM_ioreq_server)` on a disabled unmapped server. Absent in `r44`, `r43`, and `dev-qubes` HEAD; overlaps tracker `11327-07` and upstream Xen staging commit `fefe9682f9` (`stable-4.22` `00e7dfe520`, not in `stable-4.19` or Qubes packages).
4. **X44-0140-04** (`xen/common/ioreq.c:598`, `ioreq_server_init`): Leaks the `get_knownalive_domain(currd)` reference on `s->emulator` when `ioreq_server_alloc_rangesets()` fails on Xen heap OOM. Present in `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`); already fixed in upstream `dev-qubes` HEAD by commit `383aa8f617fba683749450d4f716a1384e58a253` (low security impact due to OOM precondition).

### Medium Confidence (1)
5. **X44-0140-05** (`xen/common/ioreq.c:79`, `get_ioreq_server` / `ioreq_server_map_io_range` / `ioreq_server_unmap_io_range`): Missing `array_index_nospec()` on stubdomain-controlled server `id` (`d->ioreq_server.server[id]`) and range `type` (`s->range[type]`) before dependent pointer dereferences (`s->emulator`, `r->lock`). Unfixed in `r44`, `r43`, and `dev-qubes`; already tracked as `UARCH-01`.

## Model Record (from session transcript)
- Source review, caller tracing, bug-class checklist, variant search, duplicate check, ledger, and findings write-up: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; all assistant turns in transcript, no refusal fallbacks).
- No fix code, patches, or public/user-facing prose were written in this lane.
