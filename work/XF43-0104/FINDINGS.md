# Findings — Chunk X43-0104 (`xen/arch/x86/cpu/mwait-idle.c:1-1477`, tree `r43`)

## LEAD X43-0104-01 | xen/arch/x86/cpu/mwait-idle.c:1098 | mwait_idle() runs softirqs, sti_mwait_cli(), and waking hard IRQs while cpu is excluded from RCU grace periods

- **Kind / Class:** Security lead (re-classed `BOOT -> G`).
- **Path from attacker to line:**
  1. An untrusted HVM/PVH qube, PV64 stub domain, or PCI-passthrough driver domain (`sys-net` / `sys-usb`) blocks or yields a vCPU (`HLT`, `SCHEDOP_block`, `SCHEDOP_poll`), or runs a sibling vCPU under core scheduling, causing the idle physical CPU to execute `idle_loop()` (`xen/arch/x86/domain.c:167-170`) -> `sched_guest_idle(pm_idle, cpu)` (`xen/common/sched/core.c:297-309`) or `pm_idle()`.
  2. On Intel CPUs matched by `intel_idle_ids[]` (default under Qubes OS 4.3: `xen_cpuidle=-1`, `opt_mwait_idle=true`, `max_cstate=UINT_MAX`), `mwait_idle_init()` (`xen/arch/x86/cpu/mwait-idle.c:1908`) sets `pm_idle = mwait_idle`.
  3. Inside `mwait_idle()` (`xen/arch/x86/cpu/mwait-idle.c:1058-1155`), guest-programmed timers (`this_cpu(timer_deadline)` -> `menu_select()` at `xen/arch/x86/acpi/cpuidle_menu.c:177,192`) and guest `SCHEDOP_poll` calls (`sched_urgent_count` -> `sched_has_urgent_vcpu()` at `xen/common/sched/core.c:254-258`, `mwait-idle.c:1069`) influence C-state selection `cx`.
  4. At `mwait-idle.c:1098`, `mwait_idle()` calls `rcu_idle_enter(cpu)`, setting `cpu` in `rcu_ctrlblk.idle_cpumask` (`xen/common/rcupdate.c:701`). While `cpu` remains set in `idle_cpumask`, `mwait_idle()` runs:
     - `process_pending_softirqs()` with IRQs enabled (`mwait-idle.c:1100`);
     - `local_irq_enable()` before `rcu_idle_exit(cpu)` on the early bailout path (`mwait-idle.c:1106-1107`);
     - `mwait_idle_with_hints(cx->address, 0)` -> `sti_mwait_cli()` (`mwait-idle.c:1133-1134`, `xen/arch/x86/acpi/cpu_idle.c:82-87,511`) when `cx->irq_enable_early` is true (Skylake-X `skx_cstates[0]` and Ice Lake-X/D `icx_cstates[0]` C1 with `X86_FEATURE_NONSTOP_TSC`);
     - `local_irq_enable()` before `TRACE_TIME()`, `lapic_timer_on()`, and `rcu_idle_exit(cpu)` on the normal exit path (`mwait-idle.c:1143-1150`).
- **What goes wrong (code defect):**
  `rcu_start_batch()` (`xen/common/rcupdate.c:367`) computes the CPUs that must pass through a quiescent state for a newly started RCU grace period as `cpumask_andnot(&rcp->cpumask, &cpu_online_map, &rcp->idle_cpumask)`. Neither `rcu_read_lock()` (`xen/include/xen/rcupdate.h:120-123`) nor `irq_enter()` (`xen/include/asm-generic/hardirq.h:17`) clears `cpu` from `rcu_ctrlblk.idle_cpumask`. Consequently, RCU read-side critical sections running on `cpu` inside any of the four windows above are invisible to concurrent RCU grace periods started on other CPUs, allowing `call_rcu()` destructors to free objects while `cpu` is still dereferencing them:
  ```c
  // xen/arch/x86/cpu/mwait-idle.c:1098-1151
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
  update_idle_stats(power, cx, before, after);
  local_irq_enable();

  TRACE_TIME(TRC_PM_IDLE_EXIT, cx->type, after,
             irq_traced[0], irq_traced[1], irq_traced[2], irq_traced[3]);

  if (!(lapic_timer_reliable_states & (1 << cx->type)))
      lapic_timer_on();

  rcu_idle_exit(cpu);
  ```
  Concrete RCU read-side critical sections reachable on `cpu` during these windows in `r43`:
  - `process_pending_softirqs()` -> `TIMER_SOFTIRQ` (`timer_softirq_action()` in `xen/common/timer.c:503+`) executing guest timer callbacks (`poll_timer_fn` at `xen/common/sched/core.c:2720`, `vcpu_singleshot_timer_fn` at `:2713`, `pt_timer_fn` at `xen/arch/x86/hvm/vpt.c:267`) -> `vcpu_unblock()` / `vcpu_kick()` -> `vcpu_wake()` (`xen/common/sched/core.c:963`: `rcu_read_lock(&sched_res_rculock)`, protecting `struct sched_resource` freed by `call_rcu(..., sched_res_free)` at `core.c:2768,3157`), plus `set_timer()` / `stop_timer()` -> `timer_lock_unsafe()` (`xen/common/timer.c:246`: `rcu_read_lock(&timer_cpu_read_lock)`, protecting per-CPU timer areas freed by `call_rcu(..., _free_percpu_area)` at `xen/arch/x86/percpu.c:63`).
  - Waking hard IRQs (`do_IRQ()` at `xen/arch/x86/irq.c:1961` during lines 1098-1103, 1106-1107, `sti_mwait_cli` at 1133-1134, or 1143-1150) -> `do_IRQ_guest()` (`irq.c:1906-1959`) -> `stop_timer()` / `set_timer()` (`rcu_read_lock(&timer_cpu_read_lock)`), `pirq_info()` (`radix_tree_lookup(&d->pirq_tree, ...)` where nodes and `struct pirq` are freed via `call_rcu` at `xen/common/radix-tree.c:75` and `xen/common/domain.c:2131`), and `send_guest_pirq()` -> `evtchn_port_set_pending()` -> `vcpu_wake()` (`rcu_read_lock(&sched_res_rculock)`).
- **Preconditions under Qubes OS 4.3 defaults:**
  - Host CPU is an Intel processor matched by `intel_idle_ids[]` (standard on Intel Qubes OS 4.3 laptops/desktops/servers; `opt_mwait_idle=true`, `xen_cpuidle=-1`, `max_cstate=UINT_MAX`, `CONFIG_XSM=n`).
  - Windows 1, 2, and 4 (`process_pending_softirqs()` and `local_irq_enable()` before `rcu_idle_exit()`) are active on every Intel CPU using `mwait_idle()`. Window 3 (`sti_mwait_cli()` via `CPUIDLE_FLAG_IRQ_ENABLE`) additionally requires Skylake-X (`skx_cstates[0]`) or Ice Lake-X/D (`icx_cstates[0]`) with `X86_FEATURE_NONSTOP_TSC`.
  - What could not be established from source alone: triggering an actual use-after-free (rather than merely violating the RCU invariant) requires a concurrent `call_rcu()` reclamation of the exact RCU-protected structure being accessed during the microsecond softirq/IRQ window (for example, `complete_domain_destroy` / `free_pirq_struct` during domain/dispVM teardown, `free_msixtbl_entry` on `XEN_DOMCTL_unbind_pt_irq`, or `sched_res_free` / `_free_percpu_area` during dom0 CPU hotplug or cpupool changes). Whether an unprivileged guest can trigger the reclamation side without concurrent dom0 lifecycle activity depends on whether a driver domain or stub domain can drive `pirq`/`radix_tree` or `msixtbl` teardown on the same object concurrently with waking interrupts.
- **Decisive observation for lab verification:**
  In a debug/instrumented Xen build (or live diagnostic check) on an Intel host running `mwait_idle()`, asserting `!cpumask_test_cpu(smp_processor_id(), &rcu_ctrlblk.idle_cpumask)` inside `rcu_read_lock()` fires during normal guest timer (`TIMER_SOFTIRQ` in `process_pending_softirqs()`) and waking hard-IRQ execution before `rcu_idle_exit()`.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `b80d15b058`): still present identically in `mwait_idle()` (lines ~1045-1155, unchanged across commit `5d834933ca` and current HEAD).
  - `r44` tree (`/srv/lanes/xenwave/trees/r44/xen/arch/x86/cpu/mwait-idle.c`): identical code present.
  - `xsa-history.tsv`: `-` (no historical XSA touching `xen/arch/x86/cpu/mwait-idle.c`).
  - Tracker (`/srv/qubes-lab/tracker`): same root-cause family already recorded in the `r44` wave as `LEAD X44-0190-02` (`xen/common/rcupdate.c:702`), `LEAD X44-0259-01` (`xen/arch/x86/acpi/cpu_idle.c:743`), and `LEAD X44-0325-01` (`xen/arch/x86/cpu/mwait-idle.c:1083`).
- **Variants checked (`xenidx.py similar` and `query`):**
  - `xen/arch/x86/acpi/cpu_idle.c:acpi_processor_idle` (lines 706-909, rank 3 in `similar` score `0.8579`): has the same `rcu_idle_enter()` -> `process_pending_softirqs()` and `local_irq_enable()` before `rcu_idle_exit()` ordering (lines 758-904), plus `safe_halt()` (`sti; hlt`) inside the window.
  - `xen/common/rcupdate.c:rcu_idle_enter` / `rcu_idle_exit` (lines 698-720, rank 1-2 in `query` scores `0.8381`/`0.8315`): shared RCU mechanism that excludes `idle_cpumask` without tracking IRQ/softirq/reader entry.
  - `xen/arch/arm/domain.c:do_idle` (lines 38-55): same ordering on Arm (not built on Qubes x86).
- **Ratings:**
  - `defect: high` — concrete RCU grace-period violation where active `rcu_read_lock()` critical sections (`sched_res_rculock`, `timer_cpu_read_lock`, `pirq_tree` radix tree) execute on a CPU excluded from `rcu_ctrlblk.cpumask`, creating a hypervisor use-after-free hazard.
  - `trigger under Qubes defaults: medium` — `mwait_idle()` is active by default on Intel Qubes OS 4.3 systems and guest timers/passthrough IRQs routinely execute inside the `idle_cpumask` window, but converting the invariant break into a UAF requires a tight race with concurrent `call_rcu()` reclamation (typically driven by dom0 domain teardown, stubdom/passthrough teardown, or CPU/cpupool management).

---

## LEAD X43-0104-02 | xen/arch/x86/cpu/mwait-idle.c:88 | code-note: Qubes patch 0627 writes __ro_after_init preferred_states_mask post-boot when mwait-idle-acpi=1 and preferred-cstates is set

- **Kind / Class:** `code-note` (not security; stays `BOOT` / dom0-only). Clear memory-safety bug (write to read-only `.data.ro_after_init` page causing fatal hypervisor `#PF`).
- **Path to line:**
  1. Administrator boots Qubes OS 4.3 (`r43`, Xen 4.19.6 + Qubes patch `0627-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch`) on an Intel CPU absent from `intel_idle_ids[]` (e.g., Tiger Lake) with Xen command-line parameters `mwait-idle-acpi=1` and `preferred-cstates=<value>` (either numeric such as `2`, or a state name matching the ACPI table such as `C1`).
  2. At boot, `cpuidle_presmp_init()` (`xen/arch/x86/acpi/cpu_idle.c:1716`) -> `mwait_idle_init(&cpu_nfb, false)` -> `mwait_idle_probe(false)` returns `-ENODEV` because `x86_match_cpu(intel_idle_ids)` fails.
  3. Before dom0 runs, `init_done()` (`xen/arch/x86/setup.c:774-777`) calls `modify_xen_mappings((unsigned long)&__2M_rodata_start, (unsigned long)&__2M_rodata_end, PAGE_HYPERVISOR_RO)`, which write-protects `[__ro_after_init_start, __ro_after_init_end)` containing `*(.data.ro_after_init)` (`xen/arch/x86/xen.lds.S:111-129`).
  4. After dom0 boots, dom0 invokes `HYPERVISOR_platform_op(XENPF_set_processor_pminfo, XEN_PM_CX)` for CPU 0 -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:229` `xsm_platform_op(XSM_PRIV)`, `:541`) -> `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1398`) -> `mwait_idle_init(&cpu_nfb, true)` (`xen/arch/x86/cpu/mwait-idle.c:1895`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1740-1761`).
  5. `mwait_idle_probe(true)` writes to `preferred_states_mask` at `mwait-idle.c:1742` (numeric `preferred-cstates`) or `mwait-idle.c:1758` (matching C-state name), faulting with a fatal hypervisor write `#PF` on read-only `.data.ro_after_init`.
- **What goes wrong (code defect):**
  Qubes patch `0627` removed `__initdata` from `opt_mwait_idle` (`mwait-idle.c:71`) and `preferred_states[64]` (`mwait-idle.c:89`), made `idle_cpu_acpi` `__read_mostly` (`:1326`), and removed `__init` from `mwait_idle_probe()` (`:1676`) and `mwait_idle_init()` (`:1883`) so they could be called post-boot from `set_cx_pminfo()`. However, it left `preferred_states_mask` marked `__ro_after_init` at line 88, while `mwait_idle_probe(true)` still parses `preferred_states` and writes to `preferred_states_mask` (even though `preferred_states_mask` is never used when `from_acpi == true` because `mwait_idle_state_table_update()` is skipped at line 1773):
  ```c
  // xen/arch/x86/cpu/mwait-idle.c:88-90
  static unsigned int __ro_after_init preferred_states_mask;
  static char preferred_states[64];
  string_param("preferred-cstates", preferred_states);

  // xen/arch/x86/cpu/mwait-idle.c:1740-1760 (in mwait_idle_probe(), called with from_acpi=true post-init)
  str = preferred_states;
  if (isdigit(str[0]))
      preferred_states_mask = simple_strtoul(str, &str, 0);
  else if (str[0])
  {
      ...
      for (; state->name[0]; ++state) {
          bit <<= 1;
          if (!cmdline_strcmp(str, state->name)) {
              preferred_states_mask |= bit;
              break;
          }
      }
  ```
- **Preconditions under Qubes OS 4.3 defaults:**
  - Non-default Xen command-line flags `mwait-idle-acpi=1` (`opt_mwait_idle_acpi` defaults to `false` at `mwait-idle.c:74`) AND non-empty `preferred-cstates=...` (`preferred_states` defaults to `""` at `mwait-idle.c:89`).
  - Intel CPU absent from `intel_idle_ids[]` whose ACPI `_CST` entries use `ACPI_CSTATE_EM_FFH`.
  - Dom0-only (`XENPF_set_processor_pminfo` requires `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:229`); untrusted guests cannot reach this path.
- **Decisive observation for lab verification:**
  Booting Qubes OS 4.3 (`r43`) on an unlisted Intel CPU with `mwait-idle-acpi=1 preferred-cstates=2` (or `preferred-cstates=C1`) causes a Xen hypervisor `#PF` (write to read-only address of `preferred_states_mask` inside `[__ro_after_init_start, __ro_after_init_end)`) when dom0 uploads CPU 0 ACPI Cx info via `XENPF_set_processor_pminfo`.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `b80d15b058`) & `r44`: upstream commit `217db3fe62` (`x86/mwait-idle: Remove the 'preferred_cstates' parameter`) removed `preferred_states_mask` completely in Xen 4.22 / `r44`. However, subsequent upstream commits (`5d834933ca`, `598f1aa5e8`, `78c159bdf6`) made `icpu` (`__ro_after_init`), `idle_cpu_acpi` (`__initdata`), and `cmdline_table_str` (`__initdata`) immutable/freed post-init, causing a broader post-boot fault under `r44` patch `0625`, tracked in `LEAD X44-0325-02` and `LEAD X44-0259-02`. In `r43`, `icpu` (`:113`) is writable `.bss` and `idle_cpu_acpi` (`:1326`) is `__read_mostly`, so `preferred_states_mask` (`:88`) is the `r43`-specific `__ro_after_init` write fault.
  - `xsa-history.tsv`: `-`.
- **Ratings:**
  - `defect: medium` — deterministic hypervisor `#PF` / panic writing a read-only `.data.ro_after_init` variable, but strictly a `code-note` (dom0/boot-cmdline only; no guest reachability or privilege boundary break).
  - `trigger under Qubes defaults: low` — both `opt_mwait_idle_acpi` (`false`) and `preferred-cstates` (`""`) are disabled by default in Qubes OS 4.3, and the hypercall is dom0-only (`XSM_PRIV`).
