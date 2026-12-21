# Class Check - X44-0297

No class changes (`0` functions moved from `D0` to `G`). Both functions in `xen/common/sched/rt.c:1396-1645` (tree `r44`) remain `D0` (dom0 only) under Qubes OS defaults.

## Reachability verification under Qubes OS defaults

In `r44`, `xen/.config` sets:
- `# CONFIG_XSM is not set` (dummy XSM policy in `xen/include/xsm/dummy.h` governs all hypercall authorization via `xsm_default_action()`).
- `CONFIG_SCHED_RTDS=y` (the file is compiled into `xen-syms`).
- `CONFIG_SCHED_CREDIT2_DEFAULT=y`, `# CONFIG_SCHED_RTDS_DEFAULT is not set`, and `CONFIG_SCHED_DEFAULT="credit2"`.

Under Qubes OS defaults, every path that can activate the RTDS scheduler or invoke either function in this chunk requires `is_control_domain(current->domain)` (dom0 only) or a trusted Xen boot command line:

1. **RTDS scheduler activation (`sched=rtds` or cpupool sysctl, boot/dom0 only):**
   - `sched_rtds_def` (`xen/common/sched/rt.c:1616-1645`, `REGISTER_SCHEDULER(sched_rtds_def)`) is selected only if Xen boots with `sched=rtds` (`opt_sched`, `xen/common/sched/core.c:50-51`) or dom0 creates an RTDS cpupool via `do_sysctl(XEN_SYSCTL_cpupool_op)` -> `cpupool_do_sysctl()` (`xen/common/sysctl.c:240-241`, `xen/common/sched/cpupool.c:822, 833, 872`).
   - `do_sysctl()` enforces `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:45`, which calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`xen/include/xsm/dummy.h:97-100, 177-182`). Only dom0 satisfies `is_control_domain(current->domain)`; HVM/PVH qubes, PV64 stub domains, and driver domains (`sys-net`/`sys-usb`) receive `-EPERM`.
   - Under Qubes OS defaults (`credit2`), RTDS is never instantiated, `rt_switch_sched()` never runs, and `prv->repl_timer` is never initialized or armed.

2. **`rt_dom_cntl` (`xen/common/sched/rt.c:1401-1533`, dom0 only):**
   - Registered solely as `sched_rtds_def.adjust` (`xen/common/sched/rt.c:1635`).
   - Invoked exclusively through `sched_adjust_dom()` (`xen/common/sched/private.h:509-513`) <- `sched_adjust()` (`xen/common/sched/core.c:2089-2117`) <- `do_domctl()` case `XEN_DOMCTL_scheduler_op` (`xen/common/domctl.c:783-785`).
   - `do_domctl()` enforces `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` before reaching `XEN_DOMCTL_scheduler_op`. Under dummy XSM (`xen/include/xsm/dummy.h:151-175`), `XEN_DOMCTL_scheduler_op` hits the `default:` case -> `xsm_default_action(XSM_PRIV, current->domain, d)` -> `is_control_domain(current->domain)`. Stub domains (`XSM_DM_PRIV`), driver domains, and unprivileged qubes are all rejected with `-EPERM`.
   - Even for dom0, `sched_adjust()` (`xen/common/sched/core.c:2093`) checks `op->sched_id != dom_scheduler(d)->sched_id`, rejecting calls unless domain `d` is in an RTDS cpupool.
   - Toolstack check (`tools/libs/light/libxl_sched.c:496-760`, `tools/libs/ctrl/xc_rt.c:27-125`, `tools/xl/xl_sched.c:719-915`): dom0 callers pass administrator-supplied period/budget/extratime parameters only; no guest-controlled xenstore node or device-model buffer flows into `XEN_DOMCTL_scheduler_op`.

3. **`repl_timer_handler` (`xen/common/sched/rt.c:1539-1614`, dom0 only):**
   - Registered solely as the timer callback of `prv->repl_timer` in `rt_switch_sched()` (`xen/common/sched/rt.c:749`).
   - Fires on `TIMER_SOFTIRQ` (`execute_timer()`, `xen/common/timer.c:445`) only after a physical CPU has been switched to RTDS (via boot `sched=rtds` or dom0 `XEN_SYSCTL_cpupool_op` `ADDCPU` gated by `xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:45`).
   - Because Qubes OS defaults to `credit2` and untrusted domains cannot create or join an RTDS cpupool, `prv->repl_timer` is never initialized or armed and `repl_timer_handler()` never executes under Qubes defaults.

## Per-function class table

| File | Function | Lines | Initial class | Final class | Justification |
|---|---|---:|---|---|---|
| `xen/common/sched/rt.c` | `rt_dom_cntl` | 1401-1533 | D0 | D0 | Called solely via `do_domctl(XEN_DOMCTL_scheduler_op)` (`domctl.c:784`) behind `xsm_domctl(XSM_PRIV)` (`domctl.c:550`, dom0 only); no guest-controlled data passed by dom0 toolstack; RTDS inactive under default `credit2`. |
| `xen/common/sched/rt.c` | `repl_timer_handler` | 1539-1614 | D0 | D0 | Timer callback registered solely in `rt_switch_sched()` (`rt.c:749`); never initialized or armed under Qubes default `credit2`, and enabling RTDS requires trusted boot `sched=rtds` or dom0 `XEN_SYSCTL_cpupool_op` behind `xsm_sysctl(XSM_PRIV)` (`sysctl.c:45`). |
