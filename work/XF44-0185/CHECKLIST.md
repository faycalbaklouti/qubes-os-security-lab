# Checklist — X44-0185 (`xen/arch/x86/smp.c:1-452`, `xen/arch/x86/string.c:1-40`)

Tree reviewed: `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 + Qubes `main` patch queue; no Qubes patches modify either file).
Reachability note check against `scope.tsv`: `scope.tsv` labels both `xen/arch/x86/smp.c` and `xen/arch/x86/string.c` class `G`. That matches the code for the IPI/TLB-flush functions (`prepare_ICR`, `prepare_ICR2`, `apic_wait_icr_idle`, `send_IPI_shortcut`, `send_IPI_mask`, `send_IPI_self`, `send_IPI_self_legacy`, `send_IPI_mask_flat`, `send_IPI_mask_phys`, `invalidate_interrupt`, `flush_area_mask`, `new_tlbflush_clock_period`, `smp_send_event_check_mask`, `smp_send_call_function_mask`, `event_check_interrupt`, `call_function_interrupt`) and `memmove`. However, 6 functions in `xen/arch/x86/smp.c` are not reachable by untrusted domains under Qubes defaults: `__stop_this_cpu`, `stop_this_cpu`, and `smp_send_stop` are host reboot/panic-only (`machine_restart`, with `CONFIG_KEXEC` unset); `smp_send_nmi_allbutself` has its only caller in disabled `crash.c` (`CONFIG_KEXEC` unset); and `cpu_up_helper` / `cpu_down_helper` are gated behind `XSM_PRIV` (`do_platform_op` / `do_sysctl`, with `CONFIG_PV_SHIM` unset).

## a. Sizes, counts and indices from a guest
- Checked `xen/arch/x86/smp.c`:
  - `prepare_ICR()` (`smp.c:31-34`) and `prepare_ICR2()` (`smp.c:36-39`): operate on hypervisor-internal APIC shorthands, Xen-allocated interrupt vectors, and APIC IDs/masks masked against `cpu_online_map`. `SET_xAPIC_DEST_FIELD(mask)` (`apicdef.h:84`) shifts unsigned `mask` left by 24 without signed UB.
  - `send_IPI_mask_flat()` (`smp.c:171-206`): extracts word 0 of `cpumask` (`cpumask_bits(cpumask)[0]`), intersects with `cpu_online_map` and clears `1UL << smp_processor_id()`. `genapic/probe.c:27-42` switches from `apic_default` to `apic_bigsmp` whenever >8 CPUs are present, and `mpparse.c:171` refuses >8 CPUs under `apic_default`, so `smp_processor_id() < 8 < BITS_PER_LONG` and bit shifts/masks stay in range.
  - `send_IPI_mask_phys()` (`smp.c:208-243`): iterates `for_each_cpu(query_cpu, mask)` bounded by `nr_cpu_ids <= NR_CPUS` (256), indexing `x86_cpu_to_apicid[query_cpu]` only for online CPUs.
  - `cpu_up_helper()` / `cpu_down_helper()` (`smp.c:421-452`): dom0-only (`XSM_PRIV`); `cpu_up()`/`cpu_down()` validate `cpu < nr_cpu_ids` before `cpu_data[cpu]` is accessed on `ret == 0`.
- Checked `xen/arch/x86/string.c`:
  - `memmove()` (`string.c:10-30`): checks `if ( unlikely(!n) ) return dest;` at line 14 before computing `n - 1 + src` and `n - 1 + dest` at line 26, preventing size-0 underflow. All guest-reachable hypervisor callers (`vmx_add_msr` / `vmx_del_msr` in `vmcs.c:1536-1542,1614`, `__pirq_guest_unbind` in `irq.c:1778`) bound `n` to fixed internal array capacities.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/per-CPU indexing in `xen/arch/x86/smp.c` (`smp.c:72,173,177,228,259,286,343,411,431-432`) and `xen/arch/x86/string.c` (`string.c:10-30`).
- No guest-controlled integer index enters either file directly. `x86_cpu_to_apicid[query_cpu]` (`smp.c:228`) iterates hypervisor cpumasks bounded by `nr_cpu_ids`; `cpu_data[cpu]` and `per_cpu(cpu_sibling_mask, cpu)` (`smp.c:431-432`) are dom0-only; `get_cpu_maps()` / `cpu_in_hotplug_context()` use `lock_evaluate_nospec()` via `rwlock.h:291,320`.
- Leads produced: none.

## c. Guest memory read twice / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Searched `xen/arch/x86/smp.c:1-452` and `xen/arch/x86/string.c:1-40`: neither file accesses guest virtual addresses or guest handles directly.
- Verified `flush_va` passed through `flush_area_mask()` (`smp.c:262-294`) into `invalidate_interrupt()` (`smp.c:258`) -> `flush_area_local()`: for PV `MMUEXT_INVLPG_MULTI`/`MMUEXT_INVLPG_ALL`, `mm.c:3787,3802` checks `__addr_ok()` before `invlpg`/`invpcid` (which does not dereference memory); `FLUSH_CACHE_EVICT`/`FLUSH_CACHE_WRITEBACK` with `FLUSH_VA_VALID` is only passed on hypervisor mappings.
- Leads produced: none.

## d. Locking, IRQ disabling, RCU, races with vCPU/domain teardown, UAF
- Checked `send_IPI_shortcut()` (`smp.c:51-62`) and `send_IPI_mask()` (`smp.c:69-116`):
  - `send_IPI_mask()` checks `in_irq() || in_mce_handler() || in_nmi_handler()` (`smp.c:74`) before touching per-CPU `send_ipi_cpumask`, and requires `local_irq_is_enabled()` (`smp.c:95`) to acquire `get_cpu_maps()`.
  - When `cpumask_equal(scratch, &cpu_online_map)` holds (`smp.c:109`), it calls `send_IPI_shortcut(APIC_DEST_ALLBUT, vector, APIC_DEST_PHYSICAL)` with **local interrupts still enabled**.
  - Unlike `send_IPI_mask_flat()` (`smp.c:182-205`), `send_IPI_mask_phys()` (`smp.c:213-242`), `send_IPI_mask_x2apic_phys()` (`x2apic.c:90-102`), `send_IPI_mask_x2apic_cluster()` (`x2apic.c:115-138`), `self_nmi()` (`nmi.c:567-570`), and `repark_cpu()` (`cpu_idle.c:1325-1328`), `send_IPI_shortcut()` does **not** disable local IRQs (`local_irq_save/restore`) across `apic_wait_icr_idle()` (`smp.c:57`) and `apic_write(APIC_ICR, cfg)` (`smp.c:61`).
  - On xAPIC systems (`!x2apic_enabled`), an external/timer/passthrough interrupt arriving between `apic_wait_icr_idle()` and `apic_write(APIC_ICR, cfg)` whose handler sends an IPI (e.g. `do_IRQ` -> `send_guest_pirq` / `hvm_do_IRQ_dpci` -> `cpu_raise_softirq` -> `smp_send_event_check_cpu` -> `send_IPI_mask` -> `send_IPI_mask_{flat,phys}`, or `irq_move_cleanup_interrupt` -> `send_IPI_self`, or `irq_complete_move` -> `send_cleanup_vector`) writes `APIC_ICR` and returns with `APIC_ICR_BUSY` still set. The interrupted `send_IPI_shortcut()` then immediately writes `APIC_ICR` while delivery status is Pending (`APIC_ICR_BUSY == 1`), violating the xAPIC ICR protocol and risking a dropped broadcast IPI (e.g. `INVALIDATE_TLB_VECTOR` or `CALL_FUNCTION_VECTOR` hanging `flush_area_mask()`/`on_selected_cpus()` while holding `flush_lock`/`call_lock`).
  - Checked `send_IPI_mask()` x2APIC ordering as well: `send_IPI_mask_x2apic_{phys,cluster}` execute `smp_mb()` before `apic_wrmsr(APIC_ICR, ...)`, whereas `send_IPI_shortcut()` relies on `get_cpu_maps()`'s `atomic_add_return()` (`lock xadd`) plus `lock_evaluate_nospec()` (`lfence`) executed earlier in `send_IPI_mask()` (`smp.c:95`) and `apic_wrmsr()` using serializing `wrmsr` (`msr.h:54`); verified in r44 `xen-syms` disassembly that `lock xadd` precedes `wrmsr` (`0x830`) on every shorthand path.
  - Checked `send_IPI_mask()` `get_cpu_maps()`/`put_cpu_maps()` balance on all branches (`smp.c:95,101-105,114-115`): balanced on every exit path.
- Checked `flush_area_mask()` (`smp.c:262-294`) and `invalidate_interrupt()` (`smp.c:250-260`):
  - `flush_lock` serializes writes to `flush_cpumask`, `flush_va`, `flush_flags` and waits until `cpumask_empty(&flush_cpumask)`. `invalidate_interrupt()` reads `flush_flags` and `flush_va` and completes `__sync_local_execstate()`/`flush_area_local()` before atomically clearing its CPU bit in `flush_cpumask`.
  - Checked `flush_area_mask()` when `send_IPI_mask()` drops `INVALIDATE_TLB_VECTOR` due to `X44-0185-01`: `while ( !cpumask_empty(&flush_cpumask) ) cpu_relax();` spins forever holding `flush_lock`, wedging every CPU that later needs a TLB/cache flush or `sync_vcpu_execstate()`.
- Checked `smp_send_call_function_mask()` (`smp.c:316-326`): always called under `call_lock` with IRQs enabled (`common/smp.c:53-56`); runs local `smp_call_function_interrupt()` with IRQs disabled.
- Checked `new_tlbflush_clock_period()` (`smp.c:297-309`): softirq context, single updater guaranteed by `cmpxchg(&tlbflush_clock, t1, t2)` in `flushtlb.c:53`; note that the cross-file `accumulate_tlbflush()` race while `tlbflush_clock == 0` resides in `xen/include/xen/mm.h` (already tracked in `XF44-0137`).
- Checked `memmove()` (`string.c:10-30`): sets `DF=1` (`std`) before `rep movsb` and clears `DF=0` (`cld`) immediately after; verified every x86 trap, IRQ, NMI, and MCE entry in `entry.S` invokes `SAVE_ALL` (`asm_defns.h:224`), which executes `cld` before any C code runs, and `iret` restores the interrupted `RFLAGS.DF`.
- Leads produced: `X44-0185-01`.

## e. Reference counts
- Searched `xen/arch/x86/smp.c:1-452` and `xen/arch/x86/string.c:1-40`: neither file manipulates domain, page, vCPU, or grant reference counts (`get_page`/`put_page`/`get_domain`/`put_domain`/`rcu_lock_domain_by_id`).
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `send_IPI_mask()` (`smp.c:92-115`): if `get_cpu_maps()` succeeds (`cpus_locked = true`) and `!(park_offline_cpus || cpumask_equal(&cpu_online_map, &cpu_present_map))`, lines 101-106 call `put_cpu_maps()`, reset `cpus_locked = false`, and clear `scratch`.
- Checked `cpu_up_helper()` (`smp.c:421-442`, dom0-only): retries once on `-EBUSY`; if `!opt_smt` and a sibling thread came up, calls `cpu_down_helper()` and returns `-EPERM` (or logs failure if re-offlining fails).
- Checked `cpu_down_helper()` (`smp.c:444-452`, dom0-only): retries once on `-EBUSY` and returns `ret`.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Neither `xen/arch/x86/smp.c` nor `xen/arch/x86/string.c` implements hypercall continuations or guest-controlled loop counters.
- Checked busy-wait loops: `apic_wait_icr_idle()` (`smp.c:46-47`) waits on xAPIC hardware delivery status; `flush_area_mask()` (`smp.c:290-291`) waits on remote CPUs clearing `flush_cpumask` (unbounded only if an IPI is lost, see `X44-0185-01`); `smp_send_stop()` (`smp.c:390-391`) bounds AP stop wait to 10ms (dom0/panic-only).
- Leads produced: none (hang consequence of dropped IPI tracked under `X44-0185-01`).

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all assertions in `xen/arch/x86/smp.c` (none in `string.c`; no `BUG`/`BUG_ON`/`domain_crash`/`panic` in either file):
  - `smp.c:267`: `ASSERT(local_irq_is_enabled() || cpumask_subset(mask, cpumask_of(cpu)))` — checked guest-reachable remote callers of `flush_area_mask()` (`mm.c`, `grant_table.c`, `page_alloc.c`, `domain.c`, `vmx.c`, `svm.c`, `mtrr.c`, `vmcs.c`); all execute in hypercall/VM-exit/softirq context with interrupts enabled.
  - `smp.c:269`: `ASSERT(!cpumask_test_cpu(cpu, mask) || !(flags & FLUSH_VCPU_STATE))` — callers `domain.c:2183,2283` check `dirty_cpu != smp_processor_id()` before calling `flush_mask(cpumask_of(dirty_cpu), FLUSH_VCPU_STATE)`.
  - `smp.c:307`: `ASSERT(tlbflush_clock == 0)` — invariant maintained by `pre_flush()` (`flushtlb.c:49-57`) raising `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` solely on the `0xffffffff -> 0` transition.
  - `smp.c:330`: `ASSERT(!local_irq_is_enabled())` in `__stop_this_cpu()` — unreachable by guests; both callers (`stop_this_cpu` in IPI handler and `smp_send_stop` after `local_irq_disable()`) have IRQs disabled.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Neither file copies data structures to guest memory.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Neither file performs 32-bit compat translation.
- Checked PV vs HVM/PVH differences in callers:
  - Both PV64 stub domains (`do_mmuext_op` `MMUEXT_TLB_FLUSH_ALL`/`MMUEXT_FLUSH_CACHE`, `do_update_va_mapping`), PVH AppVMs (page allocation `filtered_flush_tlb_mask`, `hap.c`/`p2m.c` `guest_flush_tlb_mask`, `on_selected_cpus` in `p2m-ept.c:1265`/`hap.c:766`), and HVM driver domains (`vmx_wbinvd_intercept`, `svm_wbinvd_intercept`, `mtrr.c:808` `flush_all(FLUSH_CACHE_EVICT)`, PIRQ EOI `on_selected_cpus`, `do_IRQ` -> `send_guest_pirq`) reach `flush_area_mask()` -> `send_IPI_mask()` -> `send_IPI_shortcut()`.
  - Checked `invalidate_interrupt()` (`smp.c:255-256`): if `FLUSH_VCPU_STATE` switches a lazily retained vCPU context out via `__sync_local_execstate()`, it clears `FLUSH_TLB | FLUSH_TLB_GLOBAL | FLUSH_ROOT_PGTBL` because `__context_switch()` loads the idle page tables (`write_cr3_cr4`) and flushes non-global TLBs; no caller combines `FLUSH_VCPU_STATE` with `FLUSH_TLB_GLOBAL` or `FLUSH_ROOT_PGTBL` (`domain.c:2183,2283` pass only `FLUSH_VCPU_STATE`).
- Leads produced: none beyond `X44-0185-01`.

## k. XSM checks for stub domains and driver domains
- Neither file is a hypercall entry point itself. Checked callers of privileged helpers in `smp.c`:
  - `cpu_up_helper()` / `cpu_down_helper()`: guarded by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`) and `xsm_sysctl(XSM_PRIV, op)` (`common/sysctl.c:45`). Under Qubes defaults (`CONFIG_XSM` unset -> `dummy.h`), `XSM_PRIV` restricts both strictly to dom0 (`is_control_domain(current->domain)`).
  - `smp_send_stop()` / `__stop_this_cpu()` / `stop_this_cpu()`: reachable only via `machine_restart()` (dom0 shutdown/reboot, Xen panic, or console keyhandler).
  - `cache_flush_permitted(d)` callers of `flush_all(FLUSH_CACHE_EVICT)` (`vmx.c:3869`, `svm.c:2270`, `mtrr.c:808`, `mm.c:3825`): intentionally permitted for driver domains with passthrough hardware (`has_arch_io_resources(d)`), which makes broadcast `send_IPI_shortcut()` directly triggerable on demand by a driver domain (`sys-net`/`sys-usb`) as well as by any multi-vCPU guest whose `dirty_cpumask` spans all online pCPUs.
- Leads produced: none beyond `X44-0185-01`.

## l. Chunk XSA history
- `xsa-history.tsv` records no historical XSAs for `xen/arch/x86/smp.c` or `xen/arch/x86/string.c` (`-`).
- Checked `git log` of `xen/arch/x86/smp.c` for security/correctness fixes: commit `171c52fba5` fixed `send_IPI_mask()` using shorthand in CPU hotplug contexts, and `5500d265a2` introduced the `send_IPI_shortcut()` optimization inside `send_IPI_mask()`. Re-auditing that exact optimization site surfaced `X44-0185-01` (missing `local_irq_save/restore` in `send_IPI_shortcut()`).
- Leads produced: `X44-0185-01`.
