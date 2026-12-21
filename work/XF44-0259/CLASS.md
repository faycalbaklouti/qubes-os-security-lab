# Class Check — X44-0259

**Class changes:** 11 functions moved from `D0` to `G`. The remaining 25 functions in `xen/arch/x86/acpi/cpu_idle.c:1-1421` (tree `r44`) stay in `D0` (2 boot-only `__init` functions, 1 `not-built` debug helper, 6 host-timer/no-op callbacks with no guest input, 15 dom0/CPU-offline functions, and 1 dom0-gated trace helper).

## Summary of `D0 -> G` reclassifications (11 functions)

`scope.tsv` originally assigned `xen/arch/x86/acpi/cpu_idle.c` to `D0` under a directory-wide power-management rule. Per-function call-graph tracing shows that while the configuration and statistics paths (`set_cx_pminfo`, `dump_cx`, `do_get_hw_residencies`, `get_cpu_id`) are strictly gated behind `xsm_platform_op(XSM_PRIV)` or `xsm_sysctl(XSM_PRIV)` (dom0 only), the runtime idle-loop entry/exit path is continuously reached by untrusted guests, stub domains, and driver domains under Qubes OS defaults:

- **Entry path:** Any HVM/PVH qube or PV64 stub domain blocking or yielding (`HLT`, `SCHEDOP_block`, `SCHEDOP_poll`) enters `idle_loop()` (`xen/arch/x86/domain.c:173,175`) -> `pm_idle()` / `sched_guest_idle(pm_idle, cpu)` (`xen/common/sched/core.c:307`). Under Qubes defaults (`xen_cpuidle = -1`, `max_usable_cstate = max_allowed_cstate = UINT_MAX`, `opt_mwait_idle_acpi = false`), `pm_idle` points to `acpi_processor_idle()` on AMD hosts and on Intel CPUs absent from `intel_idle_ids`, and to `mwait_idle()` (which calls `mwait_idle_with_hints()`, `errata_c6_workaround()`, `update_last_cx_stat()`, and `update_idle_stats()` in this file) on Intel CPUs with hardcoded tables.
- **Guest-controlled state and boundaries:**
  - `SCHEDOP_poll` increments `this_cpu(sched_urgent_count)` (`xen/common/sched/core.c:257`), which `acpi_processor_idle()` reads via `sched_has_urgent_vcpu()` (`cpu_idle.c:705`) to restrict C-state selection to C1.
  - Guest vCPU/HVM timers set `this_cpu(timer_deadline)` read by `cpuidle_current_governor->select(power)` (`cpuidle_menu.c:171`, `cpu_idle.c:703`), influencing the selected C-state `cx`.
  - Guest event channels and IPIs write `irq_stat[cpu].__softirq_pending`, the cache line monitored by `monitor()`/`mwait_idle_with_hints()`.
  - Driver domains with PCI passthrough (`sys-net`/`sys-usb`) trigger PCI DMA (asserting ACPI `BM_STS` checked by `acpi_idle_bm_check()`), generate passthrough PCI interrupts (leaving pending EOIs checked by `errata_c6_workaround()` via `cpu_has_pending_apic_eoi()`), and wake idle CPUs inside `acpi_processor_idle()`'s `rcu_idle_enter`..`rcu_idle_exit` window (including inside `safe_halt()` and `sti_mwait_cli()`).
  - `mwait_idle_with_hints()` (`cpu_idle.c:459-512`) and `acpi_idle_do_entry()` (`cpu_idle.c:519-546`) enforce the guest-to-idle speculative-execution scrubbing boundary (`__spec_ctrl_enter_idle_verw`, `__spec_ctrl_enter_idle`, `spec_ctrl_exit_idle` — the exact site of **XSA-471** `01429bbb0a61`).

### Functions moved `D0 -> G`

| Function | Lines | Initial | Final | Justifying path |
|---|---:|---|---|---|
| `monitor` | 64-76 | D0 | G | Inlined into `mwait_idle_with_hints` (`493`) on every guest-triggered FFH idle entry; monitors `irq_stat[cpu].__softirq_pending` (written by guest event channels/IPIs) right after XSA-471 `VERW`. |
| `mwait` | 78-82 | D0 | G | Inlined into `mwait_idle_with_hints` (`502`) on every guest-triggered FFH idle entry; guest-to-idle speculative-execution boundary (XSA-471) woken by guest/driver-domain IRQs and softirqs. |
| `sti_mwait_cli` | 84-89 | D0 | G | Inlined into `mwait_idle_with_hints` (`504`) from `mwait_idle` (`mwait-idle.c:1117-1118`) on Xeon `CPUIDLE_FLAG_IRQ_ENABLE` states; enables hard IRQs inside `rcu_idle_enter` window where passthrough PCI IRQs run. |
| `mwait_idle_with_hints` | 459-512 | D0 | G | Called by `mwait_idle` (`mwait-idle.c:1117`) and `acpi_processor_ffh_cstate_enter` (`516`) on every guest-triggered FFH idle cycle; site of XSA-471 `VERW`/RSB/`MSR_SPEC_CTRL` scrubbing and `__softirq_pending` monitoring. |
| `acpi_processor_ffh_cstate_enter` | 514-517 | D0 | G | Called by `acpi_idle_do_entry` (`526`) from `acpi_processor_idle` on every guest-triggered FFH idle entry. |
| `acpi_idle_do_entry` | 519-546 | D0 | G | Called by `acpi_processor_idle` (`784, 846`) on every guest-triggered idle entry; executes `spec_ctrl_enter_idle`/`spec_ctrl_exit_idle` and (for `ACPI_CSTATE_EM_HALT`) `safe_halt()` enabling hard IRQs inside the RCU idle window. |
| `acpi_idle_bm_check` | 548-561 | D0 | G | Called by `acpi_processor_idle` (`719`) on C3 entry; reads/clears hardware `BM_STS` asserted by passthrough PCI DMA from driver domains (`sys-net`/`sys-usb`). |
| `errata_c6_workaround` | 588-656 | D0 | G | Called by `acpi_processor_idle` (`761`) and `mwait_idle` (`mwait-idle.c:1097`) on every guest-triggered C3+ idle entry; checks `cpu_has_pending_apic_eoi()` reflecting passthrough PCI interrupts from driver domains. |
| `update_last_cx_stat` | 658-667 | D0 | G | Called by `acpi_processor_idle` (`781, 812`) and `mwait_idle` (`mwait-idle.c:1115`) on every guest-triggered idle entry with guest-influenced C-state `cx`. |
| `update_idle_stats` | 669-689 | D0 | G | Called by `acpi_processor_idle` (`792, 869`) and `mwait_idle` (`mwait-idle.c:1126`) on every guest-triggered idle exit with guest-influenced `cx` and wakeup duration. |
| `acpi_processor_idle` | 691-894 | D0 | G | Invoked via `pm_idle` from `idle_loop` (`domain.c:175`) and `sched_guest_idle` (`domain.c:173`); guest `SCHEDOP_poll` controls `sched_has_urgent_vcpu()`, guest timers control `menu_select()`, and waking passthrough IRQs/softirqs execute inside its `rcu_idle_enter`..`rcu_idle_exit` window. |

## Verification of functions remaining `D0` (25 functions)

Under Qubes defaults (`CONFIG_XSM` unset, dummy XSM in `xen/include/xsm/dummy.h`), only dom0 satisfies `is_control_domain(current->domain)` (`XSM_PRIV`):
- `do_platform_op()` and `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`) enforce `xsm_platform_op(XSM_PRIV, op->cmd)` before dispatching `XENPF_set_processor_pminfo` (`XEN_PM_CX`, `XEN_PM_PX`, `XEN_PM_PDC`, `XEN_PM_CPPC`) or `XENPF_cpu_offline`. Dom0's `xen-acpi-processor` uploads ACPI firmware tables only, with no guest-supplied data.
- `do_sysctl()` (`xen/common/sysctl.c:44`) enforces `xsm_sysctl(XSM_PRIV, op)` before dispatching `XEN_SYSCTL_debug_keys`, `XEN_SYSCTL_tbuf_op`, and `XEN_SYSCTL_get_pmstat`.
- Pure host-clock/no-op callbacks (`lapic_timer_nop`, `get_stime_tick`, `stime_ticks_elapsed`, `stime_tick_to_ns`, `get_acpi_pm_tick`, `acpi_pm_ticks_elapsed`) take no guest-controlled data or state.

| Function | Lines | Initial | Final | Justification |
|---|---:|---|---|---|
| `lapic_timer_nop` | 106-106 | D0 | D0 | Empty no-op callback (`{ }`); no guest data or state. |
| `lapic_timer_init` | 111-132 | D0 | D0 | Called only at boot/CPU hotplug (`mwait_idle_init`, `amd_cpuidle_init`) or from dom0 `set_cx_pminfo` -> `check_cx` after `xsm_platform_op(XSM_PRIV)`. |
| `parse_cstate` | 140-147 | D0 | D0 | Boot-only `__init` `custom_param("max_cstate", ...)`. |
| `do_get_hw_residencies` | 180-295 | D0 | D0 | Called only via `get_hw_residencies` from dom0 `XEN_SYSCTL_get_pmstat` or debug key `'c'` (`XEN_SYSCTL_debug_keys`/console). |
| `get_hw_residencies` | 297-305 | D0 | D0 | Called only by `print_hw_residencies` (debug key `'c'`) and `pmstat_get_cx_stat` (`XEN_SYSCTL_get_pmstat`, after `xsm_sysctl(XSM_PRIV)`). |
| `print_hw_residencies` | 307-326 | D0 | D0 | Called only by `print_acpi_power` <- `dump_cx` (debug key `'c'`, dom0/console only). |
| `get_stime_tick` | 336-339 | D0 | D0 | Parameterless host `NOW()` read; no guest data. |
| `stime_ticks_elapsed` | 341-344 | D0 | D0 | Pure `uint64_t` difference `t2 - t1` of host timer ticks; no guest data. |
| `stime_tick_to_ns` | 346-349 | D0 | D0 | Identity helper on host timer ticks; no guest data. |
| `get_acpi_pm_tick` | 351-354 | D0 | D0 | Parameterless `inl(pmtmr_ioport)` read; no guest data. |
| `acpi_pm_ticks_elapsed` | 356-364 | D0 | D0 | Pure 24/32-bit unsigned delta on host ACPI PM timer ticks; no guest data. |
| `print_acpi_power` | 370-416 | D0 | D0 | Called only by `dump_cx` (debug key `'c'`, dom0 `XEN_SYSCTL_debug_keys` or console). |
| `dump_cx` | 418-450 | D0 | D0 | Debug key `'c'` handler; reached only via dom0 `XEN_SYSCTL_debug_keys`, physical console, or crash dump. |
| `cpu_idle_key_init` | 452-456 | D0 | D0 | Boot-only `__initcall` registering debug key `'c'`. |
| `trace_exit_reason` | 568-586 | D0 | D0 | Immediately returns unless `tb_init_done` is enabled by dom0 `XEN_SYSCTL_tbuf_op` (`xsm_sysctl(XSM_PRIV)`), matching `scope_rules.py`'s rule for disabled-by-default hooks. |
| `acpi_dead_idle` | 896-948 | D0 | D0 | Called only via `dead_idle` from `play_dead()` (`domain.c:137`) when a physical CPU is offlined by dom0 (`XENPF_cpu_offline`) or host S3/shutdown. |
| `cpuidle_init_cpu` | 950-995 | D0 | D0 | Called only at boot/CPU hotplug or from dom0 `set_cx_pminfo` after `xsm_platform_op(XSM_PRIV)`. |
| `acpi_processor_ffh_cstate_probe` | 997-1034 | D0 | D0 | Called only via `set_cx_pminfo` -> `set_cx` -> `check_cx` (dom0 `XENPF_set_processor_pminfo`). |
| `acpi_processor_power_init_bm_check` | 1046-1072 | D0 | D0 | Called only via `set_cx_pminfo` -> `set_cx` -> `check_cx` (dom0 `XENPF_set_processor_pminfo`). |
| `check_cx` | 1077-1177 | D0 | D0 | Called only via `set_cx_pminfo` -> `set_cx` (dom0 `XENPF_set_processor_pminfo`). |
| `set_cx` | 1182-1239 | D0 | D0 | Called only by `set_cx_pminfo` (dom0 `XENPF_set_processor_pminfo`). |
| `get_cpu_id` | 1241-1260 | D0 | D0 | Called only by `set_cx_pminfo`, `set_px_pminfo`, `set_cppc_pminfo`, and `arch_acpi_set_pdc_bits` — all strictly behind `do_platform_op(XENPF_set_processor_pminfo)` and `xsm_platform_op(XSM_PRIV)`. |
| `print_cx_pminfo` | 1263-1307 | D0 | D0 | Not built (`#ifdef DEBUG_PM_CX` unset; `built=no`). |
| `repark_cpu` | 1313-1330 | D0 | D0 | Called only by `set_cx_pminfo` (dom0 `XENPF_set_processor_pminfo`). |
| `set_cx_pminfo` | 1332-1421 | D0 | D0 | Called only by `do_platform_op`/`compat_set_cx_pminfo` for `XENPF_set_processor_pminfo(XEN_PM_CX)` after `xsm_platform_op(XSM_PRIV)`. |
