## LEAD X44-0185-01 | xen/arch/x86/smp.c:51 | send_IPI_shortcut() writes APIC_ICR with local IRQs enabled, racing with IRQ-context xAPIC IPIs

### Path from attacker to line
- **Broadcast IPI path (non-IRQ context, IRQs enabled):**
  - Driver domain (`sys-net`/`sys-usb`, HVM with passthrough -> `cache_flush_permitted(d) == true`): executes `WBINVD` -> VM-exit -> `svm_wbinvd_intercept()` (`xen/arch/x86/hvm/svm/svm.c:2267-2271`) or `vmx_wbinvd_intercept()` when `!iommu_snoop` (`xen/arch/x86/hvm/vmx/vmx.c:3863-3872`) -> `flush_all(FLUSH_CACHE_EVICT)` (`xen/arch/x86/include/asm/flushtlb.h:157`) -> `flush_area_mask(&cpu_online_map, NULL, FLUSH_CACHE_EVICT)` (`xen/arch/x86/smp.c:262-294`) -> `send_IPI_mask(&flush_cpumask, INVALIDATE_TLB_VECTOR)` (`xen/arch/x86/smp.c:289`) -> `send_IPI_shortcut(APIC_DEST_ALLBUT, INVALIDATE_TLB_VECTOR, APIC_DEST_PHYSICAL)` (`xen/arch/x86/smp.c:110`).
  - Any PVH/HVM qube or PV64 stub domain whose `d->dirty_cpumask` equals `cpu_online_map` (or any page-table/memory/grant operation that triggers `filtered_flush_tlb_mask()` across all online CPUs, e.g., `xen/common/page_alloc.c:1147` -> `xen/include/xen/mm.h:625` -> `arch_flush_tlb_mask()` -> `flush_area_mask()` -> `send_IPI_mask()` -> `send_IPI_shortcut()` at `xen/arch/x86/smp.c:110`, or `xen/arch/x86/mm.c:3794` `MMUEXT_TLB_FLUSH_ALL` in a PV stub domain).
  - Any `on_selected_cpus()` broadcast (`xen/arch/x86/mm/p2m-ept.c:1265`, `xen/arch/x86/mm/hap/hap.c:766`) -> `smp_send_call_function_mask()` (`xen/arch/x86/smp.c:318`) -> `send_IPI_mask()` -> `send_IPI_shortcut()` (`xen/arch/x86/smp.c:110`).
- **Concurrent IRQ-context IPI on the same pCPU (interrupts `send_IPI_shortcut()` between lines 57 and 61):**
  - Any host hardware interrupt arriving on that pCPU (including passthrough device interrupts controlled/paced by a driver domain, local timer interrupts, or `IRQ_MOVE_CLEANUP_VECTOR`) -> `do_IRQ()` (`xen/arch/x86/irq.c:1979-1995`) -> e.g., `send_guest_pirq()` (`xen/arch/x86/irq.c:1969`) or `pi_wakeup_interrupt()` (`xen/arch/x86/hvm/vmx/vmx.c:2946`) -> `vcpu_unblock()`/`vcpu_kick()` -> `cpu_raise_softirq()` (`xen/common/softirq.c:112`, bypassing batching when `in_irq()`) -> `smp_send_event_check_mask()` (`xen/arch/x86/smp.c:313`) -> `send_IPI_mask()` (`xen/arch/x86/smp.c:74-83`, takes `in_irq()` branch) -> `genapic.send_IPI_mask` = `send_IPI_mask_flat()` (`xen/arch/x86/smp.c:171-206`) or `send_IPI_mask_phys()` (`xen/arch/x86/smp.c:208-243`), which writes `APIC_ICR2` and `APIC_ICR` and returns immediately without waiting for `APIC_ICR_BUSY` to clear.
  - Also `irq_move_cleanup_interrupt()` (`xen/arch/x86/irq.c:878`) -> `send_IPI_self()` -> `send_IPI_self_legacy()` -> `send_IPI_shortcut()`, or `irq_complete_move()` -> `send_cleanup_vector()` (`xen/arch/x86/irq.c:905`) -> `send_IPI_mask()`.

### What the attacker controls and what goes wrong
An untrusted domain controls the timing and rate of broadcast IPIs (via `WBINVD` in a driver domain, or multi-pCPU TLB flushes / page allocations / grant unmaps in any qube) and, in a driver domain, can also generate high-rate passthrough device interrupts.

In `xen/arch/x86/smp.c:51-62` and `69-116`:
```c
static void send_IPI_shortcut(unsigned int shortcut, int vector,
                              unsigned int dest)
{
    unsigned int cfg;

    /* Wait for idle. */
    apic_wait_icr_idle();
    /* Prepare target chip field. */
    cfg = prepare_ICR(shortcut, vector) | dest;
    /* Send the IPI. The write to APIC_ICR fires this off. */
    apic_write(APIC_ICR, cfg);
}

void send_IPI_mask(const cpumask_t *mask, int vector)
{
    ...
    if ( system_state > SYS_STATE_smp_boot &&
         !unaccounted_cpus && !disabled_cpus && !cpu_in_hotplug_context() &&
         /* NB: get_cpu_maps lock requires enabled interrupts. */
         local_irq_is_enabled() && (cpus_locked = get_cpu_maps()) &&
         (park_offline_cpus ||
          cpumask_equal(&cpu_online_map, &cpu_present_map)) )
        cpumask_or(scratch, mask, cpumask_of(smp_processor_id()));
    ...
    if ( cpumask_equal(scratch, &cpu_online_map) )
        send_IPI_shortcut(APIC_DEST_ALLBUT, vector, APIC_DEST_PHYSICAL);
    else
        alternative_vcall(genapic.send_IPI_mask, mask, vector);
```

- **Shown:** `send_IPI_mask()` explicitly requires `local_irq_is_enabled()` at `smp.c:95` to reach `send_IPI_shortcut()` at `smp.c:110`, and `send_IPI_shortcut()` never calls `local_irq_save()`/`local_irq_restore()`. In contrast, every other xAPIC ICR writer in the hypervisor (`send_IPI_mask_flat()` at `smp.c:182-205`, `send_IPI_mask_phys()` at `smp.c:213-242`, `self_nmi()` at `xen/arch/x86/nmi.c:567-570`, `repark_cpu()` at `xen/arch/x86/acpi/cpu_idle.c:1325-1328`) disables local interrupts across `apic_wait_icr_idle()` and the write to `APIC_ICR`. In the compiled r44 `xen-syms` disassembly of `send_IPI_mask`, the inlined `send_IPI_shortcut` polls MMIO `APIC_ICR` (`0xffff82cfffefb300`), exits the loop once `APIC_ICR_BUSY` (`0x1000`) is clear, and then executes `mov %eax, 0xffff82cfffefb300` with `IF=1`.
- **Shown:** If a maskable interrupt arrives on that pCPU between `apic_wait_icr_idle()` (`smp.c:57`) and `apic_write(APIC_ICR, cfg)` (`smp.c:61`) and its handler sends an xAPIC IPI (via `send_IPI_mask_flat()`, `send_IPI_mask_phys()`, or `send_IPI_self_legacy()`), that handler writes `APIC_ICR` and returns immediately while delivery is still pending (`APIC_ICR_BUSY == 1`). On `iret`, `send_IPI_shortcut()` immediately overwrites `APIC_ICR` without re-checking `APIC_ICR_BUSY`.
- **Inferred (hardware/architecture dependent):** Under the xAPIC specification (Intel SDM Vol. 3 / AMD APM Vol. 2), software must not write the low 32 bits of ICR while Delivery Status (`APIC_ICR_BUSY`) is 1; violating this on xAPIC hardware or emulated APICs can corrupt or drop the in-flight or newly written IPI. If an `INVALIDATE_TLB_VECTOR` broadcast from `flush_area_mask()` (`smp.c:289`) or a `CALL_FUNCTION_VECTOR` broadcast from `on_selected_cpus()` (`xen/common/smp.c:67`) is dropped for even one online pCPU, the sender spins indefinitely in `while ( !cpumask_empty(&flush_cpumask) ) cpu_relax();` (`smp.c:290-291`, holding global `flush_lock`) or `while ( !cpumask_empty(&call_data.selected) ) cpu_relax();` (`xen/common/smp.c:69-70`, holding global `call_lock`), hanging the entire host. If an `EVENT_CHECK_VECTOR` IPI is dropped, a remote CPU wakeup/softirq is lost or delayed.

Note on `send_IPI_self_legacy()`: its current guest-reachable callers (`irq_move_cleanup_interrupt`, `trigger_nmi_continuation`, `nmi_exit_to_guest`) already execute with IRQs disabled (`do_IRQ` / NMI context); only `do_mca` (`XEN_MC_INJECT_TYPE_CMCI`, dom0-only) calls `send_IPI_self()` with IRQs enabled. Adding `local_irq_save/restore` inside `send_IPI_shortcut()` (only when `!x2apic_enabled`, or unconditionally as in `send_IPI_mask_flat`/`send_IPI_mask_phys`) covers both callers cleanly.

### Preconditions under Qubes defaults
- **APIC mode (`!x2apic_enabled`):** Required for the `APIC_ICR_BUSY` race to occur, because in x2APIC mode (`x2apic_enabled == true`), `apic_wait_icr_idle()` returns immediately (`smp.c:43-44`) and x2APIC MSR `0x830` writes do not have a Delivery Status busy bit.
- **Shorthand eligibility in `send_IPI_mask()` (`smp.c:92-97`):**
  - `system_state > SYS_STATE_smp_boot`, `!unaccounted_cpus`, `!disabled_cpus`, `!cpu_in_hotplug_context()`, `local_irq_is_enabled()`, `get_cpu_maps()` succeeds.
  - `park_offline_cpus || cpumask_equal(&cpu_online_map, &cpu_present_map)`: Qubes installs `smt=off` (`qubes-vmm-xen/xen.spec.in:769-779`), which offlines SMT sibling threads at boot (`xen/arch/x86/setup.c:2153-2163`). On Intel hosts, `park_offline_cpus = opt_mce` (`xen/arch/x86/cpu/common.c:435-436`, default `true`), so `park_offline_cpus` is `true` and the shorthand path **is active** even with `smt=off`. On AMD/Hygon hosts in r44 (Xen 4.22.0), `park_offline_cpus` is `false` when SMT siblings are offlined by `smt=off`, so `cpumask_equal(&cpu_online_map, &cpu_present_map)` is `false` on SMT-capable AMD CPUs unless SMT is enabled or non-SMT hardware is used (note: upstream commit `b0597289eb` in Xen 4.23-unstable later made offline CPU parking unconditional on AMD too, making the shorthand path active on all AMD systems as well).
- **What could not be established from source alone:** Whether a given physical xAPIC silicon implementation drops an IPI, corrupts it, stalls, or buffers/serializes a back-to-back MMIO write to `APIC_ICR` while `APIC_ICR_BUSY == 1` (behavior is microarchitecture-dependent when software violates the Delivery Status == 0 requirement).

### Decisive observation for a lab test
Boot Xen in xAPIC mode (`x2apic=0` on x2APIC hardware, or on an xAPIC-only/ACPI-DMAR-opt-out machine) with >=2 online CPUs (`park_offline_cpus=1` or all present CPUs online, `!unaccounted_cpus`, `!disabled_cpus`). Instrument `send_IPI_shortcut()` in Xen (without modifying control flow) to check whether an IRQ occurred between `apic_wait_icr_idle()` and `apic_write(APIC_ICR, cfg)` (e.g., recording `this_cpu(irq_count)` before line 57 and checking `apic_read(APIC_ICR) & APIC_ICR_BUSY` right before line 61) while a multi-vCPU guest runs heavy TLB/cache flush traffic concurrently with high-rate IRQ delivery (e.g., passthrough/timer/event-channel interrupts targeting another pCPU). The decisive observation is a non-zero hit count where `APIC_ICR_BUSY` is observed set immediately before `apic_write(APIC_ICR, cfg)` (proving the race window is hit live), and on affected xAPIC hardware/emulation, a lost `INVALIDATE_TLB_VECTOR` IPI causing a hard hang / watchdog panic inside `flush_area_mask()` (`smp.c:290`) holding `flush_lock`.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, 4.23-unstable):** `git log -L 50,120:xen/arch/x86/smp.c` shows the last commit touching `send_IPI_mask()` is `b0597289eb` ("x86: always park offline CPUs", 2026-09-21), which actually *broadens* shorthand reachability (removes the `park_offline_cpus` check so AMD with `smt=off` now hits it too). `send_IPI_shortcut()` at `xen/arch/x86/smp.c:51-62` still has no `local_irq_save()`/`local_irq_restore()`. Not fixed upstream.
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/smp.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `send_IPI_shortcut` and `send_IPI_mask` returned zero findings or advisories covering this race.

### Comparison with r43
`diff -u trees/r43/xen/arch/x86/smp.c trees/r44/xen/arch/x86/smp.c` shows `send_IPI_shortcut()` and `send_IPI_mask()` are byte-for-byte identical in r43 (Xen 4.19.6) and r44 (Xen 4.22.0). Both trees are affected identically.

### Variants
Ran `xenidx.py similar r44:xen/arch/x86/smp.c:send_IPI_shortcut -k 15` and `xenidx.py query --tree r44 "write APIC ICR register after apic_wait_icr_idle without disabling local interrupts" -k 15`, plus direct `grep` for all `apic_write(APIC_ICR`, `apic_icr_write(`, `apic_wrmsr(APIC_ICR`, and `apic_mem_write(APIC_ICR` call sites across `xen/arch/x86/`:
- `send_IPI_mask_flat()` (`xen/arch/x86/smp.c:171-206`): wraps `apic_wait_icr_idle()` + `APIC_ICR2`/`APIC_ICR` writes in `local_irq_save(flags)`/`local_irq_restore(flags)` — safe.
- `send_IPI_mask_phys()` (`xen/arch/x86/smp.c:208-243`): wraps loop in `local_irq_save(flags)`/`local_irq_restore(flags)` — safe.
- `send_IPI_mask_x2apic_phys()` / `send_IPI_mask_x2apic_cluster()` (`xen/arch/x86/genapic/x2apic.c:71-139`): x2APIC only and both wrap in `local_irq_save(flags)`/`local_irq_restore(flags)` — safe.
- `send_IPI_self_x2apic()` (`xen/arch/x86/genapic/x2apic.c:66-69`): single x2APIC `APIC_SELF_IPI` MSR write — safe.
- `self_nmi()` (`xen/arch/x86/nmi.c:563-571`): wraps `apic_wait_icr_idle()` + `apic_icr_write()` in `local_irq_save(flags)`/`local_irq_restore(flags)` — safe.
- `repark_cpu()` (`xen/arch/x86/acpi/cpu_idle.c:1313-1330`): wraps `apic_wait_icr_idle()` + `apic_icr_write()` in `local_irq_save(flags)`/`local_irq_restore(flags)` — safe.
- `wakeup_secondary_cpu()` (`xen/arch/x86/smpboot.c:420-530`): boot/dom0 CPU hotplug only (`cpu_hotplug_begin`), not guest-reachable, and does not check `apic_wait_icr_idle()` before `apic_icr_write()` at line 455 (outside this chunk and dom0/boot-only).
- `crash.c:108-112`: disabled (`CONFIG_KEXEC` unset) and runs in NMI/crash context with IRQs disabled.
- `vlapic_ipi()` / `vlapic_apicv_write()` / `viridian.c:send_ipi`: virtual APIC emulation, not physical LAPIC ICR.

### Optional features / Qubes defaults
- **`x2apic` (`opt_x2apic`):** Xen default is `opt_x2apic = true` (`xen/arch/x86/apic.c:82`); Qubes does not override it in `qubes-vmm-xen/xen.spec.in` or `qubes-core-admin-linux`. On x2APIC-capable hardware with working interrupt remapping (typical modern Intel VT-d / AMD-Vi Qubes hosts), `x2apic_enabled` is `true` and the xAPIC `APIC_ICR_BUSY` race does not apply. However, Xen stays in xAPIC mode (`x2apic_enabled == false`) whenever the CPU lacks x2APIC, firmware sets `ACPI_DMAR_X2APIC_OPT_OUT` (`xen/arch/x86/apic.c:830-836`, common on some laptop/desktop firmwares), or the user boots with `x2apic=0`. Guests cannot change `x2apic_enabled`.
- **`smt=off` (`opt_smt`):** Qubes default is `smt=off` (`qubes-vmm-xen/xen.spec.in:769-779`). On Intel systems, `park_offline_cpus = opt_mce` (`true` by default, `xen/arch/x86/cpu/common.c:435-436`, `xen/arch/x86/cpu/mcheck/mce.c:33`), so `send_IPI_mask()` still enters `send_IPI_shortcut()` under Qubes defaults. On AMD systems with SMT in r44 (Xen 4.22.0), `park_offline_cpus` is `false`, preventing shorthand use under `smt=off` (until Xen 4.23 commit `b0597289eb`). Guests cannot change `opt_smt` or `park_offline_cpus`.
- **`iommu_snoop` / `cache_flush_permitted`:** Driver domains (`sys-net`, `sys-usb`) have PCI passthrough (`has_arch_io_resources(d) == true`) under Qubes defaults; `vmx_wbinvd_intercept()` requires `!iommu_snoop`, whereas `svm_wbinvd_intercept()` and non-driver-domain multi-pCPU TLB flushes (`filtered_flush_tlb_mask()` / `MMUEXT_TLB_FLUSH_ALL`) do not depend on `iommu_snoop`.

### Ratings
- `defect: high` — `send_IPI_shortcut()` clearly omits `local_irq_save()`/`local_irq_restore()` around `apic_wait_icr_idle()` + `apic_write(APIC_ICR, cfg)`, even though `send_IPI_mask()` explicitly gates entry on `local_irq_is_enabled()`, violating the xAPIC ICR serialization rule that every other xAPIC IPI sender in Xen enforces.
- `trigger under Qubes defaults: low` — most modern Qubes OS hosts run with `x2apic_enabled == true` (where `APIC_ICR_BUSY` does not exist), limiting exposure to hosts running in xAPIC mode (no x2APIC, `ACPI_DMAR_X2APIC_OPT_OUT`, or `x2apic=0`), and turning the narrow interrupt window into a dropped IPI / host hang depends on specific xAPIC hardware behavior under concurrent ICR writes.
