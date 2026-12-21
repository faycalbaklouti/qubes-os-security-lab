# Summary — XF44-0123 (`xen/arch/x86/mm/p2m-pt.c:1-1186`, tree `r44`)

## Counts

| Metric | Count | Notes |
|---|---:|---|
| Total functions in chunk `X44-0123` | 16 | `xen/arch/x86/mm/p2m-pt.c:1-1186` (`ledger_check.py`: `OK X44-0123 rows=16`) |
| `clean` | 10 | `p2m_type_to_flags`, `write_p2m_entry`, `p2m_next_level`, `p2m_pt_set_recalc_range`, `p2m_pt_handle_deferred_changes`, `p2m_flags_to_access`, `check_entry`, `p2m_pt_change_entry_type_global`, `p2m_pt_change_entry_type_range`, `p2m_pt_init` |
| `lead` (functions in `LEDGER.tsv`) | 5 | `p2m_find_entry`, `p2m_free_entry`, `do_recalc`, `p2m_pt_set_entry`, `p2m_pt_get_entry` (grouped into **4** distinct defect leads `X44-0123-01`..`X44-0123-04` in `FINDINGS.md`, one `LEAD` per defect) |
| `unreachable` | 0 | — |
| `not-built` | 1 | `p2m_pt_audit_p2m` (`#if P2M_AUDIT`, disabled in release `xen/.config`, `built=no`) |

## Leads by Confidence

| Lead ID | Location | Defect Rating | Trigger under Qubes Defaults | Summary & Duplicate Status |
|---|---|---|---|---|
| `X44-0123-01` | `xen/arch/x86/mm/p2m-pt.c:174` (`p2m_find_entry`, `p2m_pt_set_entry`, `p2m_pt_get_entry`) | `high` | `high` | 64-bit GFN bits 59..63 are truncated to `u32` at L4 (`shift = 27`) in `p2m_find_entry()` while `p2m_pt_set_entry()` lacks a `gfn >> 36` check, bypassing `p2m_is_special()` in `p2m_add_page()`, inflating `p2m->max_mapped_pfn` so `p2m_pt_get_entry()` aliases upper-bit GFNs, and on AMD PCI-passthrough domains (`sys-net`, `sys-usb`) leaving freed domheap pages mapped for DMA in the AMD IOMMU. **Known upstream XSA-538 / CVE-2026-119787** (`366ad1900b11`): patched in `r43` (`0512-xsa538.patch`, QSB-130), **unpatched in `r44`** (`EXP-U60-02`, `EXP-U68-S1`, tracker advisory 81). |
| `X44-0123-02` | `xen/arch/x86/mm/p2m-pt.c:482` (`do_recalc`, `p2m_pt_set_entry`) | `high` | `medium` | When `do_recalc()` transitions a `p2m_ioreq_server` entry back to `p2m_ram_rw` or `p2m_ram_logdirty`, it updates the CPU NPT PTE without calling `iommu_legacy_map()` when `need_iommu_pt_sync(d)` is `true` (all AMD IOMMU domains), and `p2m_pt_set_entry()` calling `do_recalc()` at line 617 before reading `iommu_old_flags` masks the missing IOMMU mapping even against an explicit `XEN_DMOP_set_mem_type(HVMMEM_ram_rw)`. Fails closed (`IO_PAGE_FAULT` on DMA in the stubdom's own target HVM domain). **New finding** (introduced by `854a49a7486a` + incomplete revert `ee91a49a440b`; present in `r43`, `r44`, and newest upstream `xen`; no prior tracker record). |
| `X44-0123-03` | `xen/arch/x86/mm/p2m-pt.c:188` (`p2m_free_entry`, `p2m_pt_set_entry`) | `medium` | `low` | Replacing an L2/L3 intermediate P2M table with a 2 MiB / 1 GiB superpage calls `p2m_free_entry()` without invoking `p2m_entry_modify()` on the 512 L1 entries, permanently leaking `p2m->ioreq.entry_count` if any L1 entry had type `p2m_ioreq_server` and causing `-EBUSY` on future ioreq-server memory-type attachment and global log-dirty enablement for that domain. Present in `r43`, `r44`, and upstream `xen` (matches held note `H3-xen-boundary/logs/notes-08.md` / `11327-08`; same pattern in `ept_free_entry`). |
| `X44-0123-04` | `xen/arch/x86/mm/p2m-pt.c:815` (`p2m_pt_get_entry`) | `medium` | `low` | Unlocked queries (`get_gfn_query_unlocked`, e.g. `HVMOP_get_mem_type`) run `p2m_pt_get_entry()` without `p2m_lock` or `read_atomic()` on `*l4e`/`*l3e`/`*l2e`/`*l1e` and without synchronization against `p2m_teardown()` -> `hap_free()` freeing P2M page-table pages to `domheap` on a dying target domain. Disassembly of `build-r44/xen/xen-syms` (`0xffff82d0402ea360..0xffff82d0402ea8c0`, GCC 14.3.1-4.fc41 `-O2`) confirmed single-register loads elide the intra-guest multi-load race in this binary while the dying-domain teardown UAF (`XF44-0038`) remains in `r43`, `r44`, and upstream `xen`. |

## `scope.tsv` Reachability Check

Checking `scope.tsv`'s note for `xen/arch/x86/mm/p2m-pt.c` against `r44` identified three inaccuracies:
1. `p2m-pt.c` is active only for HVM and PVH domains on AMD/Hygon SVM+NPT hosts (`p2m_initialise()` at `xen/arch/x86/mm/p2m-basic.c:37-46`), never on Intel VMX (`ept_p2m_init()`) and never for a PV64 domain's own P2M (a PV64 stub domain reaches `p2m-pt.c` only when targeting its HVM qube).
2. PV `MMU hypercalls` (`do_mmu_update`, `do_mmuext_op`, `do_update_va_mapping`) do not reach `p2m-pt.c`.
3. `XENMEM_access_op` never reaches `p2m-pt.c`, even from a stub domain on its target, because `mem_access_memop()` (`xen/common/mem_access.c:47, 55`) requires `p2m_mem_access_sanity_check(d)` (`cpu_has_vmx` at `xen/arch/x86/mm/mem_access.c:468-471`) and an active dom0-configured `d->vm_event_monitor` ring.

## Models Used (from Session Transcripts)

| Step | Models (from `attempt-1/out.jsonl` and resumed `PI_SESSION_FILE`) |
|---|---|
| Sequential source-order function audit & initial `LEDGER.tsv` / `LEDGER.times` (`attempt-1`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, primary) + `ai-gateway/gemini/gemini-4-carbon` (`high`, retry fallback) |
| Full-chunk re-verification (`p2m-pt.c:1-1186`) and caller/IOMMU tracing (resumed session) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`, first 28 assistant messages) + `ai-gateway/gemini/gemini-4-carbon` (retry fallback from message 29 onward) |
| XSA/git history check, `build-r44/xen/xen-syms` disassembly check, `xenidx.py` variant search, `LEDGER.tsv` refinement, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, and `ledger_check.py` validation | `ai-gateway/gemini/gemini-4-carbon` |
