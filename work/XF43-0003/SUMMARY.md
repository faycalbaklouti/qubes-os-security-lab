# Summary: XF43-0003 (Chunk X43-0003, `r43`, `xen/arch/x86/domain.c:2577-2637`)

## Counts

- **Functions reviewed:** 4 (all `built=yes` in `chunks/X43-0003.tsv`)
- **`clean`:** 1 (`vcpu_kick_softirq`)
- **`lead`:** 1 (`vcpu_mark_events_pending`)
- **`unreachable`:** 2 (`init_vcpu_kick_softirq`, `domain_max_paddr_bits`)
- **`not-built`:** 0

## Leads by confidence

1. **`X43-0003-01`** (`defect: high`, `trigger under Qubes defaults: low`) — `xen/arch/x86/domain.c:2580` (`vcpu_mark_events_pending`):
   - `vcpu_mark_events_pending()` calls `test_and_set_bit(0, (unsigned long *)&vcpu_info(v, evtchn_upcall_pending))` without checking `v->vcpu_info_area.map == &dummy_vcpu_info`. An unprivileged guest configured with `max_vcpus > 32` can permanently set bit 0 of the single host-global `dummy_vcpu_info.evtchn_upcall_pending` via `EVTCHNOP_bind_ipi` + `EVTCHNOP_send` on an unregistered vCPU `>= 32`, creating host-persistent cross-domain state corruption, spurious `HVMIRQ_callback_vector` livelock / `APIC_SPIV` upcall injection, and suppressed upcall kicks on other domains with unregistered vCPUs `>= 32`.
   - **Duplicate status:** Identical code in `r44` (`xen/arch/x86/domain.c:2644-2656`) and upstream `dev-qubes` HEAD (`119f9b8f47`). Already recorded in the `r44` wave as `X44-0004-01` (`tracker/work/XF44-0004/`) and cross-referenced in `XV-011/VERIFY.md` alongside `X44-0101-01` / `V-001B-04`.

## Dom0/boot-only observation (non-security under threat model)

- **`domain_max_paddr_bits()` (`xen/arch/x86/domain.c:2608-2627`, verdict `unreachable`):** Only invoked during boot, `XEN_DOMCTL_createdomain`, and `XEN_DOMCTL_set_cpu_policy` (all `XSM_PRIV` / boot-only), so no untrusted qube, stub domain, or driver domain can reach it. However, it has a clear dom0-only initialization-order bug when called from `arch_domain_create()` (`xen/arch/x86/domain.c:845-876`): `init_domain_cpu_policy()` (`:849`) and `iommu_domain_init()` (`:867`, which calls `amd_iommu_domain_init()` at `xen/drivers/passthrough/amd/pci_amd_iommu.c:373`) both invoke `domain_max_paddr_bits(d)` while `d->arch.paging.mode` is still `0`, before `hvm_domain_initialise()` (`:874`) calls `paging_enable()` (`xen/arch/x86/hvm/hvm.c:617` -> `hap.c:529`). Because `domain_max_paddr_bits()` checks `paging_mode_hap(d)`, `paging_mode_external(d)`, and `paging_mode_shadow(d)` instead of `hap_enabled(d)` / `is_hvm_domain(d)`, both early calls always receive raw host `paddr_bits` instead of `min(hap_paddr_bits, 48U)`. While `libxl__cpuid_legacy()` later re-invokes `recalculate_cpuid_policy()` via `XEN_DOMCTL_set_cpu_policy`, `amd_iommu_domain_init()` sets `hd->arch.amd.paging_mode` once and never recalculates it: on AMD hosts with `paddr_bits > 48` (e.g., 52-bit), HVM/PVH domains compute 5-level AMD IOMMU tables instead of 4-level (failing `XEN_DOMCTL_createdomain` with `-ENOMEM` if `amd_iommu_max_paging_mode == 4`, or assigning `hd->arch.amd.paging_mode = 5` if `>= 5`). Identical in `r44` (`xen/arch/x86/domain.c:877-918,2674-2693`) and upstream `dev-qubes` HEAD (`119f9b8f47`).

## Check of `scope.tsv` reachability note

- `scope.tsv` places `r43 xen/arch/x86/domain.c` in class `G` with note: `"hypercall entry and dispatch, vcpu_op, sched_op, physdev_op, xen_version, multicall, the domctl subset a stub domain may use on its target (XSM_DM_PRIV), and the guest-memory copy helpers"`.
- Class `G` is accurate for this chunk because guests reach `vcpu_mark_events_pending` and `vcpu_kick_softirq`. However, the file-level note omits the `event_channel_op` (`EVTCHNOP_send` / `EVTCHNOP_unmask`) and HVM interrupt-delivery paths that reach `vcpu_mark_events_pending` and `vcpu_kick_softirq`, while 2 of the 4 functions in lines 2577-2637 (`init_vcpu_kick_softirq` and `domain_max_paddr_bits`) are boot/dom0-only and not guest-reachable.

## Model record (from session transcript)

- **Source review, caller/callee tracing, bug-class checklist, variant/duplicate search, and internal lane documentation:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`; 100% of assistant turns in session transcript; no refusal fallbacks).
- **Submitted code / user-facing prose:** none written (source-review lane only; no patches, PRs, issues, or mails prepared).
