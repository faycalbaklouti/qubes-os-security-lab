No leads

## Why no leads were filed

- **Class check (`CLASS.md`):** Five runtime functions in `xen/arch/x86/acpi/cpuidle_menu.c` (`which_bucket`, `avg_intr_interval_us`, `get_sleep_length_us`, `menu_select`, `menu_reflect`) were re-classed from `D0` to `G` because untrusted guests influence `this_cpu(timer_deadline)`, `this_cpu(irq_count)`, and idle wakeup residency (`power->last_residency`). One function in `xen/arch/x86/acpi/power.c` (`parse_acpi_sleep`) was re-classed from `D0` to `BOOT` (`__init` `custom_param`). The remaining 12 functions (`menu_enable_device`, `menu_get_trace_data`, and the 10 runtime functions in `power.c`) remain `D0` and are unreachable by any HVM/PVH qube, PV stub domain, or passthrough driver domain under Qubes defaults (`xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254`, and `CONFIG_TRACEBUFFER` unset).
- **Bug-class pass (`CHECKLIST.md`, items a–l):**
  - All five `G`-class functions in `cpuidle_menu.c` operate exclusively on `this_cpu(menu_devices)` with in-bounds array accesses (`correction_factor[0..5]` and `power->states[1..power->count-1]`), explicit zero-divisor guards (`irq_sum == 0`, `expected_us > 0`), unsigned underflow and overflow bounds, and no guest-memory reads/writes or speculative OOB indices.
  - All `D0`/`BOOT` functions in `power.c` and `cpuidle_menu.c` were also audited for memory-safety bugs (`code-note` bar) and for S3-resume security mitigation gaps matching `power.c`'s XSA history (`XSA-320`, `XSA-377`, `XSA-407`, `XSA-455`). No memory-safety bug and no missing security mitigation restore was found.
- **Upstream check:** Both `xen/arch/x86/acpi/cpuidle_menu.c` and `xen/arch/x86/acpi/power.c` in `r44` are byte-identical to newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`).
