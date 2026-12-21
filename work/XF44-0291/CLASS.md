# Class Check — X44-0291

Chunk: `X44-0291` (`r44` = Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `D0`, 25 functions / 632 lines across `xen/common/core_parking.c:1-279`, `xen/common/cpu.c:1-249`, and `xen/common/domid.c:1-104`).

**Class changes: 4 functions moved from `D0` to `G`.** The remaining 21 functions stay in `D0`/boot (all 8 in `xen/common/core_parking.c`, 12 in `xen/common/cpu.c` including 1 `not-built` ctags artifact, and 1 in `xen/common/domid.c`).

## Functions Moved to G-Class (`D0 -> G`)

| Function | File:Lines | Initial | Final | Verdict | Path Justifying G-Class |
|---|---|---:|---|---|---|
| `get_cpu_maps` | `xen/common/cpu.c:51-54` | D0 | G | `clean` | Any untrusted HVM/PVH qube, PV64 stub domain, or driver domain invokes `send_IPI_mask()` (`xen/arch/x86/smp.c:69-116`) with interrupts enabled and outside IRQ/NMI/#MC context via `HVMOP_flush_tlbs` (`xen/arch/x86/hvm/hvm.c:5109-5110` -> `hvmop_flush_tlb_all()` `hvm.c:4088-4093` -> `flush_area_mask()` `smp.c:262,289`), `MMUEXT_TLB_FLUSH_MULTI`/`MMUEXT_INVLPG_MULTI` (`xen/arch/x86/mm.c:3770-3788` -> `flush_area_mask()` `smp.c:289`), `EVTCHNOP_send` -> `vcpu_kick()` (`xen/arch/x86/domain.c:2626,2641` -> `cpu_raise_softirq()` `xen/common/softirq.c:104-112` -> `smp_send_event_check_mask()` `smp.c:311-313`), or HVM APIC IPI -> `__vmx_deliver_posted_interrupt()` (`xen/arch/x86/hvm/vmx/vmx.c:2250,2294`). Under Qubes defaults (`system_state == SYS_STATE_active`, `!unaccounted_cpus`, `!disabled_cpus`, `park_offline_cpus == opt_mce == true`), `send_IPI_mask()` executes `get_cpu_maps()` at `smp.c:95` on every non-IRQ IPI, acquiring a read lock on `cpu_add_remove_lock`. |
| `put_cpu_maps` | `xen/common/cpu.c:56-59` | D0 | G | `clean` | Reached on the exact same untrusted guest `send_IPI_mask()` paths above at `xen/arch/x86/smp.c:103` and `smp.c:115` to release `cpu_add_remove_lock` whenever `get_cpu_maps()` succeeded. |
| `cpu_in_hotplug_context` | `xen/common/cpu.c:72-75` | D0 | G | `clean` | Reached on the exact same untrusted guest `send_IPI_mask()` paths above at `xen/arch/x86/smp.c:93` prior to `get_cpu_maps()`. |
| `domid_free` | `xen/common/domid.c:83-94` | D0 | G | `clean` | Called only from `_domain_destroy(d)` (`xen/common/domain.c:767`). Once dom0 marks a domain dying via `XEN_DOMCTL_destroydomain` -> `domain_kill()`, any peer qube, PV64 stub domain, or driver domain holding the last page/grant/foreign reference to that dying domain triggers `put_page()` -> `free_domheap_page()` (`xen/arch/x86/mm.c:2531`) -> `put_domain(d)` (`xen/common/page_alloc.c:2822,3006`; `xen/include/xen/sched.h:715`) -> `domain_destroy(d)` (`xen/common/domain.c:1547-1562`) -> RCU `complete_domain_destroy()` (`domain.c:1480-1541`) -> `_domain_destroy(d)` -> `domid_free(d->domain_id)`. Matches sibling lanes `XF44-0016` (`_domain_destroy`) and `XF44-0017` (`complete_domain_destroy`). Guests control release timing only, not `d->domain_id`. |

## Complete Class Verification Table (All 25 Functions)

| File | Function | Lines | Initial | Final | Verdict | Justification |
|---|---|---:|---|---|---|---|
| `xen/common/core_parking.c` | `setup_core_parking_option` | 45-55 | D0 | D0 (BOOT) | `unreachable` | `__init` `custom_param("core_parking")` parsed once at Xen boot. |
| `xen/common/core_parking.c` | `core_parking_performance` | 58-114 | D0 | D0 | `unreachable` | Invoked only via `core_parking_policy.next` in `core_parking_helper()` <- `do_platform_op(XENPF_core_parking)` (`xsm_platform_op(XSM_PRIV)`, `platform_hypercall.c:254`). |
| `xen/common/core_parking.c` | `core_parking_power` | 116-172 | D0 | D0 | `unreachable` | Invoked only via `core_parking_policy.next` in `core_parking_helper()` <- `do_platform_op(XENPF_core_parking)` (`XSM_PRIV`). |
| `xen/common/core_parking.c` | `core_parking_helper` | 174-216 | D0 | D0 | `unreachable` | Queued on CPU 0 via `continue_hypercall_on_cpu()` exclusively from `do_platform_op(XENPF_core_parking, XEN_CORE_PARKING_SET)` (`platform_hypercall.c:805-807`, `XSM_PRIV`). |
| `xen/common/core_parking.c` | `core_parking_remove` | 218-239 | D0 | D0 | `unreachable` | Called only by `core_parking_helper()` (`XSM_PRIV` `platform_op`) and `smt_up_down_helper()` (`arch/x86/sysctl.c:64`, `xsm_sysctl(XSM_PRIV)` at `common/sysctl.c:45`). |
| `xen/common/core_parking.c` | `get_cur_idle_nums` | 241-244 | D0 | D0 | `unreachable` | Called only by `do_platform_op(XENPF_core_parking, XEN_CORE_PARKING_GET)` (`platform_hypercall.c:814`, `XSM_PRIV`). |
| `xen/common/core_parking.c` | `register_core_parking_policy` | 256-263 | D0 | D0 (BOOT) | `unreachable` | `__init` static helper called only by `core_parking_init()` during `presmp_initcall`. |
| `xen/common/core_parking.c` | `core_parking_init` | 265-278 | D0 | D0 (BOOT) | `unreachable` | `__init` `presmp_initcall` executed once before SMP bringup and domain creation. |
| `xen/common/cpu.c` | `BITS_TO_LONGS` | 13-18 | D0 | D0 (NB) | `not-built` | Not a function definition (`built=no`); ctags artifact on `BITS_TO_LONGS(NR_CPUS)` macro uses in `nr_cpumask_bits` and `cpumask_all` initializers. |
| `xen/common/cpu.c` | `get_cpu_maps` | 51-54 | D0 | **G** | `clean` | Guest-reachable via `send_IPI_mask()` (`smp.c:95`). |
| `xen/common/cpu.c` | `put_cpu_maps` | 56-59 | D0 | **G** | `clean` | Guest-reachable via `send_IPI_mask()` (`smp.c:103,115`). |
| `xen/common/cpu.c` | `cpu_hotplug_begin` | 61-65 | D0 | D0 | `unreachable` | Called only by `cpu_down()`, `cpu_up()`, and `cpu_add()` (`smpboot.c:1347` <- `XENPF_cpu_hotadd`, `XSM_PRIV`), all boot or dom0 `XSM_PRIV`. |
| `xen/common/cpu.c` | `cpu_hotplug_done` | 67-70 | D0 | D0 | `unreachable` | Called only by `cpu_down()`, `cpu_up()`, and `cpu_add()`, all boot or dom0 `XSM_PRIV`. |
| `xen/common/cpu.c` | `cpu_in_hotplug_context` | 72-75 | D0 | **G** | `clean` | Guest-reachable via `send_IPI_mask()` (`smp.c:93`). |
| `xen/common/cpu.c` | `register_cpu_notifier` | 79-84 | D0 | D0 (BOOT) | `unreachable` | `__init` function called only during hypervisor boot (`presmp_initcall`, `__initcall`, `watchdog_setup`). |
| `xen/common/cpu.c` | `cpu_notifier_call_chain` | 86-96 | D0 | D0 | `unreachable` | Static helper called only during boot AP bringup, ACPI S3 (`XSM_PRIV`), or dom0 `XSM_PRIV` CPU hotplug/core parking. |
| `xen/common/cpu.c` | `_take_cpu_down` | 98-102 | D0 | D0 | `unreachable` | Static helper called only from `cpu_down()` during boot, ACPI S3 (`XSM_PRIV`), or dom0 `XSM_PRIV` hotplug/parking. |
| `xen/common/cpu.c` | `take_cpu_down` | 104-108 | D0 | D0 | `unreachable` | Static `stop_machine_run` callback invoked only from `cpu_down()` during dom0 `XSM_PRIV` hotplug/parking. |
| `xen/common/cpu.c` | `cpu_down` | 110-149 | D0 | D0 | `unreachable` | Called only by `__start_xen()`, `cpu_down_helper()`, `core_parking_helper()`, `disable_nonboot_cpus()`, and `enable_nonboot_cpus()`, all boot or `XSM_PRIV`. |
| `xen/common/cpu.c` | `cpu_up` | 151-186 | D0 | D0 | `lead` (`code-note`) | Called only by `__start_xen()`, `cpu_up_helper()`, `core_parking_helper()`, and `enable_nonboot_cpus()`, all boot or `XSM_PRIV`; carries dom0-only memory-safety `code-note` `X44-0291-01`. |
| `xen/common/cpu.c` | `notify_cpu_starting` | 188-191 | D0 | D0 | `unreachable` | Called only by `start_secondary()` (`smpboot.c:401`) on physical AP bringup via `cpu_up()`. |
| `xen/common/cpu.c` | `disable_nonboot_cpus` | 195-222 | D0 | D0 | `unreachable` | Called only by `enter_state()` (`acpi/power.c:196`) <- `acpi_enter_sleep()` <- `do_platform_op(XENPF_enter_acpi_sleep)` (`XSM_PRIV`). |
| `xen/common/cpu.c` | `enable_nonboot_cpus` | 224-249 | D0 | D0 | `unreachable` | Called only by `enter_state()` (`acpi/power.c:308`) <- `acpi_enter_sleep()` <- `do_platform_op(XENPF_enter_acpi_sleep)` (`XSM_PRIV`). |
| `xen/common/domid.c` | `domid_alloc` | 31-81 | D0 | D0 | `unreachable` | Called on x86 only by `create_dom0()` (`setup.c:1072`, boot) and `do_domctl(XEN_DOMCTL_createdomain)` (`domctl.c:676`, gated by `xsm_domctl(XSM_PRIV)` at `domctl.c:550`). |
| `xen/common/domid.c` | `domid_free` | 83-94 | D0 | **G** | `clean` | Indirectly guest-triggered (timing only) via final `put_domain()` -> `domain_destroy()` -> RCU `complete_domain_destroy()` -> `_domain_destroy()` -> `domid_free()`. |
