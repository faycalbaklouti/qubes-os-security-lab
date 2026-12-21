# Bug-Class Checklist — Chunk X43-0104 (`xen/arch/x86/cpu/mwait-idle.c:1-1477`, tree `r43`)

Chunk `X43-0104` covers `xen/arch/x86/cpu/mwait-idle.c:1-1477` (8 functions).
- **1 function re-classed `BOOT -> G`:** `mwait_idle` (1058–1155) — audited below against items `a`–`l` of `XEN-FINDER.template.md`.
- **7 functions stay `BOOT` (unreachable by guests):** `auto_demotion_disable` (1157–1164), `byt_auto_demotion_disable` (1166–1170), `c1e_promotion_enable` (1172–1179), `c1e_promotion_disable` (1181–1188), `ivt_idle_state_table_update` (1393–1412), `irtl_2_usec` (1421–1431), `bxt_idle_state_table_update` (1438–1477) — verified for memory safety, bounds, section placement, and arithmetic overflow.
- **Static data / tables (lines 1–1057, 1189–1392, 1413–1420):** verified section annotations (`__ro_after_init`, `__initconstrel`, `__initconst`, `__read_mostly`), sentinel termination `{}` of all `*_cstates[]` and `intel_idle_ids[]` arrays, and `MWAIT2flg()` / `flg2MWAIT()` / `MWAIT_HINT2*()` macros. Found `LEAD X43-0104-02` (`code-note`) on `__ro_after_init preferred_states_mask` at line 88.

## Items `a`–`l` (`mwait_idle`, lines 1058–1155, plus chunk-wide memory-safety check)

- **a. Sizes, counts, and indices from a guest:**
  - Checked `mwait_idle()` lines 1060–1081: `cpu = smp_processor_id()` indexes `processor_powers[NR_CPUS]`; `next_state = cpuidle_current_governor->select(power)` calls `menu_select()` (`xen/arch/x86/acpi/cpuidle_menu.c:186-236`), which initializes `last_state_idx = 1` and iterates `i < power->count` where `power->count <= ACPI_PROCESSOR_MAX_POWER` (12), so `next_state` is strictly in `[1, 11]`. The `do { cx = &power->states[next_state]; } while (... && --next_state);` loop never indexes `< 1` or `>= 12`, and sets `cx = NULL` if `next_state` reaches `0`.
  - Checked shift `1 << cx->type` at lines 1125 and 1148: `cx->type` is `MWAIT_HINT2CSTATE(hint) + 1` where `hint` is 8-bit (`0..255`), so `cx->type` is in `1..16`, well below 31 (no shift UB).
  - Checked `irq_traced[4]` at line 1065 passed to `trace_exit_reason()` (`cpu_idle.c:583`): loop caps `i < 4`.
  - Checked BOOT helpers: `ivt_idle_state_table_update` iterates `for_each_present_cpu(cpu)` (`< NR_CPUS`) over `x86_cpu_to_apicid[NR_CPUS]`; `irtl_2_usec` masks `irtl_ns_units[8]` index with `(irtl >> 10) & 0x7` (0..7) and max value `1023 * 33554432ULL / 1000 = 34,326,183` fits in `unsigned int`; `bxt_idle_state_table_update` writes `bxt_cstates[2..6]` inside 8-element writable `__read_mostly bxt_cstates[]`.
  - Result: no integer overflow or out-of-bounds index found.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - Checked `processor_powers[cpu]` (Xen pCPU ID) and `power->states[next_state]` (`next_state` chosen internally by `menu_select()` bounded by `power->count <= 12`, not a direct guest-supplied index).
  - Result: none applicable.

- **c. Guest memory read twice (double fetch) / unchecked `copy_from_guest` / `guest_handle_okay`:**
  - Checked all 8 functions in `X43-0104`: none read or write guest memory directly.
  - Result: none applicable.

- **d. Locking, RCU, races with vCPU or domain teardown, use-after-free:**
  - **LEAD X43-0104-01:** `mwait_idle()` calls `rcu_idle_enter(cpu)` at line 1098 (setting `cpu` in `rcu_ctrlblk.idle_cpumask`, excluding `cpu` from newly started RCU grace periods in `rcu_start_batch()` at `xen/common/rcupdate.c:367`), yet runs `process_pending_softirqs()` with IRQs enabled (line 1100), calls `local_irq_enable()` before `rcu_idle_exit(cpu)` on early exit (lines 1106–1107), invokes `mwait_idle_with_hints()` -> `sti_mwait_cli()` on `CPUIDLE_FLAG_IRQ_ENABLE` states (lines 1133–1134, SKX/ICX C1), and calls `local_irq_enable()` before `TRACE_TIME()`, `lapic_timer_on()`, and `rcu_idle_exit(cpu)` on normal exit (lines 1143–1150). Active `rcu_read_lock()` critical sections (`sched_res_rculock`, `timer_cpu_read_lock`, `pirq_tree` lookups) execute in these windows without RCU grace-period protection.
  - Checked `power->stat_lock`: acquired in `update_last_cx_stat()` (1131) and `update_idle_stats()` (1142) with IRQs disabled (`local_irq_disable()` at 1103 through `local_irq_enable()` at 1143; `sti_mwait_cli` runs between them with `stat_lock` not held and exits with `cli`). Balanced and deadlock-free.
  - Checked `cpufreq_dbs_timer_suspend()`/`resume()`, `lapic_timer_off()`/`on()`, and `rcu_idle_enter()`/`exit()`: all paired across both normal and `!cpu_is_haltable()` paths.
  - Checked `process_pending_softirqs()` (`xen/common/softirq.c:57-69`): masks `SCHEDULE_SOFTIRQ` and `SCHED_SLAVE_SOFTIRQ`, so it cannot context-switch away while `idle_cpumask` is set.

- **e. Reference counts:**
  - No domain, page, or grant refcounts are acquired or released in `X43-0104`. (RCU-protected readers inside `mwait_idle()`'s `idle_cpumask` window are covered under item `d` / `LEAD X43-0104-01`.)
  - Result: no refcount leaks or underflows in chunk.

- **f. Error paths that leave state half-updated:**
  - `mwait_idle()`: `!cx` (line 1082) returns before suspending timers or entering RCU idle; `!cpu_is_haltable()` (line 1105) re-enables IRQs, calls `rcu_idle_exit()`, and calls `cpufreq_dbs_timer_resume()` before returning (with the `local_irq_enable()`-before-`rcu_idle_exit()` ordering covered by `LEAD X43-0104-01`).
  - Result: no leaked suspend/timer state.

- **g. Hypercall continuations and preemption:**
  - Not a hypercall handler; runs in idle vCPU loop (`idle_loop`). `do` loop at lines 1072–1076 iterates at most 11 times.
  - Result: none applicable.

- **h. `ASSERT()`-only checks and reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`:**
  - No `ASSERT`/`BUG`/`panic` inside `X43-0104` functions. Callee `update_last_cx_stat()` asserts `!local_irq_is_enabled()` (satisfied by line 1103 and `sti_mwait_cli()` ending with `cli`).
  - **LEAD X43-0104-02 (`code-note`, non-security):** `preferred_states_mask` is marked `__ro_after_init` at line 88 (inside `X43-0104`), which `init_done()` (`xen/arch/x86/setup.c:774-777`) maps `PAGE_HYPERVISOR_RO`, while Qubes patch `0627` causes `mwait_idle_probe(true)` (`:1742,1758`) to write to it post-boot when `mwait-idle-acpi=1` and `preferred-cstates=...` are set, triggering a fatal hypervisor `#PF`.

- **i. Uninitialised data copied to a guest:**
  - No copies to guest memory. Stack locals `exp`, `pred`, and `irq_traced[4]` (line 1065) are explicitly zero-initialized before `TRACE_TIME()` (dom0 xentrace only).
  - Result: clean.

- **j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs / SMT speculation:**
  - No compat structures in chunk. Applies equally to PV, HVM, and PVH vCPU idle transitions and core-scheduling sibling idle (`sched_guest_idle`).
  - Verified speculative-execution idle boundary: `mwait_idle()` enters MWAIT through `mwait_idle_with_hints()` (`cpu_idle.c:466-519`, which executes `__spec_ctrl_enter_idle_verw`, `monitor`, `__spec_ctrl_enter_idle`, `mwait`/`sti_mwait_cli`, `spec_ctrl_exit_idle`, with `SCF_use_shadow` protecting `MSR_SPEC_CTRL` across waking interrupts on `sti_mwait_cli`), and `!cx` falls back to `pm_idle_save()` = `default_idle()` (`domain.c:80-94`, never NULL because `pm_idle` starts as `default_idle` and `mwait_idle_init` saves it). Confirmed `cx->ibrs_disable` (`CPUIDLE_FLAG_IBRS`) is unused metadata in Xen because IBRS idle clearing is handled globally via `X86_FEATURE_SC_MSR_IDLE`.
  - Result: clean (aside from `LEAD X43-0104-01`).

- **k. XSM:**
  - None of the 8 functions is a hypercall handler. All dom0 configuration paths feeding `mwait-idle.c` (`XENPF_set_processor_pminfo`, `XENPF_cpu_online`, `XEN_SYSCTL_pm_op_set_max_cstate`, `core_parking`) are gated by `xsm_platform_op(XSM_PRIV)` (`xen/arch/x86/platform_hypercall.c:229`) or `xsm_sysctl(XSM_PRIV)` (`xen/common/sysctl.c:43`) under Qubes default dummy policy (`xen/include/xsm/dummy.h:175,611`).
  - Result: clean.

- **l. Chunk XSA history:**
  - `xsa-history.tsv` lists `-` for `xen/arch/x86/cpu/mwait-idle.c`. Cross-checked callee `mwait_idle_with_hints()` (touched by XSA-471 `VERW` before `MONITOR`); `mwait_idle()` delegates all MWAIT transitions to `mwait_idle_with_hints()`.
  - Result: no regression of prior XSA fixes in this chunk.
