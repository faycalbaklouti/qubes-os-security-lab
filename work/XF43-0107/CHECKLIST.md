# Bug-Class Checklist for Chunk X43-0107

Reviewed items a through l of `XEN-FINDER.template.md` METHOD step 4 across the 4 functions moved to G-class (`vector_allocation_cpumask_flat`, `cpu_mask_to_apicid_flat`, `vector_allocation_cpumask_phys`, `cpu_mask_to_apicid_phys` in `xen/arch/x86/genapic/delivery.c`) and checked all 9 functions (including the 5 BOOT functions in `delivery.c` and `probe.c`) for memory-safety bugs.

- **a. Sizes, counts, indices (overflow, truncation, signedness, off-by-one, upper bound):**
  - `vector_allocation_cpumask_flat(int cpu)` (`delivery.c:22-25`): ignores `cpu`, returns `&cpu_online_map`. No arithmetic or indexing.
  - `cpu_mask_to_apicid_flat(const cpumask_t *cpumask)` (`delivery.c:27-30`): reads `cpumask_bits(cpumask)[0] & 0xFF`. `cpumask_t.bits` has `BITS_TO_LONGS(NR_CPUS) = 4` unsigned longs (`CONFIG_NR_CPUS=256`), so index `0` is always in bounds; `& 0xFF` yields an 8-bit flat logical APIC destination mask.
  - `vector_allocation_cpumask_phys(int cpu)` (`delivery.c:41-44`): calls `cpumask_of(cpu)` (`xen/include/xen/cpumask.h:281-287`). Sole call site `_assign_irq_vector()` (`xen/arch/x86/irq.c:618-628`) iterates `unsigned int cpu` via `for_each_cpu(cpu, mask)` (`0 <= cpu < nr_cpu_ids <= NR_CPUS`) and skips `!cpu_online(cpu)`, so `cpu` is never negative or out of bounds.
  - `cpu_mask_to_apicid_phys(const cpumask_t *cpumask)` (`delivery.c:46-50`): returns `cpu_physical_id(cpumask_any(cpumask))` = `x86_cpu_to_apicid[cpumask_any(cpumask)]` (`smpboot.c:69-70`, length `NR_CPUS = 256`). If `cpumask` were empty, `cpumask_any()` would return `nr_cpu_ids`, which would read one element past `x86_cpu_to_apicid` on a 256-CPU host. Checked every call site of `cpu_mask_to_apicid()` in `r43`:
    - `irq.c:938` (`set_desc_affinity`): rejects empty `mask & cpu_online_map` at line 916, runs `_assign_irq_vector` under `vector_lock` with IRQs disabled (all callers hold `desc->lock` with IRQs disabled or run in boot/`stop_machine`), and every `ret == 0` path leaves `mask & desc->arch.cpu_mask & cpu_online_map` non-empty (`old_cpu_mask` is scrubbed of offlined CPUs by `fixup_irqs()` at `irq.c:2637-2698`).
    - `msi.c:169` (`msi_compose_msg`): guards with `if (!cpumask_intersects(cpu_mask, &cpu_online_map)) return;` at line 165 before `cpumask_and` at line 168; every caller passing non-NULL `cpu_mask` holds `desc->lock` with IRQs disabled or runs at boot/resume, preventing concurrent `stop_machine_run` CPU offlining.
    - `hpet.c:309` (`hpet_msi_set_affinity`): non-G, invoked only via `move_masked_irq` (`irq.c:790` checks `cpumask_intersects`) or `fixup_irqs` (`irq.c:2712-2718`).
    - `io_apic.c:1107,1138`: boot `__init`, pass `TARGET_CPUS` (`&cpu_online_map`).
    - `io_apic.c:2345,2542`: boot/dom0 only, guard with `cpumask_intersects(desc->arch.cpu_mask, TARGET_CPUS)`.
    Thus `cpumask` is non-empty at every reachable call site and `x86_cpu_to_apicid[cpu]` stays in bounds.
  - BOOT functions: `init_apic_ldr_flat` (`delivery.c:12-20`) writes LAPIC MMIO registers (`APIC_DFR`, `APIC_LDR`) using `1UL << smp_processor_id()` (for `apic_default`, `<= 8` CPUs unless trusted admin boot cmdline forces `apic=default`, and performs no memory indexing). `init_apic_ldr_phys` is empty. `probe.c` iterates NULL-terminated static `apic_probe[]` with `strcmp` on NUL-terminated boot cmdline strings. No memory-safety bug.

- **b. Speculative out-of-bounds (`array_index_nospec` / `evaluate_nospec`):**
  - No function in `delivery.c` receives a raw guest index. On `EVTCHNOP_bind_vcpu`, `domain_vcpu(d, vcpu_id)` (`xen/include/xen/sched.h:1045-1051`) already applies `array_index_nospec(vcpu_id, d->max_vcpus)` before reading `v->processor`, and `irq_set_affinity()` defers execution of `set_desc_affinity()` to a later hardware interrupt (`do_IRQ()`), outside the hypercall speculation window. On `XEN_DOMCTL_bind_pt_irq`, `hvm_girq_dest_2_vcpu_id()` validates the vCPU and similarly defers via `irq_set_affinity()`. On `PHYSDEVOP_map_pirq`, `create_irq()` passes `NULL` (`TARGET_CPUS`) and `msi_compose_msg()` uses Xen's `desc->arch.cpu_mask`. No speculation gadget in this chunk.

- **c. Guest memory reads / double fetch / unchecked guest handles:**
  - None of the 9 functions access guest memory or guest handles.

- **d. Locking, RCU, vCPU/domain teardown races, use-after-free:**
  - The 4 G-class callbacks are pure read-only helpers touching only static globals (`cpu_online_map`, `cpu_bit_bitmap`, `__read_mostly x86_cpu_to_apicid`) and caller-owned cpumasks (`dest_mask` on stack or per-CPU `scratch_cpumask` with IRQs disabled). No heap allocation/free, no domain/vCPU pointers, no lock ordering issues. Callers hold `vector_lock` / `desc->lock` with IRQs disabled so `stop_machine_run` cannot offline CPUs mid-call.

- **e. Reference counts:**
  - Not applicable; none of the 9 functions acquire or release page, domain, or grant references.

- **f. Error paths leaving state half-updated:**
  - None of the 4 G-class functions mutate state or have error paths. In `probe.c`, `genapic_apic_force` writes `genapic` only on exact `strcmp` match and otherwise returns `-EINVAL` unchanged.

- **g. Hypercall continuations, preemption, unbounded work:**
  - All 4 G-class functions run in O(1) (`vector_allocation_cpumask_*`, `cpu_mask_to_apicid_flat`) or bounded O(`nr_cpu_ids` <= 256) (`cpumask_any` in `cpu_mask_to_apicid_phys`), with no guest-controlled loop bounds.

- **h. `ASSERT()`-only checks, reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`:**
  - `delivery.c` has no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`. (`cpumask_check(cpu)` inside `cpumask_of(cpu)` is `ASSERT(cpu < nr_cpu_ids)` in debug builds; release builds are protected by `for_each_cpu` + `cpu_online(cpu)` at `irq.c:618-626`.)
  - `probe.c:75` has `BUG_ON(!genapic.name)` inside `__init generic_apic_probe()`, unreachable after boot and guaranteed false because `apic_probe[]` ends with `&apic_default` (`.probe = NULL`, `.name = "default"`).

- **i. Uninitialised data copied to a guest:**
  - None of the 9 functions copy data to guests.

- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs:**
  - Internal x86-64 APIC helpers with no compat layer (`CONFIG_PV32` is off in Qubes). Reachable from PV64 stub domains and HVM/PVH driver domains through common IRQ/MSI paths using Xen-validated pCPU masks.

- **k. XSM checks:**
  - No XSM hooks in this chunk; upstream entry points enforce `xsm_map_domain_pirq(XSM_DM_PRIV, d)` (`physdev.c:108`), `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` (`arch/x86/domctl.c:542`), and `irq_access_permitted()` (`irq.c:2176`, `domctl.c:552`). (Note: on `PHYSDEVOP_map_pirq` with `index == -1`, `allocate_and_map_msi_pirq` calls `create_irq()` before `map_domain_pirq()` returns `-ENODEV`, then immediately cleans up via `destroy_irq()` at `irq.c:3055`; that ordering is in `irq.c`, outside this chunk, and does not leak.)

- **l. Chunk XSA history:**
  - `xsa-history.tsv` lists no XSAs (`-`) for either `xen/arch/x86/genapic/delivery.c` or `xen/arch/x86/genapic/probe.c`.

## Upstream Comparison (`r44` / `QubesOS/xen` `dev-qubes`)
- Upstream commits `dcbf8210f3` (`x86/APIC: Switch flat driver to use phys dst for ext ints`), `4fad52d207` (`x86/apic: remove cpu_mask_to_apicid hook`), and `76e51bc152` (`x86/apic: remove vector_allocation_cpumask hook`) deleted `vector_allocation_cpumask_flat`, `cpu_mask_to_apicid_flat`, and `vector_allocation_cpumask_phys`, and turned `cpu_mask_to_apicid_phys` into the direct function `cpu_mask_to_apicid()`.
- `probe.c` only received header and whitespace cleanup (`e58d41e9f0`); its logic is unchanged.
