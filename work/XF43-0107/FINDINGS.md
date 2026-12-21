No leads

## Why the review and bug-class pass found no leads

Chunk `X43-0107` covers `xen/arch/x86/genapic/delivery.c:1-50` (6 functions) and `xen/arch/x86/genapic/probe.c:1-78` (3 functions) in tree `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9; no Qubes patches and no XSA history).

1. **Class check:** Four functions in `delivery.c` (`vector_allocation_cpumask_flat`, `cpu_mask_to_apicid_flat`, `vector_allocation_cpumask_phys`, `cpu_mask_to_apicid_phys`) were moved from `BOOT` to `G` because `struct genapic` dispatches them at runtime from guest/stubdom/driver-domain IRQ and MSI paths (`PHYSDEVOP_map_pirq` via `XSM_DM_PRIV`, `EVTCHNOP_bind_vcpu` on bound PIRQs, `XEN_DOMCTL_bind_pt_irq` via `XSM_DM_PRIV`, and vCPU migration; full call paths in `CLASS.md`). The remaining five functions (`init_apic_ldr_flat`, `init_apic_ldr_phys`, `generic_bigsmp_probe`, `genapic_apic_force`, `generic_apic_probe`) stay `BOOT` and are unreachable by any untrusted domain.
2. **Bug-class pass (items a–l, detailed in `CHECKLIST.md`):**
   - All four G-class callbacks are minimal, read-only queries (`&cpu_online_map`, `cpumask_bits(cpumask)[0] & 0xFF`, `cpumask_of(cpu)`, and `cpu_physical_id(cpumask_any(cpumask))`).
   - Caller invariants in `xen/arch/x86/irq.c` (`_assign_irq_vector` lines 618-628, `set_desc_affinity` lines 910-938) and `xen/arch/x86/msi.c` (`msi_compose_msg` lines 161-170), plus all non-G callers (`hpet.c:309`, `io_apic.c:1107,1138,2345,2542`), ensure `cpu` is always a valid online physical CPU `< nr_cpu_ids <= NR_CPUS` and `cpumask` is always a non-NULL, non-empty online mask under IRQs-disabled locking (preventing concurrent `stop_machine_run` CPU offlining from emptying the mask). Therefore neither `cpumask_of(cpu)` nor `x86_cpu_to_apicid[cpumask_any(cpumask)]` can read out of bounds.
   - No guest memory access, no raw guest array index (speculative OOB guarded upstream by `domain_vcpu` `array_index_nospec` at `xen/include/xen/sched.h:1048` and deferred IRQ execution), no locking/refcount/error-path defects, no reachable `BUG_ON`/`ASSERT`-only checks, and no memory-safety defects in any of the 5 BOOT functions either.
