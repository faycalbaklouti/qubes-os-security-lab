# Summary — XF44-0111 (Chunk `X44-0111`, `xen/arch/x86/mm.c:1-1404`, tree `r44`)

## Function Counts
- Total functions: 39
- Clean: 24
- Lead: 1
- Unreachable: 9 (`parse_mmio_relax`, `init_frametable_chunk`, `init_frametable`, `assign_io_page`, `arch_init_memory`, `page_is_offlinable`, `page_get_ram_type`, `put_data_pages`, `pae_xen_mappings_check`)
- Not built: 5 (`inc_linear_entries`, `dec_linear_entries:621-627`, `inc_linear_uses`, `dec_linear_uses:645-651` under `!CONFIG_PV_LINEAR_PT`; `print_mmio_emul_range` under `NDEBUG` / `!CONFIG_DEBUG`)

## Leads by Confidence
- **High defect / Medium Qubes-default trigger:** `X44-0111-01` (`xen/arch/x86/mm.c:1027`) — In `get_page_from_l1e()`, foreign writable `_PAGE_WC` mappings of `paging_mode_external` (HVM/PVH) pages skip `get_page_type()` (`write == false`) yet call `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` without holding a type reference, racing with the non-atomic `page->u.inuse.type_info |= PGT_validated;` in `_get_page_type()` (`xen/arch/x86/mm.c:3122`) and potentially losing `PGT_non_coherent` (skipping the XSA-402 `cache_flush()` at `mm.c:2506` on non-Self-Snoop / AMD CPUs). Reachable under Qubes defaults from PCI-passthrough PV64 stub domains (`sys-net-dm`, `sys-usb-dm`). Also present in `r43` and current upstream `QubesOS/xen` `dev-qubes`.

## `scope.tsv` Reachability Check
`scope.tsv` classifies `xen/arch/x86/mm.c` as `G`, which is accurate overall. Two details in its reachability note are inaccurate for `mm.c:1-1404`:
1. The PV pagetable helpers (`get_page_from_l{1,2,3,4}e`, `put_page_from_l{1,2,3,4}e`, `promote_l1_table`, `get_page_and_type_from_mfn`, `put_pt_page`, `set_tlbflush_timestamp`) are reached by PV64 stub domains (and PV dom0), not directly by HVM/PVH AppVMs.
2. `XENMEM_access_op` (`xen/common/mem_access.c:55`, which calls `domain_get_maximum_gpfn`) additionally requires an active `vm_event_monitor` ring, which is disabled under Qubes defaults.

## Deliverables
- `LEDGER.tsv` (39 rows, validated by `ledger_check.py`), `LEDGER.times`
- `CHECKLIST.md`
- `FINDINGS.md`
- `SUMMARY.md`
- `STATUS`

## Models Used (Per Step)
- Sequential source review (`xen/arch/x86/mm.c:1-1404`), ledger authoring, bug-class checklist, variant/duplicate search, findings writeup, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No refusal fallbacks occurred.
