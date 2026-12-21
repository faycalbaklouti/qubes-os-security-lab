# Summary — XF44-0059 (Chunk `X44-0059`)

Chunk reviewed: `xen/arch/x86/hvm/vmx/vmx.c:1476-2951` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, class `G`, 1,476 lines, 43 functions, plus `vmx_function_table` static data at lines 2845-2920).

## Function Counts

- **Total functions:** 43
- **clean:** 23
- **lead:** 1 (`vmx_load_pdptrs`)
- **unreachable:** 19 (`vmx_set_rdtsc_exiting`, `vmx_set_descriptor_access_exiting`, `vmx_get_nonreg_state`, `vmx_set_nonreg_state`, `nvmx_enqueue_n2_exceptions`, `nvmx_vmexit_event`, `vmx_set_info_guest`, `vmx_process_isr`, `vmx_enable_msr_interception`, `vmx_vcpu_update_eptp`, `vmx_vcpu_update_vmfunc_ve`, `vmx_vcpu_emulate_ve`, `vmx_get_pending_event`, `vmtrace_get_option`, `vmtrace_set_option`, `vmtrace_control`, `vmtrace_output_position`, `vmtrace_reset`, `pi_wakeup_interrupt`)
- **not-built:** 0 (all 43 functions are compiled in the Qubes `r44` build)

`ledger_check.py X44-0059 LEDGER.tsv` result: `OK X44-0059 rows=43` (exit 0).

## Leads by Confidence

1. **`X44-0059-01`** — `xen/arch/x86/hvm/vmx/vmx.c:1641` (`vmx_load_pdptrs`)
   - **Summary:** 64-bit vs 32-bit `guest_cr[3]` truncation mismatch between `hap_update_paging_modes()` (`xen/arch/x86/mm/hap/hap.c:783`) and `vmx_load_pdptrs()` (`vmx.c:1641`) triggers `p2m_pod_demand_populate()` -> `pod_lock(p2m)` under `paging_lock(d)`, hitting release-build `_check_lock_level()` `BUG()` (`mm locking order violation: 64 > 48`) and crashing the Xen host.
   - **Ratings:** `defect: high`, `trigger under Qubes defaults: medium` (directly reachable on Intel VT-x hosts from HVM qubes without PCI passthrough with `memory < maxmem`, where Qubes disables `memory-hotplug` and enables PoD by default, and from in-VM-kernel PVH qubes without `supported-feature.memory-hotplug`; same code in `r43` and upstream Xen HEAD `119f9b8f47`).

## Non-Security / Out-of-Qubes-Defaults Observations (in `CHECKLIST.md`)

- `vmx_deliver_posted_intr` (`vmx.c:2340-2346`): `cmpxchg` loop double-reads `pi_desc.control` instead of deriving `old`/`new` from `prev.control`. Under `iommu_intpost=1` (off by default in Xen 4.22 / Qubes), this races with PI context-switch/block hooks; on Qubes release builds (`CONFIG_DEBUG=n`) it can only affect the domain's own vCPU PI delivery.
- `vmx_inject_event` (`vmx.c:2108`) / `__vmx_inject_exception` (`vmx.c:2012`): unvalidated stubdom `XEN_DMOP_inject_event` fields (`dm.c:302-323`) can trip debug-only `ASSERT()`s on `CONFIG_DEBUG=y` builds; under Qubes release builds (`CONFIG_DEBUG=n`) they only cause `vmx_vmentry_failure()` -> `domain_crash()` on the stubdom's own target HVM guest.
- `vmx_set_reg` (`vmx.c:2816-2820`): `MSR_PKRS` write on `v == curr` calls `wrpkrs(val)` (which checks stale `this_cpu(pkrs)`) instead of `wrpkrs_and_cache(val)`; no host or cross-domain impact.

## `scope.tsv` Reachability Note Check

`scope.tsv` classifies `xen/arch/x86/hvm/vmx/vmx.c` as `G` ("HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default").

Verified against `vmx.c:1476-2951`:
- Class `G`, HVM/PVH reachability, and `nestedhvm` off by default are accurate.
- Additional reachability details missing from `scope.tsv`'s note for this chunk:
  - A PV64 **stub domain** also reaches this chunk for its target HVM domain via `XEN_DMOP_inject_event` (`vmx_inject_event`, `__vmx_inject_exception`), `XEN_DMOP_inject_msi` / `set_pci_intx_level` / `set_isa_irq_level` (`vmx_update_eoi_exit_bitmap`, `vmx_deliver_posted_intr`, `__vmx_deliver_posted_interrupt`), and `HVMOP_set_param(HVM_PARAM_IDENT_PT)` (`vmx_update_guest_cr`, `vmx_load_pdptrs`).
  - `vmx_handle_cd` is reachable only by **driver domains** (IOMMU enabled plus PCI/IO caps).
  - Besides `nestedhvm` and `vPMU`, **altp2m**, **vm_event/monitor**, **mem_sharing**, **vmtrace (Intel PT)**, and **VT-d posted interrupts (`iommu_intpost`)** are off by default under Qubes OS, leaving 19 of the 43 functions in this chunk unreachable by untrusted domains.

## Model Record (from session transcript)

- **Source review, caller/input tracing, 12-class bug sweep, duplicate/variant checks, and documentation (`LEDGER.tsv`, `CHECKLIST.md`, `FINDINGS.md`, `SUMMARY.md`):** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; no refusal fallbacks occurred).
- **Code/prose submission:** none (defensive source review lane only; no patches, PRs, issues, or mails generated).
