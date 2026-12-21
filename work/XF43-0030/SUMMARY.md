# Summary: Chunk X43-0030 (`xen/arch/x86/traps.c:1406-2311`, tree `r43`)

## Counts
- Total functions: 28
- `clean`: 16 (`spurious_page_fault`, `fixup_page_fault`, `do_page_fault`, `pci_serr_nmicont`, `nmi_hwdom_report`, `pci_serr_error`, `io_check_error`, `unknown_nmi_error`, `do_nmi`, `nmi_check_continuation`, `trigger_nmi_continuation`, `do_device_not_available`, `do_debug`, `do_entry_CP`, `activate_debugregs`, `asm_domain_crash_synchronous`)
- `lead`: 1 (`__page_fault_type`)
- `unreachable`: 10 (`do_early_page_fault`, `set_nmi_callback`, `unset_nmi_callback`, `__set_intr_gate`, `set_swint_gate`, `set_intr_gate`, `percpu_traps_init`, `init_idt_traps`, `init_ler`, `trap_init`)
- `not-built`: 1 (`check_ist_exit`, `# CONFIG_DEBUG is not set`)

## Leads by confidence
- **Defect high / Qubes-default trigger low:**
  - `X43-0030-01` (`xen/arch/x86/traps.c:1460`, `__page_fault_type`): When PV mapcache is active (`CONFIG_DEBUG=y`, or physical memory > 5 TB / `mem_hotplug`), `map_domain_page()` can invoke `flush_tlb_local()` mid-walk, advancing `this_cpu(tlbflush_time)` past a concurrently unlinked L3/L2 page table's `tlbflush_timestamp`. This causes `_get_page_type()` (`mm.c:3054`) to filter the walking CPU out via `tlbflush_filter()` and skip the `FLUSH_TLB | FLUSH_NO_ASSIST` IPI that `spurious_page_fault()` relies on, allowing another vCPU of the same PV64 domain to retype the page-table page to writable and inject an arbitrary 40-bit MFN into `__page_fault_type()` (deterministic `PFEC_reserved_bit` or unmapped directmap host panic, or arbitrary physical/MMIO read). Under default Qubes OS 4.3 (`NDEBUG` release build, <= 5 TB RAM, 1-vCPU PV64 stub domains at `libxl_dm.c:2329`), mapcache is bypassed at `domain_page.c:72,234`. Same code is present in `r44` and upstream `dev-qubes`.

## Note on `scope.tsv` reachability
`scope.tsv` classifies `xen/arch/x86/traps.c` as `G` ("PV exception, privileged-op, descriptor and callback handling; the stub domains of HVM qubes are PV64"). That class is accurate for the `#PF`, `#NM`, `#DB`, `#CP`, `activate_debugregs`, and `asm_domain_crash_synchronous` paths reached by PV64 stub domains. In addition, passed-through PCI devices in driver domains (`sys-net`, `sys-usb`) can potentially trigger PCI `SERR#` NMIs through `do_nmi` -> `pci_serr_error` -> `nmi_hwdom_report` / `trigger_nmi_continuation` / `nmi_check_continuation` / `pci_serr_nmicont` (handled safely under release default `opt_nmi="dom0"` at `traps.c:85`), and HVM/PVH domains enter `do_nmi` indirectly on hardware NMI VMEXIT (`vmx.c:4132`). The remaining 10 `unreachable` functions are boot-only `__init`, dom0/xenoprof-only, or S3/CPU-bringup paths, and `check_ist_exit` is `not-built` (`# CONFIG_DEBUG is not set`).

## Verification & Gate
- `python3 /srv/lanes/xenwave/ledger_check.py X43-0030 LEDGER.tsv`: `OK X43-0030 rows=28`
- `LEDGER.times` recorded incrementally per function in source order (`05:24:36Z` to `05:39:15Z`, 28 rows).
- Source review only; no lab tests, PoC code, or upstream posts were run or queued.

## Model record
- Source review, call-chain/XSA/variant analysis, and internal lane deliverables (`LEDGER.tsv`, `LEDGER.times`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`, `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant turns in session transcript, no refusal fallbacks).
