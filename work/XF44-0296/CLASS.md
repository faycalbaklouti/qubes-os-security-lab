# Class Check for X44-0296 (`xen/common/sched/rt.c:1-1395`)

Result: **0 class changes**. All 44 functions in chunk `X44-0296` remain class `D0`.

## Justification

1. **Not the default scheduler in Qubes OS (`r44` / `r43` `xen/.config`):**
   - `CONFIG_SCHED_RTDS=y` (`xen/.config:91`), `# CONFIG_SCHED_RTDS_DEFAULT is not set` (`xen/.config:96`), `CONFIG_SCHED_DEFAULT="credit2"` (`xen/.config:98`).
   - At boot, `scheduler_init()` (`xen/common/sched/core.c:3011-3063`) validates function pointers on every registered scheduler in `.data.schedulers` (`sched_rtds_def` at `rt.c:1616-1645`) and calls `global_init()` if non-NULL; `sched_rtds_def.global_init` is `NULL`, so no code in `rt.c` executes at boot under Qubes defaults.
   - `opt_sched` defaults to `"credit2"`, and `cpupool_init()` (`xen/common/sched/cpupool.c:1292-1335`) creates Pool-0 with `scheduler_get_default()->sched_id` (`credit2`).

2. **All activation and control paths are dom0-only (`XSM_PRIV`):**
   - Boot selection requires `sched=rtds` on the Xen command line (bootloader/dom0 only).
   - Runtime instantiation requires `do_sysctl(XEN_SYSCTL_cpupool_op)` -> `cpupool_do_sysctl()` -> `cpupool_create(..., XEN_SCHEDULER_RTDS)` (`cpupool.c:836`). `do_sysctl()` enforces `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:44` before dispatching `XEN_SYSCTL_cpupool_op`. Under Qubes defaults (XSM off, dummy policy in `xen/include/xsm/dummy.h:177-182` and `xsm_default_action()` at `dummy.h:78-96`), `XSM_PRIV` succeeds only for `is_control_domain(current->domain)` (dom0). Neither HVM/PVH qubes, PV64 stub domains (`XSM_DM_PRIV`), xenstore domains (`XSM_XS_PRIV`), nor driver domains (`sys-net`, `sys-usb`) pass `XSM_PRIV`.
   - Parameter adjustment (`rt_dom_cntl` -> `rt_validate_params`) requires `do_domctl(XEN_DOMCTL_scheduler_op)` (`xen/common/domctl.c:783`), gated by `xsm_domctl(XSM_PRIV, d, op)` at `domctl.c:553` (dom0 only) and `op->sched_id == dom_scheduler(d)->sched_id` (`core.c:2093`).
   - Debug dumps (`rt_dump`, `rt_dump_pcpu`) are reached only via `dump_runq()` (key `'r'` via serial console or `XEN_SYSCTL_debug_keys`, gated by `xsm_sysctl(XSM_PRIV)` at `sysctl.c:44`) for RTDS cpupools.
   - Toolstack callers (`tools/libs/ctrl/xc_rt.c`, `tools/libs/light/libxl_sched.c`) are dom0-only (`xl sched-rtds` / libxl) and do not consume guest xenstore or device-model inputs to activate RTDS.

3. **Conclusion:**
   No path controlled by an HVM/PVH qube, stub domain, or driver domain reaches any of the 44 functions in `xen/common/sched/rt.c:1-1395` under Qubes OS defaults. All 44 functions stay `D0`.
