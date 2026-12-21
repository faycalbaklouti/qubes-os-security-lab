# Class verification: X44-0260

Class changes: 0 (no functions moved to class G).

Chunk `X44-0260` (`xen/arch/x86/acpi/cpu_idle.c:1422-1712`, tree `r44`) was assigned class `D0` by the setup lane. Every function in the chunk was traced back to all direct and indirect callers under Qubes OS defaults (`CONFIG_XSM` disabled, PVH AppVMs, PV64 stub domains, PCI-passthrough driver domains).

| Function | Lines | Setup class | Verified class | Reachability path and gate |
|---|---:|---|---|---|
| `amd_cpuidle_init` | 1423-1519 | D0 | D0 (unchanged) | Called only by `cpu_callback` on `CPU_ONLINE` (`cpu_idle.c:1685`) via `cpuidle_presmp_init` (boot) and `cpu_up` (`common/cpu.c:174`) from boot AP startup (`setup.c:2150`) or dom0 `XSM_PRIV` hotplug/parking/S3-resume. |
| `pmstat_get_cx_nr` | 1522-1525 | D0 | D0 (unchanged) | Called only by `do_get_pm_info` (`pmstat.c:317`) <- `do_sysctl(XEN_SYSCTL_get_pmstat)` (`sysctl.c:171`), gated by `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:44`, dom0 only). |
| `pmstat_get_cx_stat` | 1527-1635 | D0 | D0 (unchanged) | Called only by `do_get_pm_info` (`pmstat.c:324`) <- `do_sysctl(XEN_SYSCTL_get_pmstat)` (`sysctl.c:171`), gated by `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:44`, dom0 only). |
| `pmstat_reset_cx_stat` | 1637-1640 | D0 | D0 (unchanged) | Called only by `do_get_pm_info` (`pmstat.c:330`) <- `do_sysctl(XEN_SYSCTL_get_pmstat)` (`sysctl.c:171`), gated by `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:44`, dom0 only). |
| `cpuidle_disable_deep_cstate` | 1643-1654 | D0 | D0 (unchanged) | Called only by `__init tsc_check_writability` (`time.c:2487`, boot) and `handle_rtc_once` (`hpet.c:574`) via `pv_rtc_handler` in `rtc_guest_write` (`time.c:1529`), which requires `ioports_access_permitted(currd, 0x70, 0x71)` (`time.c:1522`, dom0 only under Qubes defaults; `hw_rtc_io` is registered only for `is_hardware_domain(d)` at `hvm/rtc.c:852`). |
| `cpuidle_usable_deep_cstate` | 1656-1661 | D0 | D0 (unchanged) | Called only by `__init init_hpet` (`time.c:520`), `_disable_pit_irq` (`time.c:2684`, boot `__initcall` or dom0 S3 `time_resume` via `XSM_PRIV` `XENPF_enter_acpi_sleep`), and `lapic_timer_init` (`cpu_idle.c:123`, boot or dom0 `XSM_PRIV` `XENPF_set_processor_pminfo`). |
| `cpu_callback` | 1663-1690 | D0 | D0 (unchanged) | Invoked only via `cpu_nfb.notifier_call` at boot (`cpuidle_presmp_init`, lines 1707-1708) and `cpu_notifier_call_chain` during `cpu_up` (boot AP startup or dom0 `XSM_PRIV` hotplug/parking/S3-resume). |
| `cpuidle_presmp_init` | 1696-1711 | D0 | D0 / BOOT-only (no escalation) | `__init` function invoked once at boot by `do_presmp_initcalls` (`setup.c:2129`, `kernel.c:419`) via `presmp_initcall`; strictly boot-only within this D0-classed file. |
