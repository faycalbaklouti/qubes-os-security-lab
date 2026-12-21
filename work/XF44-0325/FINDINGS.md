# Findings — Chunk X44-0325

Chunk: `X44-0325` | tree `r44` | `xen/arch/x86/cpu/mwait-idle.c:1-1490` (9 functions; initial class `BOOT`, 1 function `mwait_idle` moved `BOOT -> G`, 8 functions remain `BOOT`).

---

## LEAD X44-0325-01 | xen/arch/x86/cpu/mwait-idle.c:1083 | mwait_idle() runs softirqs, sti_mwait_cli(), and waking hard IRQs while cpu is excluded from RCU grace periods

**Category:** security (attacker-reachable `G`-class path; Intel `mwait_idle()` counterpart of wave leads `X44-0190-02` in `xen/common/rcupdate.c` and `X44-0259-01` in `xen/arch/x86/acpi/cpu_idle.c`).

### Path
1. Any unprivileged HVM or PVH qube, PV64 stub domain, or PCI driver domain blocking, halting, or yielding (`HLT`, `SCHEDOP_block`, `SCHEDOP_poll`, `SCHEDOP_yield`) causes the scheduler to run the idle vCPU in `idle_loop()` (`xen/arch/x86/domain.c:173,175`), invoking `pm_idle()` or `sched_guest_idle(pm_idle, cpu)` (`xen/common/sched/core.c:297-309`).
2. On Intel CPUs matched by `intel_idle_ids` (`xen/arch/x86/cpu/mwait-idle.c:1311-1362`, Nehalem through Granite Rapids), `cpuidle_presmp_init()` (`xen/arch/x86/acpi/cpu_idle.c:1706`) calls `mwait_idle_init(&cpu_nfb, false)` (`mwait-idle.c:2015-2045`), which installs `pm_idle = mwait_idle` (`mwait-idle.c:2040`).
3. Inside `mwait_idle()` (`mwait-idle.c:1042-1140`), guest `SCHEDOP_poll` (`xen/common/sched/core.c:1449` -> `vcpu_urgent_count_update()` at `core.c:237-259`) controls `sched_has_urgent_vcpu()` (`mwait-idle.c:1053`), and guest timers control `this_cpu(timer_deadline)` read by `cpuidle_current_governor->select(power)` (`xen/arch/x86/acpi/cpuidle_menu.c:171,186`, called at `mwait-idle.c:1052`), selecting a C-state `cx`.
4. At `mwait-idle.c:1083`, `mwait_idle()` calls `rcu_idle_enter(cpu)` (`xen/common/rcupdate.c:699-714`), which sets `cpu` in `rcu_ctrlblk.idle_cpumask` (`rcupdate.c:702`). When another pCPU starts an RCU grace period, `rcu_start_batch()` (`rcupdate.c:368`) computes `cpumask_andnot(&rcp->cpumask, &cpu_online_map, &rcp->idle_cpumask)`, excluding `cpu` from waiting for quiescent states.
5. While `cpu` remains set in `rcu_ctrlblk.idle_cpumask`, `mwait_idle()` executes RCU-reading softirq and hard-IRQ code across three windows before `rcu_idle_exit(cpu)` (`mwait-idle.c:1092, 1135`):
   - **Window 1 (`mwait-idle.c:1085`):** `process_pending_softirqs()` runs with local interrupts enabled, executing pending `TIMER_SOFTIRQ` handlers (including `irq_guest_eoi_timer_fn`), `HVM_DPCI_SOFTIRQ`, `TASKLET_SOFTIRQ`, and any arriving hard IRQs before `local_irq_disable()` at line `1088`.
   - **Window 2 (`mwait-idle.c:1117-1118`):** `mwait_idle_with_hints(cx->address, cx->irq_enable_early ? 0 : MWAIT_ECX_INTERRUPT_BREAK)` calls `sti_mwait_cli()` (`xen/arch/x86/acpi/cpu_idle.c:84-89, 504`, `sti; mwait; cli`) when `cx->irq_enable_early` is true (`CPUIDLE_FLAG_IRQ_ENABLE` on `skx_cstates[0]` C1 at `mwait-idle.c:566` and `icx_cstates[0]` C1 at `mwait-idle.c:588` when `X86_FEATURE_NONSTOP_TSC` is set at `mwait-idle.c:1998-2002`), enabling hard IRQs inside MWAIT while `cpu` is still in `idle_cpumask`.
   - **Window 3 (`mwait-idle.c:1091` and `mwait-idle.c:1127`):** `local_irq_enable()` runs before `rcu_idle_exit(cpu)` on both the `!cpu_is_haltable(cpu)` abort path (`1091` before `1092`) and the normal wakeup path (`1127` before `TRACE_TIME`, `lapic_timer_on()`, and `rcu_idle_exit(cpu)` at `1135`). Whenever `mwait` breaks on a pending hard interrupt with `MWAIT_ECX_INTERRUPT_BREAK` (`IF=0`), the pending interrupt latched in the LAPIC IRR is dispatched immediately upon `local_irq_enable()` (`1127`) before `rcu_idle_exit(cpu)` (`1135`) executes.
6. `do_IRQ()` (`xen/arch/x86/irq.c:1979`) invokes `irq_enter()` (`xen/arch/x86/include/asm/hardirq.h:30`), which only increments `local_irq_count` and does not exit RCU idle. Any waking passthrough PCI interrupt (such as for `sys-net` or `sys-usb`) enters `__do_IRQ_guest()` (`xen/arch/x86/irq.c:1963`), performing lockless RCU `radix_tree_lookup()` traversals of `d->arch.irq_pirq` and `d->pirq_tree` (as well as `rcu_read_lock()` in timer/scheduler code) while `cpu` is excluded from RCU grace periods. Concurrently, another pCPU running a driver-domain PV64 stub domain (`XSM_DM_PRIV` on `PHYSDEVOP_map_pirq` / `PHYSDEVOP_unmap_pirq`) can trigger `radix_tree_insert` / `radix_tree_delete` / `radix_tree_shrink` -> `call_rcu(_rcu_node_free)` (`xen/common/radix-tree.c:74`), allowing a `struct radix_tree_node` to be freed while `cpu` is traversing it.

### Relevant code (`xen/arch/x86/cpu/mwait-idle.c:1083-1095, 1117-1136`)
```c
	rcu_idle_enter(cpu);
	/* rcu_idle_enter() can raise TIMER_SOFTIRQ. Process it now. */
	process_pending_softirqs();

	/* Interrupts must be disabled for C2 and higher transitions. */
	local_irq_disable();

	if (!cpu_is_haltable(cpu)) {
		local_irq_enable();
		rcu_idle_exit(cpu);
		cpufreq_dbs_timer_resume();
		return;
	}
...
	mwait_idle_with_hints(cx->address,
			      cx->irq_enable_early ? 0 : MWAIT_ECX_INTERRUPT_BREAK);
...
	/* Now back in C0. */
	update_idle_stats(power, cx, before, after);
	local_irq_enable();

	TRACE_TIME(TRC_PM_IDLE_EXIT, cx->type, after,
		   irq_traced[0], irq_traced[1], irq_traced[2], irq_traced[3]);

	if (!(lapic_timer_reliable_states & (1 << cx->type)))
		lapic_timer_on();

	rcu_idle_exit(cpu);
```

### Preconditions (with Qubes defaults)
- `xen_cpuidle`: defaults to `-1` (auto-enabled at boot in `xen/arch/x86/setup.c`); Qubes `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` leaves cpuidle enabled.
- `opt_mwait_idle`: defaults to `true` (`mwait-idle.c:72`).
- `max_usable_cstate`, `max_allowed_cstate`, `max_csubstate`: all default to `UINT_MAX` (`xen/arch/x86/acpi/cpu_idle.c:136-138`).
- `opt_mwait_idle_acpi`: defaults to `false` (`mwait-idle.c:85`), so `mwait_idle()` is active by default on Intel CPUs matched in `intel_idle_ids` (`mwait-idle.c:1311-1362`, Nehalem through Granite Rapids). Window 2 (`sti_mwait_cli`) additionally requires Skylake-X or Icelake-X/D (`CPUIDLE_FLAG_IRQ_ENABLE`) with `X86_FEATURE_NONSTOP_TSC`; Windows 1 and 3 apply on all Intel CPUs using `mwait_idle()`.
- `CONFIG_XSM`: unset in Qubes `xen/.config` (`# CONFIG_XSM is not set`), so dummy XSM grants `XSM_DM_PRIV` to PV64 stub domains of HVM PCI driver domains (`sys-net` and `sys-usb`, default in Qubes).
- Multi-core host where a waking passthrough interrupt lands on an idle CPU concurrently with RCU-freed radix-tree shrink (`irq`/`pirq` `< 64` active while `>= 64` inserted/deleted) on another CPU.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** unfixed; `xen/arch/x86/cpu/mwait-idle.c:1083-1136` is identical to `r44` (`git log -L 1083,1136:xen/arch/x86/cpu/mwait-idle.c` last modified in `5d834933ca` only in the `#if 0` comment).
- **`xsa-history.tsv`:** `-` (no XSAs recorded for `xen/arch/x86/cpu/mwait-idle.c`).
- **Other tree (`r43`):** `xen/arch/x86/cpu/mwait-idle.c:1098-1150` has the identical vulnerable ordering.
- **Tracker (`/srv/qubes-lab/tracker/work/`):** same underlying RCU-idle exclusion defect reported in `XF44-0190` (`LEAD X44-0190-02` on `xen/common/rcupdate.c`) and `XF44-0259` (`LEAD X44-0259-01` on `xen/arch/x86/acpi/cpu_idle.c`, `acpi_processor_idle()`). This lead covers the Intel `mwait_idle()` caller site in `xen/arch/x86/cpu/mwait-idle.c`.

### Variants checked (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/cpu/mwait-idle.c:mwait_idle -k 10`:
  - `xen/arch/x86/acpi/cpu_idle.c:691-894` (`acpi_processor_idle`): same RCU-idle window bug (covered by `LEAD X44-0259-01`).
  - `xen/arch/x86/acpi/cpu_idle.c:459-512` (`mwait_idle_with_hints`): invokes `sti_mwait_cli()` on `ecx == 0` (audited in `XF44-0259`).
  - `xen/arch/x86/acpi/cpu_idle.c:896-948` (`acpi_dead_idle`): offline CPU death loop, does not call `rcu_idle_enter`.
- `xenidx.py query --tree r44 'rcu_idle_enter process_pending_softirqs local_irq_enable rcu_idle_exit' -k 10`:
  - `xen/common/rcupdate.c:699-721` (`rcu_idle_enter` / `rcu_idle_exit`): core RCU idle mask helpers (covered by `LEAD X44-0190-02`).
  - `xen/arch/arm/domain.c:46-58` (`idle_loop`, Arm only, NB in Qubes x86): same `rcu_idle_enter` -> `process_pending_softirqs` pattern.

### Ratings
- `defect: high` — breaks Xen's RCU grace-period exclusion invariant on every hard-IRQ wakeup and softirq pass in `mwait_idle()`, allowing RCU-reclaimed hypervisor heap nodes (`struct radix_tree_node`) to be freed while concurrently dereferenced in lockless IRQ handlers.
- `trigger under Qubes defaults: medium` — `mwait_idle()` and PV64 stub domains for `sys-net`/`sys-usb` are active by default on Intel Qubes systems and waking IRQs deterministically run while `idle_cpumask[cpu]` is set, but triggering a real use-after-free requires winning a tight cross-CPU race during `radix_tree_lookup_element()` and platform-dependent IRQ/pirq numbering (`< 64` active with `>= 64` inserted/deleted).

---

## LEAD X44-0325-02 | xen/arch/x86/cpu/mwait-idle.c:111 | code-note: Qubes patch 0625 writes __ro_after_init icpu and accesses freed __initdata after boot when mwait-idle-acpi=1

**Category:** `code-note` (not security — dom0-only `XSM_PRIV` hypercall and opt-in `mwait-idle-acpi=1` boot parameter; clear memory-safety defect affecting static declarations at `mwait-idle.c:82, 111, 141, 1305` in chunk `X44-0325` and their post-boot users in chunk `X44-0326`).

### Path
1. On an Intel Family 6 CPU with MWAIT that is not listed in `intel_idle_ids` (`mwait-idle.c:1311-1362`, e.g., Tiger Lake, the target case of Qubes patch `0625`), boot Xen with `mwait-idle-acpi=1` (`opt_mwait_idle_acpi = true`, `mwait-idle.c:85-86`).
2. During early boot, `cpuidle_presmp_init()` (`xen/arch/x86/acpi/cpu_idle.c:1706`) calls `mwait_idle_init(&cpu_nfb, false)` -> `mwait_idle_probe(false)` (`mwait-idle.c:1849-1854`), which returns `-ENODEV` because `x86_match_cpu(intel_idle_ids)` returns `NULL`, leaving `pm_idle_save == NULL`.
3. At the end of Xen boot, `init_done()` (`xen/arch/x86/setup.c:832-878`) unpauses dom0 (`setup.c:847`), zeroes `__init_begin..__init_end` (`setup.c:853-854`), destroys Xen's page-table mappings for `.init.text` and `.init.data` via `destroy_xen_mappings()` (`setup.c:867`), returns those pages to the xenheap via `init_xenheap_pages()` (`setup.c:868`), and remaps `__2M_rodata_start..__2M_rodata_end` (which includes `.data.ro_after_init`, `xen/arch/x86/xen.lds.S:112-121`) as `PAGE_HYPERVISOR_RO` (`setup.c:873-875`).
4. Once dom0 boots Linux and uploads ACPI Cx states for CPU 0 via `HYPERVISOR_platform_op(XENPF_set_processor_pminfo, XEN_PM_CX)`:
   - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)`) -> `set_cx_pminfo(0, ...)` (`xen/arch/x86/acpi/cpu_idle.c:1332, 1382`) calls `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2015, 2027`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1828`, inlined into `mwait_idle_init`).
   - `mwait_idle_state_table_from_acpi()` (`mwait-idle.c:1817`) writes `idle_cpu_acpi.state_table = state_table;`, where `idle_cpu_acpi` is annotated `__initdata` (`mwait-idle.c:1305`) and resides in `.init.data`, which `init_done()` already unmapped and freed.
   - `mwait_idle_probe(true)` (`mwait-idle.c:1847`) executes `icpu = idle_cpu_acpi;`, reading freed `.init.data` (`1305`) and writing to `icpu`, which is annotated `__ro_after_init` (`mwait-idle.c:111`, in `.data.ro_after_init`, mapped `PAGE_HYPERVISOR_RO`), causing an immediate hypervisor write `#PF` crash.
   - `mwait_idle_probe(true)` (`mwait-idle.c:1891`) unconditionally calls `cmdline_table_adjust()` (`mwait-idle.c:1646`, marked `__init`, inlined into `mwait_idle_init`), which immediately reads `cmdline_table_str[0]` (`mwait-idle.c:82, 1652`, `__initdata` in unmapped/freed `.init.data`). If `mwait-idle.table=...` is also set, it writes `cmdline_states` (`mwait-idle.c:141, 1660`, `__initdata`) and calls outline `__init` `get_cmdline_field()` (`mwait-idle.c:1587`, in unmapped/freed `.init.text`).

### Relevant code (`xen/arch/x86/cpu/mwait-idle.c:82-86, 111, 141, 1305-1306` in X44-0325; post-boot users at `1646-1660, 1817, 1847, 1891` in X44-0326)
```c
/* X44-0325 declarations: */
static char cmdline_table_str[MAX_CMDLINE_TABLE_LEN] __initdata;          /* :82   */
...
static struct idle_cpu __ro_after_init icpu;                              /* :111  */
...
static struct cpuidle_state cmdline_states[ACPI_PROCESSOR_MAX_POWER] __initdata; /* :141 */
...
static struct idle_cpu __initdata idle_cpu_acpi = {                       /* :1305 */
};

/* Post-boot accesses via set_cx_pminfo() -> mwait_idle_init(&cpu_nfb, true): */
idle_cpu_acpi.state_table = state_table;  /* :1817 - write to freed .init.data */
icpu = idle_cpu_acpi;                     /* :1847 - write to RO .data.ro_after_init */
cmdline_table_adjust();                   /* :1891 -> reads cmdline_table_str[0] (:1652) */
```

### Preconditions (with Qubes defaults)
- `opt_mwait_idle_acpi`: defaults to `false` (`mwait-idle.c:85`); must be explicitly enabled on the Xen command line (`mwait-idle-acpi=1`), which Qubes `CONFIG_CMDLINE` does not set by default.
- Host must have an Intel Family 6 CPU with MWAIT that is absent from `intel_idle_ids` (`mwait-idle.c:1311-1362`) and ACPI `_CST` states using FFH entry methods.
- Reachable only from dom0 (`XENPF_set_processor_pminfo` is gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254`; with `CONFIG_XSM` unset, only `is_control_domain(current->domain)` passes). No untrusted HVM/PVH qube, stub domain, or driver domain can trigger it.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** **present and unfixed** — Qubes patch `0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` (`b80d15b058`) is the latest commit on `xen/arch/x86/cpu/mwait-idle.c` and carries all four mismatched annotations (`:82`, `:111`, `:141`, `:1305`).
- **Other tree (`r43`, `4.19.6-9`, Qubes patch `0627`):** **not affected** — in `r43`, `icpu` is a mutable pointer (`static const struct idle_cpu *icpu;`, `:114`), `idle_cpu_acpi` is `__read_mostly` (`:1326`), and `cmdline_table_adjust` / `cmdline_table_str` / `cmdline_states` do not exist. The regression was introduced when Qubes rebased patch `0625` onto Xen 4.22.0 after upstream commits `b8ef1526e2` (`__ro_after_init` on `icpu`), `5d834933ca` (latching `struct idle_cpu`), and `78c159bdf6` (`cmdline_table_adjust` + `__initdata` buffers).
- **`xsa-history.tsv`:** `-` (no XSAs recorded for `xen/arch/x86/cpu/mwait-idle.c`).
- **Tracker (`/srv/qubes-lab/tracker`):** not previously reported (`XF44-0326` has not yet run).

### Ratings
- `defect: high` — deterministic hypervisor `#PF` crash (write to read-only `.data.ro_after_init` and access to unmapped/freed `.init.data`/`.init.text`) whenever `mwait-idle-acpi=1` activates on r44.
- `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`) and gated behind opt-in boot parameter `mwait-idle-acpi=1` (default `false`) on an Intel CPU without a hardcoded `intel_idle_ids` table; unreachable by any untrusted domain.
