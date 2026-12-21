# Bug-Class Checklist — X44-0325

Chunk: `X44-0325` | tree `r44` | `xen/arch/x86/cpu/mwait-idle.c:1-1490` (9 functions; `mwait_idle` re-classed `BOOT -> G`; 8 functions remain `BOOT`).

Applied items `a` to `l` of `XEN-FINDER.template.md` METHOD step 4 to `mwait_idle()` (re-classed `G`) and checked all static declarations/tables in `1-1490` and the 8 `BOOT` functions for clear memory-safety bugs.

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bound):**
  - Checked `mwait_idle()` (`1042-1140`): `next_state = cpuidle_current_governor->select(power)` (`menu_select` returns `int` in `[1, max(1, power->count - 1)]`, where `power->count <= ACPI_PROCESSOR_MAX_POWER = 12`). Loop `do { cx = &power->states[next_state]; } while (... && --next_state);` (`1056-1061`) stays within `[1, 11]` and stops before `0` (no underflow or OOB). Even if `power->count == 1`, `states[1]` is an in-bounds entry pre-populated by `cpuidle_init_cpu()` (`cpu_idle.c:990-992`).
  - Checked shift `1 << cx->type` (`1109, 1132`): `cx->type = MWAIT_HINT2CSTATE(hint) + 1 = ((hint >> 4) & 0xfU) + 1`, range `1..16` (`< 31`, no shift UB).
  - Checked `BOOT` functions: `irtl_2_usec` (`1404`) masks `(irtl >> 10) & 0x7` into 8-element `irtl_ns_units[]` and computes `(irtl & 0x3FF) * ns / 1000` in 64-bit (`<= 34,326,183`, fits in `unsigned int`); `bxt_idle_state_table_update` (`1414-1453`) updates in-bounds `bxt_cstates[2..6]` (size 8); `sklh_idle_state_table_update` (`1461-1490`) uses unsigned `MWAIT_CSTATE_MASK << 28` (`0xfU << 28`, no signed shift UB) and updates in-bounds `skl_cstates[5..6]` (size 9); `c1e_promotion_disable` (`1171`) uses `~0x2` (signed `int` `-3`, sign-extending to `0xfffffffffffffffdULL` for `u64`, clearing only bit 1).
  - Result: clean.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked `processor_powers[cpu]` (`1045`, `cpu = smp_processor_id()`, host pCPU ID) and `power->states[next_state]` (`1057`, `next_state` chosen by `menu_select()` from `this_cpu(timer_deadline)` and `this_cpu(irq_count)` rather than a raw guest index; `mwait_idle()` returns no data to any guest, matching `acpi_processor_idle()`).
  - Result: clean.

- **c. Guest memory double fetch / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`:**
  - Checked entire chunk `mwait-idle.c:1-1490`: no guest pointers or guest handles are accessed.
  - Result: clean (N/A).

- **d. Locking, RCU, races with vCPU/domain teardown, use after free:**
  - Checked `mwait_idle()` (`1083-1135`): **FOUND `LEAD X44-0325-01`** (`mwait-idle.c:1083`). `rcu_idle_enter(cpu)` sets `cpu` in `rcu_ctrlblk.idle_cpumask`, excluding `cpu` from RCU grace periods, while `process_pending_softirqs()` (`1085`), `sti_mwait_cli()` (`1117-1118` -> `cpu_idle.c:504` on Xeon `CPUIDLE_FLAG_IRQ_ENABLE` C1), and waking hard IRQs immediately after `local_irq_enable()` (`1091, 1127`) execute lockless RCU `radix_tree_lookup()` traversals (`__do_IRQ_guest`) and `rcu_read_lock()` critical sections before `rcu_idle_exit(cpu)` (`1092, 1135`).
  - Checked static data lifetime annotations in `1-1490`: **FOUND `LEAD X44-0325-02` (`code-note`)** (`mwait-idle.c:111`, plus `:82, :141, :1305`). Qubes patch `0625` invokes `mwait_idle_init(&cpu_nfb, true)` -> `mwait_idle_probe(true)` after `init_done()` (`setup.c:867-875`), writing read-only `__ro_after_init` `icpu` (`:111`), reading/writing unmapped/freed `__initdata` `idle_cpu_acpi` (`:1305`), `cmdline_table_str` (`:82`), and `cmdline_states` (`:141`), and calling freed `.init.text` `get_cmdline_field()` (`:1587`).
  - Checked `lapic_timer_off()` (`1110`) / `lapic_timer_on()` (`1133`): `hpet_broadcast_exit()` (`hpet.c:766`) and `pit_broadcast_exit()` (`time.c:2728`) are designed to run with IRQs enabled (matching `acpi_processor_idle` at `cpu_idle.c:871-873`), and `cx` / `lapic_timer_reliable_states` cannot change between `1109` and `1132`.

- **e. Reference counts:**
  - Checked entire chunk `1-1490`: no domain, page, or grant reference counts are acquired or released.
  - Result: clean (N/A).

- **f. Error paths leaving state half-updated:**
  - Checked `mwait_idle()` early returns (`1078` before `cpufreq_dbs_timer_suspend`/`rcu_idle_enter`; `1090-1095` unwinds `local_irq_enable`, `rcu_idle_exit`, `cpufreq_dbs_timer_resume`) and normal exit (`1127-1139` restores IRQs, `lapic_timer_on`, `rcu_idle_exit`, `cpufreq_dbs_timer_resume`, `reflect`).
  - Result: clean (aside from `local_irq_enable` / `rcu_idle_exit` ordering recorded in `LEAD X44-0325-01`).

- **g. Hypercall continuations and preemption:**
  - Not a hypercall handler; the `do ... while` state-selection loop (`1056-1061`) executes at most `ACPI_PROCESSOR_MAX_POWER - 1 = 11` iterations.
  - Result: clean.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` reachable by guests:**
  - No `ASSERT`/`BUG`/`panic` directly in `mwait-idle.c:1-1490`.
  - Verified callee assertions in `mwait_idle()`: `rcu_idle_enter`/`rcu_idle_exit` are strictly paired; `process_pending_softirqs()` runs with IRQs enabled outside IRQ context (`1085`); `update_last_cx_stat()` (`1115`) and `mwait_idle_with_hints()` (`1117`) run under `local_irq_disable()` (`1088..1127`). On the `!cx` branch (`1067-1079`), `pm_idle_save` is always non-NULL (`default_idle` saved in `mwait_idle_init:2039`), so the unreachable `else` branch never executes.
  - Result: clean.

- **i. Uninitialised data copied to a guest:**
  - No data is copied to any guest in `mwait-idle.c:1-1490`. (`update_last_cx_stat`/`update_idle_stats` data is exposed only to dom0 via `XEN_SYSCTL_pm_op` -> `pmstat_get_cx_stat`, gated by `XSM_PRIV`.)
  - Result: clean (N/A).

- **j. 32-bit compat; PV/HVM/PVH differences; other vCPUs / SMT siblings:**
  - Checked `sched_guest_idle(pm_idle, cpu)` (`domain.c:173`, `sched/core.c:297`) under core scheduling: increments `sched_urgent_count` so `mwait_idle()` caps `max_state` at `ACPI_STATE_C1`; note `CPUIDLE_FLAG_IRQ_ENABLE` is on C1 (`skx_cstates[0]`, `icx_cstates[0]`), so `sti_mwait_cli()` still executes on C1.
  - Checked SMT speculative-execution mitigations: `mwait_idle_with_hints()` runs `__spec_ctrl_enter_idle_verw()` before `monitor()` and `__spec_ctrl_enter_idle()` / `spec_ctrl_exit_idle()` around `mwait`/`sti_mwait_cli()`; `default_idle()` brackets `safe_halt()` with `spec_ctrl_enter_idle()`/`spec_ctrl_exit_idle()`. `CPUIDLE_FLAG_IBRS` (`138`) sets `cx->ibrs_disable` (`2004`) which is unused because Xen clears `MSR_SPEC_CTRL` uniformly via `X86_FEATURE_SC_MSR_IDLE` in `__spec_ctrl_enter_idle()` (`spec_ctrl.h:145`).
  - Result: clean.

- **k. XSM:**
  - `mwait_idle()` is a scheduler idle callback (not a hypercall). All post-boot paths to the 4 MSR-tweak helpers (`XENPF_enter_acpi_sleep`, `XENPF_cpu_online`, `XENPF_core_parking`, `XENPF_set_processor_pminfo`, `XEN_SYSCTL_cpu_hotplug`) enforce `xsm_platform_op(XSM_PRIV)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV)` (`sysctl.c:45`), allowing only dom0 under Qubes defaults (`CONFIG_XSM` unset, `CONFIG_PV_SHIM` unset). The 4 `__init` table-update helpers are boot-only.
  - Result: clean.

- **l. XSA history:**
  - `xsa-history.tsv` lists no XSAs directly touching `xen/arch/x86/cpu/mwait-idle.c`.
  - Cross-checked sibling XSA-471 (`01429bbb0a61` in `cpu_idle.c:mwait_idle_with_hints`): `mwait_idle()` delegates all MWAIT entries to `mwait_idle_with_hints()` (`1117`), which includes the XSA-471 `VERW`-before-`MONITOR` fix. No unmitigated `mwait`/`hlt` instructions exist in `mwait-idle.c`.
  - Result: clean.
