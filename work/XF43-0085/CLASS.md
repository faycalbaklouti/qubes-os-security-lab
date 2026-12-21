# Class Review - Chunk X43-0085

Chunk: `X43-0085` (`r43` = Xen `4.19.6` + `qubes-vmm-xen` `release4.3` rel 9 `60777e871b5a`, initial class `D0`, `xen/arch/x86/acpi/cpu_idle.c:1438-1723`, 286 lines, 8 functions, all `built=yes`).

Summary: **0 functions moved to another class**. None of the 8 functions is reachable by an unprivileged HVM/PVH qube, a PV64 stub domain, or a PCI driver domain under Qubes OS defaults (`CONFIG_XSM` is unset, so the dummy XSM policy in `xen/include/xsm/dummy.h` governs hypercalls; `CONFIG_PV_SHIM` is not set).

## Functions Moved to Another Class

None.

## Verification That All 8 Functions Remain Non-G (D0)

1. **`pmstat_get_cx_nr`, `pmstat_get_cx_stat`, `pmstat_reset_cx_stat` (lines 1537-1655)**:
   - Called solely from `do_get_pm_info()` (`xen/drivers/acpi/pmstat.c:145,152,158`) under `PMSTAT_get_max_cx`, `PMSTAT_get_cxstat`, and `PMSTAT_reset_cxstat`.
   - `do_get_pm_info()` is called solely from `do_sysctl()` (`xen/common/sysctl.c:171`, `XEN_SYSCTL_get_pmstat`), after `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:45`). Under the dummy XSM policy (`xen/include/xsm/dummy.h:98,175-180`), `XSM_PRIV` allows only `is_control_domain(src)` (dom0).
   - In `tools/`, `XEN_SYSCTL_get_pmstat` C-state calls are wrapped only by `xc_pm_get_max_cx()`, `xc_pm_get_cxstat()`, and `xc_pm_reset_cxstat()` (`tools/libs/ctrl/xc_pm.c:109-190`), invoked only by the dom0 CLI utility `xenpm` (`tools/misc/xenpm.c:181,209`), which forwards no guest-controlled data.

2. **`cpuidle_disable_deep_cstate` (lines 1657-1668)**:
   - Called from only two sites in the tree:
     - `tsc_check_writability()` (`xen/arch/x86/time.c:2359`): marked `__init`, invoked only at boot from `init_xen_time()` (`time.c:2458`) and `__initcall` `verify_tsc_reliability()` (`time.c:2439`).
     - `handle_rtc_once()` (`xen/arch/x86/hpet.c:588`): installed into `pv_rtc_handler` (`hpet.c:628`) only when HPET legacy replacement mode is active and `!force_hpet_broadcast`. `pv_rtc_handler` is called solely from `rtc_guest_write()` (`xen/arch/x86/time.c:1488-1490`) under `case RTC_PORT(1):`, after `if ( !ioports_access_permitted(currd, port - 1, port) ) break;` (`time.c:1483`).
   - `rtc_guest_write()` has two callers:
     - `hw_rtc_io()` (`xen/arch/x86/hvm/rtc.c:837`), registered in `rtc_init()` (`hvm/rtc.c:850-861`) only when `!has_vrtc(d) && is_hardware_domain(d)` (dom0 PVH). HVM/PVH guests get the virtual RTC `handle_rtc_io()` or no handler.
     - PV I/O port emulation `write_io()` (`xen/arch/x86/pv/emul-priv-op.c:431`). Under Qubes defaults, only dom0 is granted physical RTC/CMOS I/O ports `0x70-0x71` (`xen/arch/x86/dom0_build.c:483` permits `0..0xFFFF`). `XEN_DOMCTL_ioport_permission` (`xen/arch/x86/domctl.c:231`) requires `XSM_PRIV` and caller possession, and `XEN_DOMCTL_ioport_mapping` (`domctl.c:630,638`) requires HVM target and `ioports_access_permitted(currd, ...)` (a PV stub domain holds no physical RTC I/O ports). PCI passthrough (`tools/libs/light/libxl_pci.c`) grants only device BAR/VGA ports, never ISA RTC ports `0x70-0x71`.

3. **`cpuidle_using_deep_cstate` (lines 1670-1674)**:
   - Called from only three sites in the tree:
     - `init_hpet()` (`xen/arch/x86/time.c:518`): `__init` platform timer setup at boot.
     - `_disable_pit_irq()` (`xen/arch/x86/time.c:2534`): called from `__initcall` `disable_pit_irq()` (`time.c:2560`, boot) and `time_resume()` (`time.c:2625`, called from `acpi_enter_sleep()` at `xen/arch/x86/acpi/power.c:125` via `XENPF_enter_acpi_sleep`, gated by `xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:229`; `CONFIG_PV_SHIM` is unset).
     - `pit_broadcast_is_available()` (`xen/arch/x86/time.c:2588`): called solely from `lapic_timer_init()` (`cpu_idle.c:122`), which is invoked only from boot/dom0-only `check_cx()` (`XENPF_set_processor_pminfo`, `XSM_PRIV`), `amd_cpuidle_init()`, and `mwait_idle_init()`.

4. **`cpu_callback` and `amd_cpuidle_init` (lines 1439-1535, 1676-1703)**:
   - `amd_cpuidle_init()` is `static` and called solely from `cpu_callback()` (`cpu_idle.c:1698`) on `CPU_ONLINE`.
   - `cpu_callback()` is `static`, assigned to `cpu_nfb.notifier_call` (`cpu_idle.c:1706`), and invoked directly at early boot by `cpuidle_presmp_init()` (`cpu_idle.c:1717-1718`, unless replaced by `mwait_idle_init`) and via `register_cpu_notifier(&cpu_nfb)` (`cpu_idle.c:1719`) on `cpu_up()` during SMP boot (`xen/arch/x86/setup.c:1985`), S3 resume (`XENPF_enter_acpi_sleep`), CPU hotplug (`XEN_SYSCTL_cpu_hotplug`, `XENPF_cpu_online`), and core parking (`XENPF_core_parking`). All runtime paths require `XSM_PRIV` (`sysctl.c:45`, `platform_hypercall.c:229`).

5. **`cpuidle_presmp_init` (lines 1709-1721)**:
   - `static __init` function invoked once at pre-SMP boot via `presmp_initcall(cpuidle_presmp_init)` -> `do_presmp_initcalls()` (`xen/arch/x86/setup.c:1964`), before APs or any guest domains exist, and freed after boot. (Boot-only within this `D0` file; not G-class.)
