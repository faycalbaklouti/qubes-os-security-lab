# Summary — XF44-0004 (Chunk X44-0004: `xen/arch/x86/domain.c:2441-2703`)

## Counts

- Functions reviewed: 8 (`built=yes`: 8)
- `clean`: 3 (`domain_relinquish_resources`, `vcpu_kick`, `vcpu_kick_softirq`)
- `lead`: 1 (`vcpu_mark_events_pending`)
- `unreachable`: 4 (`arch_dump_domain_info`, `arch_dump_vcpu_info`, `init_vcpu_kick_softirq`, `domain_max_paddr_bits`)
- `not-built`: 0

## Leads by confidence

1. **`X44-0004-01`** — `xen/arch/x86/domain.c:2646` (`vcpu_mark_events_pending`):
   - Summary: `vcpu_mark_events_pending` permanently sets bit 0 of Xen's global cross-domain `dummy_vcpu_info.evtchn_upcall_pending` when an unprivileged domain with `max_vcpus > 32` sends an event to an unregistered vCPU `>= 32`, causing spurious `HVMIRQ_callback_vector` interrupt livelock, `APIC_SPIV` upcall injection, suppressed upcall kicks, and a 1-bit host-persistent covert channel affecting other HVM/PVH domains with `max_vcpus > 32` whose vCPU `>= 32` runs on `dummy_vcpu_info`.
   - Ratings: `defect: high`, `trigger under Qubes defaults: low` (default Qubes qubes have `vcpus = 2`, stubdoms `1`; requires dom0 to configure `vcpus > 32` on both attacker and victim qubes).
   - `r43` parity: identical code (`xen/arch/x86/domain.c:2578-2590`); also unfixed on newest upstream Xen (`119f9b8f47`).

## Scope note and cross-references

- `scope.tsv` correctly places `xen/arch/x86/domain.c` in class `G`, but its file-level note omits `evtchn_op` and HVM interrupt delivery paths reaching `vcpu_mark_events_pending`, `vcpu_kick`, and `vcpu_kick_softirq`, while 4 functions in lines 2441-2703 are boot/dom0-only (`arch_dump_domain_info`, `arch_dump_vcpu_info`, `init_vcpu_kick_softirq`, `domain_max_paddr_bits`) and `domain_relinquish_resources` is dom0-invoked over guest-accumulated teardown state.
- The teardown-order DMA window between `domain_teardown(d)` (`gnttab_release_mappings`) and `domain_relinquish_resources(d)` (`pci_release_devices`, `iommu_free_pgtables`) originates in `xen/common/domain.c:1327-1333` (outside this chunk) and is already tracked in `/srv/qubes-lab/tracker/work/EXP-U67/finding-02/`.

## Model record (from session transcript)

- Session file: `/root/.omo/agent/sessions/--srv-lanes-XF44-0004--/2026-12-20T23-48-06-216Z_01a295da-fbc8-7936-b9ef-fa0e6c6cb324.jsonl`
- Finding, source review, caller/callee tracing, bug-class checklist, duplicate/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (`PI_REASONING_LEVEL=xhigh`; no refusal fallbacks occurred).
