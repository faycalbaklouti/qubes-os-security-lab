# Class Changes — X43-0084 (`xen/arch/x86/acpi/cpu_idle.c:1-1437`, tree `r43`)

Original chunk class: `D0` (all 36 functions).
Total class changes: **20** (18 moved `D0 -> G`, 2 moved `D0 -> BOOT`; 16 remain `D0`).

## Moved `D0 -> G` (18 functions)

All 18 functions run on the physical CPU runtime idle path entered via `idle_loop()` -> `pm_idle()` / `sched_guest_idle(pm_idle, cpu)` (`xen/arch/x86/domain.c:168,170`) whenever a guest vCPU blocks, and sit on the guest wakeup, driver-domain PCI IRQ/DMA, and XSA-471 cross-SMT speculative scrubbing paths.

| Function | Lines | New class | Justifying path |
|---|---|---|---|
| `monitor` | 62-74 | G | `idle_loop` -> `pm_idle` (`acpi_processor_idle`/`mwait_idle`) -> `mwait_idle_with_hints:496`; XSA-471 VERW-before-MONITOR idle path. |
| `mwait` | 76-80 | G | `idle_loop` -> `pm_idle` -> `mwait_idle_with_hints:508`; guest-triggered idle sleep entry. |
| `sti_mwait_cli` | 82-87 | G | `idle_loop` -> `mwait_idle:1132` -> `mwait_idle_with_hints:510`; enables waking IRQs on `sti` inside caller's RCU-idle window. |
| `lapic_timer_nop` | 105-105 | G | `lapic_timer_off`/`lapic_timer_on` in `acpi_processor_idle:819,888` and `mwait_idle:1125,1148` on ARAT hosts during guest-triggered idle. |
| `get_stime_tick` | 344-347 | G | `cpuidle_get_tick` in `acpi_processor_idle:792,801,823,874` and `mwait_idle:1127,1135` on guest-triggered idle transitions. |
| `stime_ticks_elapsed` | 349-352 | G | `ticks_elapsed` in `update_idle_stats:688` using guest-influenced sleep intervals. |
| `stime_tick_to_ns` | 354-357 | G | `tick_to_ns` in `update_idle_stats:696` on guest-triggered idle exits. |
| `get_acpi_pm_tick` | 359-362 | G | `cpuidle_get_tick` in `acpi_processor_idle` and `mwait_idle` on non-NONSTOP_TSC hosts. |
| `acpi_pm_ticks_elapsed` | 364-372 | G | `ticks_elapsed` in `update_idle_stats:688` on non-NONSTOP_TSC hosts with guest-influenced intervals. |
| `mwait_idle_with_hints` | 466-519 | G | `idle_loop` -> `mwait_idle:1132` / `acpi_processor_ffh_cstate_enter:523`; enforces XSA-471 `VERW`/RSB/`MSR_SPEC_CTRL` scrubbing on guest-triggered idle. |
| `acpi_processor_ffh_cstate_enter` | 521-524 | G | `idle_loop` -> `acpi_processor_idle:799,862` -> `acpi_idle_do_entry:533`. |
| `acpi_idle_do_entry` | 526-553 | G | `idle_loop` -> `acpi_processor_idle:799,862`; runs `spec_ctrl_enter_idle`/`exit_idle` and `safe_halt()` (`sti;hlt`) on guest-triggered idle. |
| `acpi_idle_bm_check` | 555-568 | G | `idle_loop` -> `acpi_processor_idle:733`; reads `ACPI_BITREG_BUS_MASTER_STATUS`, affected by driver-domain PCI passthrough DMA. |
| `trace_exit_reason` | 575-593 | G | `idle_loop` -> `acpi_processor_idle:802,878` and `mwait_idle:1138`; reads local APIC IRR from waking guest/driver-domain interrupts. |
| `errata_c6_workaround` | 595-671 | G | `idle_loop` -> `acpi_processor_idle:776` and `mwait_idle:1112`; checks pending APIC EOI affected by driver-domain passthrough interrupts. |
| `update_last_cx_stat` | 673-682 | G | `idle_loop` -> `acpi_processor_idle:796,827` and `mwait_idle:1130` on every guest-triggered idle entry. |
| `update_idle_stats` | 684-704 | G | `idle_loop` -> `acpi_processor_idle:807,884` and `mwait_idle:1141` on every guest-triggered idle exit. |
| `acpi_processor_idle` | 706-909 | G | `idle_loop` / `sched_guest_idle` -> `pm_idle()` (`domain.c:168,170`); guest timers/IRQs drive C-state choice and run `do_IRQ_guest`/`irq_guest_eoi_timer_fn` inside its RCU-idle window. |

## Moved `D0 -> BOOT` (2 functions)

| Function | Lines | New class | Justifying path |
|---|---|---|---|
| `parse_cstate` | 137-143 | BOOT | `custom_param("max_cstate", parse_cstate)` (`cpu_idle.c:144`), `__init` Xen boot command-line parser only. |
| `cpu_idle_key_init` | 459-463 | BOOT | `__initcall(cpu_idle_key_init)` (`cpu_idle.c:464`), `__init` boot-time keyhandler registration only. |

## Confirmed `D0` (16 functions)

All remaining 16 functions stay `D0` (`xsm_platform_op(XSM_PRIV)` at `arch/x86/platform_hypercall.c:229`, `xsm_sysctl(XSM_PRIV)` at `common/sysctl.c:45`, physical serial console `drivers/char/console.c:534`, `play_dead()` physical CPU offline, or boot/hotplug init): `lapic_timer_init`, `do_get_hw_residencies`, `get_hw_residencies`, `print_hw_residencies`, `print_acpi_power`, `dump_cx`, `acpi_dead_idle`, `cpuidle_init_cpu`, `acpi_processor_ffh_cstate_probe`, `acpi_processor_power_init_bm_check`, `check_cx`, `set_cx`, `get_cpu_id`, `print_cx_pminfo` (`not-built`), `repark_cpu`, `set_cx_pminfo` (carries dom0-only `code-note` `X43-0084-02`).
