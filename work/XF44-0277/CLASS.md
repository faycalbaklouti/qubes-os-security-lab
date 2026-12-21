# Class Changes for chunk X44-0277

Chunk `X44-0277` was initially classed `D0` (`xen/arch/x86/gdbsx.c` and `xen/arch/x86/hpet.c`).

## Summary

- **Moved `D0 -> G`: 6 functions** (all in `xen/arch/x86/hpet.c`).
- **Stayed non-G: 34 functions** (6 `D0` dom0-only functions in `xen/arch/x86/gdbsx.c`; 18 `D0`/hardware-only and 10 boot-only `__init` functions in `xen/arch/x86/hpet.c`).

---

## Functions moved from `D0` to `G`

All 6 functions below lie on the HPET deep C-state broadcast timer path and directly read or transform `per_cpu(timer_deadline, cpu)`, which carries an untrusted 64-bit guest-controlled timeout value whenever HPET broadcast is active (`!boot_cpu_has(X86_FEATURE_XEN_ARAT)` and `hpet_broadcast_is_available()`, e.g., with `arat=0` or on CPUs without ARAT).

### Justification path (shared by all 6 functions)
1. **Guest input entry:** An unprivileged HVM, PVH, or PV guest calls `HYPERVISOR_vcpu_op(VCPUOP_set_singleshot_timer, vcpuid, &set)` (`xen/common/domain.c:2253-2278`, accepting any positive 64-bit `set.timeout_abs_ns` up to `INT64_MAX`) or `HYPERVISOR_set_timer_op(timeout)` (`xen/common/sched/core.c:2044-2078`, up to `NOW() + 2^50` ns), or programs an HVM emulated timer, setting `v->singleshot_timer.expires` (or an HVM timer's `expires`) on its current physical CPU.
2. **Propagation into `timer_deadline`:** When the guest vCPU blocks on an idle AP (`cpu >= 1`, where periodic CPU-0 timers such as `calibration_timer` do not run), `timer_softirq_action()` (`xen/common/timer.c:528-535`) writes `this_cpu(timer_deadline) = MAX(deadline, now + timer_slop)` directly from that guest-controlled `expires`.
3. **Entry into `xen/arch/x86/hpet.c`:** When the idle pCPU enters deep C-state (`acpi_processor_idle()` at `xen/arch/x86/acpi/cpu_idle.c:805` or `mwait_idle()` at `xen/arch/x86/cpu/mwait-idle.c:1110`), Xen calls `lapic_timer_off()` -> `hpet_broadcast_enter()`. On broadcast IRQ, `hpet_interrupt_handler()` / `hpet_legacy_irq_tick()` calls `handle_hpet_broadcast()`. On idle exit (`cpu_idle.c:873` / `mwait-idle.c:1133`), Xen calls `lapic_timer_on()` -> `hpet_broadcast_exit()`.

| Function | File:Lines | Old Class | New Class | Guest-controlled data processed |
|---|---|---:|---:|---|
| `ns2ticks` | `xen/arch/x86/hpet.c:118-124` | D0 | G | `nsec = delta` derived from `per_cpu(timer_deadline, cpu) - NOW()` (`LEAD X44-0277-01`) |
| `hpet_next_event` | `xen/arch/x86/hpet.c:126-140` | D0 | G | `delta` ticks converted from guest-controlled `timer_deadline` |
| `reprogram_hpet_evt_channel` | `xen/arch/x86/hpet.c:142-181` | D0 | G | `expire = per_cpu(timer_deadline, cpu)` (`LEAD X44-0277-01`) |
| `handle_hpet_broadcast` | `xen/arch/x86/hpet.c:194-236` | D0 | G | reads `ACCESS_ONCE(per_cpu(timer_deadline, cpu))` across `ch->cpumask` and passes `next_event` to `reprogram_hpet_evt_channel` |
| `hpet_broadcast_enter` | `xen/arch/x86/hpet.c:735-764` | D0 | G | reads `deadline = per_cpu(timer_deadline, cpu)` and passes it to `reprogram_hpet_evt_channel(..., force=1)` |
| `hpet_broadcast_exit` | `xen/arch/x86/hpet.c:766-787` | D0 | G | reads `deadline = per_cpu(timer_deadline, cpu)` and passes it to `reprogram_timer(deadline)` |

---

## Verification of non-G functions (confirmed unchanged from non-G)

- **`xen/arch/x86/gdbsx.c` (all 6 functions stay `D0`):**
  - `gdbsx_domctl`, `gdbsx_guest_mem_io`, `dbg_rw_guest_mem`, `dbg_hvm_va2mfn`, `dbg_pv_va2mfn`: reached exclusively from `do_domctl()` (`xen/common/domctl.c:951`) after `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`). With Qubes default `!CONFIG_XSM`, `XSM_PRIV` strictly requires `is_control_domain(current->domain)` (dom0 only; stub domains and driver domains fail with `-EPERM`). Qubes does not invoke `gdbsx` by default.
  - `domain_pause_for_debugger`: called from PV `#BP`/`#DB` and HVM SVM/VMX debug exits, but every call site is gated on `d->debugger_attached`, which defaults to `false` and can only be enabled by dom0 via `XEN_DOMCTL_setdebugging` (`xen/common/domctl.c:550,863`, `XSM_PRIV`). Per `xenwave/README.md`, a guard that refuses guests unless a dom0-only feature is enabled keeps the function in `D0`.
- **`xen/arch/x86/hpet.c` remaining 28 functions (stay non-G):**
  - `handle_rtc_once`: called via `pv_rtc_handler` from `rtc_guest_write()` (`xen/arch/x86/time.c:1529`) only after `ioports_access_permitted(currd, port - 1, port)` (`time.c:1522`). Only dom0 holds RTC port `0x70-0x71` permissions (`dom0_build.c:496`; `XEN_DOMCTL_ioport_mapping` at `arch/x86/domctl.c:719` also requires caller access, and HVM `hw_rtc_io` is registered only for `is_hardware_domain(d)` at `arch/x86/hvm/rtc.c:852`).
  - 10 `__init` / boot-only functions (`parse_hpet_param`, `div_sc`, `hpet_setup_msi_irq`, `hpet_assign_irq`, `hpet_fsb_cap_lookup`, `hpet_broadcast_init`, `hpet_broadcast_late_init`, `hpet_enable_legacy_replacement_mode`, `hpet_disable_legacy_replacement_mode`, `hpet_setup`): execute only at Xen boot on trusted command line and ACPI/hardware state.
  - 17 `D0` / hardware / pCPU-internal functions (`evt_do_broadcast`, `hpet_interrupt_handler`, `hpet_enable_channel`, `hpet_msi_unmask`, `hpet_msi_mask`, `hpet_msi_write`, `__hpet_setup_msi_irq`, `hpet_get_channel`, `set_channel_irq_affinity`, `hpet_attach_channel`, `hpet_detach_channel`, `hpet_broadcast_resume`, `hpet_disable_legacy_broadcast`, `hpet_broadcast_is_available`, `hpet_legacy_irq_tick`, `hpet_resume`, `hpet_disable`): operate solely on physical CPU IDs, Xen IRQ/cpumask structures, HPET MMIO registers, S3 resume, or shutdown/crash paths with no guest-controlled values.
