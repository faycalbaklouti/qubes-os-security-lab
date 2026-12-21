# Class Verification: X44-0289

Class changes: 0 (no functions moved to class `G`).

Chunk `X44-0289` covers 24 compiled functions across three `D0`-classed files in tree `r44`:
- `xen/arch/x86/shutdown.c:1-655` (9 functions)
- `xen/arch/x86/sysctl.c:1-430` (4 functions)
- `xen/arch/x86/vm_event.c:1-322` (11 functions)

Every function was traced back to all direct and indirect callers under Qubes OS defaults (`CONFIG_XSM` not set so `xen/include/xsm/dummy.h` governs access via `xsm_default_action()`, PVH AppVMs, HVM qubes with PV64 Linux stub domains, PCI-passthrough driver domains). None of the 24 functions is reachable from an untrusted guest, stub domain, or driver domain, and none receives attacker-controlled data forwarded by dom0. Within `shutdown.c`, 3 functions are `__init` boot-only (no escalation to `G`).

## Reachability gates verified

1. **`xen/arch/x86/shutdown.c` (9 functions — 3 `__init` boot-only, 6 dom0/host-shutdown only):**
   - `set_reboot_type` (`__init`, `custom_param("reboot")`), `reboot_init` (`__initcall`), and `override_reboot` (`__init`, `reboot_dmi_table` callback invoked only from `reboot_init`) run solely during Xen boot on trusted boot command-line and firmware DMI inputs.
   - `machine_halt` and `machine_restart` (along with their static helpers `__machine_halt`, `__machine_restart`, `kb_wait`, `default_reboot_type`) are called only from:
     - `hwdom_shutdown()` / `reboot_or_halt()` (`xen/common/shutdown.c:18-68`), reachable solely from `domain_shutdown()` (`xen/common/domain.c:1396-1397`) when `is_hardware_domain(d)` is true (dom0 only);
     - `reboot_machine()` (`xen/common/keyhandler.c:253-256`, debug key `'R'`), reachable only via physical serial console (`xen/drivers/char/console.c:624`) or `XEN_SYSCTL_debug_keys` (`xen/common/sysctl.c:133`), which is gated by `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`, dom0 only);
     - `panic()` (`xen/drivers/char/console.c:1374-1376`), the post-fatal hypervisor crash path with constant delay (`0` or `5000` ms) and no guest inputs.

2. **`xen/arch/x86/sysctl.c` (4 functions — dom0 only):**
   - `arch_do_physinfo()` is called solely by `do_sysctl()` under `XEN_SYSCTL_physinfo` (`xen/common/sysctl.c:267`).
   - `arch_do_sysctl()` (and its static helpers `l3_cache_get()` and `smt_up_down_helper()`) is called solely by `do_sysctl()`'s `default:` branch (`xen/common/sysctl.c:479`).
   - `do_sysctl()` enforces `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:45` before dispatching any sub-op. Under Qubes defaults (`CONFIG_XSM` off), `xen/include/xsm/dummy.h:177-182` evaluates `xsm_default_action(XSM_PRIV, current->domain, NULL)`, which checks `is_control_domain(current->domain)` (`xen/include/xsm/dummy.h:97-99`, dom0 only). Neither PVH/HVM guests, PV64 stub domains (`XSM_DM_PRIV`), nor driver domains pass `XSM_PRIV`.
   - Checked all callers in `tools/` (`xc_cpu_hotplug.c`, `xc_psr.c`, `xg_cpuid_x86.c`, `xc_misc.c`, `xen-hptool.c`, `xen-cpuid.c`): none forwards guest-controlled data into `XEN_SYSCTL_cpu_hotplug`, `XEN_SYSCTL_psr_cmt_op`, `XEN_SYSCTL_psr_alloc`, `XEN_SYSCTL_get_cpu_featureset`, `XEN_SYSCTL_get_cpu_policy`, or `XEN_SYSCTL_physinfo`.

3. **`xen/arch/x86/vm_event.c` (11 functions — dom0 only, unused under Qubes defaults):**
   - `vm_event_init_domain()` is called solely by `vm_event_enable()` (`xen/common/vm_event.c:76`) under `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_ENABLE`).
   - `vm_event_cleanup_domain()` is called solely by `vm_event_disable()` (`xen/common/vm_event.c:215`), reached via `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_DISABLE`) or `domain_kill()` -> `vm_event_cleanup()` when a `vm_event` ring was previously enabled.
   - `do_domctl()` enforces `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:544` before dispatching `XEN_DOMCTL_vm_event_op` (`common/domctl.c:877`, for every op except `XEN_VM_EVENT_GET_VERSION`, which returns immediately at `common/vm_event.c:599-603` without touching `arch/x86/vm_event.c`) and `XEN_DOMCTL_monitor_op` (`common/domctl.c:916`). Under Qubes defaults, `XSM_PRIV` restricts both strictly to dom0 (`is_control_domain`).
   - `vm_event_toggle_singlestep()`, `vm_event_register_write_resume()`, `vm_event_set_registers()`, `vm_event_monitor_next_interrupt()`, `vm_event_emulate_check()`, and `vm_event_reset_vmtrace()` are called solely by `vm_event_resume()` (`xen/common/vm_event.c:419-446`), reachable only through dom0 `XEN_VM_EVENT_RESUME` or the Xen-bound event channel callback bound to dom0 inside `vm_event_enable()`.
   - `vm_event_sync_event()` and `vm_event_fill_regs()` (plus static helper `vm_event_pack_segment_register()`) are called solely from `hvm_vm_event_do_resume()` (gated by `vm_event_is_enabled(v)` = `v->arch.vm_event != NULL` at `xen/arch/x86/hvm/hvm.c:536`) and `monitor_traps()` (gated by `vm_event_claim_slot(d, d->vm_event_monitor)` returning `-EOPNOTSUPP` immediately at `xen/common/vm_event.c:525` when `d->vm_event_monitor == NULL`).
   - Checked `tools/`: only `tools/misc/xen-access.c` and the `libxc` introspection helpers (`xc_vm_event.c`, `xc_monitor.c`, `xc_mem_paging.c`, `xc_memshr.c`) invoke `XEN_DOMCTL_vm_event_op` / `XEN_DOMCTL_monitor_op`; Qubes OS never enables `vm_event` rings (`d->vm_event_monitor` and `v->arch.vm_event` remain `NULL` for every qube, stub domain, and driver domain).

## Per-function class table

| File | Function | Lines | Setup class | Verified class | Reachability path and gate |
|---|---|---:|---|---|---|
| `xen/arch/x86/shutdown.c` | `set_reboot_type` | 59-109 | D0 | D0 / BOOT-only (no escalation) | `__init` `custom_param("reboot")` (`shutdown.c:110`), Xen boot cmdline only. |
| `xen/arch/x86/shutdown.c` | `kb_wait` | 112-119 | D0 | D0 (unchanged) | Static helper called only by `machine_restart()` (`shutdown.c:589`). |
| `xen/arch/x86/shutdown.c` | `__machine_halt` | 121-130 | D0 | D0 (unchanged) | Static IPI/halt helper called only by `machine_halt()` (`shutdown.c:140,143`). |
| `xen/arch/x86/shutdown.c` | `machine_halt` | 132-144 | D0 | D0 (unchanged) | `hwdom_shutdown()` (`is_hardware_domain(d)` at `common/domain.c:1396`), `reboot_or_halt()`, or fatal `panic()`. |
| `xen/arch/x86/shutdown.c` | `default_reboot_type` | 146-159 | D0 | D0 (unchanged) | Static helper called only by `__initcall` `reboot_init()` (`shutdown.c:517`) and `machine_restart()` (`shutdown.c:571`). |
| `xen/arch/x86/shutdown.c` | `override_reboot` | 161-185 | D0 | D0 / BOOT-only (no escalation) | `__init` DMI callback invoked only from `reboot_init()` (`shutdown.c:518`). |
| `xen/arch/x86/shutdown.c` | `reboot_init` | 508-520 | D0 | D0 / BOOT-only (no escalation) | `__initcall(reboot_init)` (`shutdown.c:521`), runs once at Xen boot. |
| `xen/arch/x86/shutdown.c` | `__machine_restart` | 523-526 | D0 | D0 (unchanged) | Static IPI wrapper called only by `machine_restart()` (`shutdown.c:553`). |
| `xen/arch/x86/shutdown.c` | `machine_restart` | 528-645 | D0 | D0 (unchanged) | `hwdom_shutdown()` (dom0 only), debug key `'R'` (serial console / `XSM_PRIV` `XEN_SYSCTL_debug_keys`), or fatal `panic()`. |
| `xen/arch/x86/sysctl.c` | `l3_cache_get` | 40-48 | D0 | D0 (unchanged) | Static helper called only by `arch_do_sysctl()` (`sysctl.c:196,198`), gated by `xsm_sysctl(XSM_PRIV, op)` (`common/sysctl.c:45`). |
| `xen/arch/x86/sysctl.c` | `smt_up_down_helper` | 50-92 | D0 | D0 (unchanged) | Static callback called only by `arch_do_sysctl()` (`sysctl.c:150,160`), gated by `xsm_sysctl(XSM_PRIV, op)`. |
| `xen/arch/x86/sysctl.c` | `arch_do_physinfo` | 94-106 | D0 | D0 (unchanged) | Called only by `do_sysctl(XEN_SYSCTL_physinfo)` (`common/sysctl.c:267`), gated by `xsm_sysctl(XSM_PRIV, op)`. |
| `xen/arch/x86/sysctl.c` | `arch_do_sysctl` | 108-420 | D0 | D0 (unchanged) | Called only by `do_sysctl()` (`common/sysctl.c:479`), gated by `xsm_sysctl(XSM_PRIV, op)`. |
| `xen/arch/x86/vm_event.c` | `vm_event_init_domain` | 26-42 | D0 | D0 (unchanged) | Called only by `vm_event_enable()` (`common/vm_event.c:76`), gated by `xsm_domctl(XSM_PRIV, d, op)` (`common/domctl.c:544`). |
| `xen/arch/x86/vm_event.c` | `vm_event_cleanup_domain` | 48-59 | D0 | D0 (unchanged) | Called only by `vm_event_disable()` (`common/vm_event.c:215`), requires prior dom0 `XSM_PRIV` `vm_event_enable()`. |
| `xen/arch/x86/vm_event.c` | `vm_event_toggle_singlestep` | 61-77 | D0 | D0 (unchanged) | Called only by `vm_event_resume()` (`common/vm_event.c:431`), requires dom0 `XSM_PRIV` `vm_event` ring. |
| `xen/arch/x86/vm_event.c` | `vm_event_register_write_resume` | 79-114 | D0 | D0 (unchanged) | Called only by `vm_event_resume()` (`common/vm_event.c:425`), requires dom0 `XSM_PRIV` `vm_event` ring. |
| `xen/arch/x86/vm_event.c` | `vm_event_set_registers` | 116-122 | D0 | D0 (unchanged) | Called only by `vm_event_resume()` (`common/vm_event.c:439`), requires dom0 `XSM_PRIV` `vm_event` ring. |
| `xen/arch/x86/vm_event.c` | `vm_event_monitor_next_interrupt` | 124-127 | D0 | D0 (unchanged) | Called only by `vm_event_resume()` (`common/vm_event.c:442`), requires dom0 `XSM_PRIV` `vm_event` ring. |
| `xen/arch/x86/vm_event.c` | `vm_event_sync_event` | 129-132 | D0 | D0 (unchanged) | Called only by `hvm_vm_event_do_resume()` (`vm_event_is_enabled` guard) and `monitor_traps()` (`vm_event_claim_slot` guard); requires dom0 `vm_event` ring. |
| `xen/arch/x86/vm_event.c` | `vm_event_pack_segment_register` | 135-195 | D0 | D0 (unchanged) | Static helper called only by `vm_event_fill_regs()` (`vm_event.c:245-251`). |
| `xen/arch/x86/vm_event.c` | `vm_event_fill_regs` | 198-261 | D0 | D0 (unchanged) | Called only by `monitor_traps()` (`common/monitor.c:122`), gated by `vm_event_claim_slot(d, d->vm_event_monitor)` returning `-EOPNOTSUPP`. |
| `xen/arch/x86/vm_event.c` | `vm_event_emulate_check` | 263-306 | D0 | D0 (unchanged) | Called only by `vm_event_resume()` (`common/vm_event.c:419`), requires dom0 `XSM_PRIV` `vm_event` ring. |
| `xen/arch/x86/vm_event.c` | `vm_event_reset_vmtrace` | 309-312 | D0 | D0 (unchanged) | Called only by `vm_event_resume()` (`common/vm_event.c:446`), requires dom0 `XSM_PRIV` `vm_event` ring. |
