# Summary — Lane XF43-0042 (Chunk X43-0042)

- Chunk: `X43-0042` (`r43`, class `G`, `xen/arch/x86/mm.c:5524-6779`, 1,256 lines, 21 functions)
- Scope: defensive source audit only (no lab tests, no exploit/PoC code, no judge queue items)

## Function Counts
- Total functions: 21
- `clean`: 4 (`map_pages_to_xen`, `ioremap`, `paging_invlpg`, `get_upper_mfn_bound`)
- `lead`: 1 (`__set_fixmap`)
- `unreachable`: 15 (`populate_pt_range`, `modify_xen_mappings`, `destroy_xen_mappings`, `modify_xen_mappings_lite`, `__set_fixmap_x`, `arch_vmap_virt_end`, `ioremap_wc`, `create_perdomain_mapping`, `destroy_perdomain_mapping`, `free_perdomain_mappings`, `write_sss_token`, `memguard_guard_stack`, `memguard_unguard_stack`, `get_platform_badpages`, `write_32bit_pse_identmap`)
- `not-built`: 1 (`build_assertions`, `static __init __maybe_unused` compile-time `BUILD_BUG_ON` container added by Qubes patches 621/1018, omitted from `xen-syms`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X43-0042 LEDGER.tsv` -> `OK X43-0042 rows=21`

## Leads by Confidence
- Medium defect / low trigger under Qubes defaults (1):
  - `X43-0042-01` (`xen/arch/x86/mm.c:6311`, `__set_fixmap`): ignores `-ENOMEM` returned by `map_pages_to_xen()`. Under Qubes `CONFIG_XHCI=y`, `FIX_MSIX_IO_RESERV_BASE..END` spans `455..966`, placing 455 MSI-X fixmap slots (`idx = 512..966`) outside the single statically populated `l1_fixmap` table in `l2_fixmap` (`boot/x86_64.S:139-149`). If dynamic L1 page-table allocation fails on the first use of that L2 slot during a PV64 stub domain's `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV` -> `msix_get_fixmap` -> `set_fixmap_nocache`), `msix_capability_init()` (`msi.c:907`) immediately writes to an unmapped fixmap VA and faults in Xen ring 0. Unchanged in `r44` and upstream `dev-qubes`; duplicate of r44 finding `X44-0115-01` (`/srv/qubes-lab/tracker/work/XF44-0115/SUMMARY.md`, verified in `/srv/qubes-lab/tracker/work/XV-013/VERIFY.md`).

## `scope.tsv` Reachability Check
`scope.tsv` classifies `xen/arch/x86/mm.c` as class `G` with the note: *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*. Class `G` holds for this chunk (5 of 21 functions are reachable by untrusted domains), but the note is inaccurate for the specific paths reaching lines 5524-6779:
- `map_pages_to_xen` is reached from HVM/PVH/PV guests indirectly via `vmap`/`vunmap`/`vm_alloc` (`hvmemul_map_linear_addr`/`unmap`, `map_domain_page_global`/`unmap` in `event_fifo`/`vcpu_info`/`pirq_eoi`/`viridian`/`ioreq`/`acquire_resource`, and `alloc_vcpu_guest_context`), not via `XENMEM_access_op`.
- `__set_fixmap` is reached from a PV64 stub domain via `PHYSDEVOP_map_pirq` (`XSM_DM_PRIV`) -> `msix_get_fixmap` / `msix_put_fixmap` on its target domain's passed-through PCI device.
- `ioremap` is reached from a driver domain on its first write to a Xen-registered subpage-RO MMIO page (`subpage_mmio_map_page`, Qubes patch 301).
- `paging_invlpg` is reached from PV stub domains (`MMUEXT_INVLPG_LOCAL`, `__do_update_va_mapping`) and HVM/PVH guests (`INVLPG` intercept/emulation).
- `get_upper_mfn_bound` is reached from PV stub domains via CPUID leaf `0x40000005`.
- The remaining 15 compiled functions in this chunk (`populate_pt_range`, `modify_xen_mappings`, `destroy_xen_mappings`, `modify_xen_mappings_lite`, `__set_fixmap_x`, `arch_vmap_virt_end`, `ioremap_wc`, `create_perdomain_mapping`, `destroy_perdomain_mapping`, `free_perdomain_mappings`, `write_sss_token`, `memguard_guard_stack`, `memguard_unguard_stack`, `get_platform_badpages`, `write_32bit_pse_identmap`) are boot-only (`__init` / `init_or_livepatch` with `CONFIG_LIVEPATCH=n`), disabled by Kconfig (`CONFIG_HYPERV_GUEST=n`, `CONFIG_SHADOW_PAGING=n`), or dom0-only (`do_domctl` / `do_platform_op` / CPU hotplug).

## Model Record
- Transcript model (all steps: setup, sequential function review, bug-class checklist, duplicate/r44/variant investigation, summary): `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant messages in session transcript, no refusal fallbacks).
- No fix code or public user-facing prose was written.
