# Class Check for Chunk X44-0288 (`xen/arch/x86/psr.c:1480-1724`)

Result: **0 class changes to G**. None of the 11 functions in `X44-0288` can be reached by an untrusted HVM or PVH qube, a compromised stub domain, or a PCI-passthrough driver domain under Qubes OS defaults (`# CONFIG_XSM is not set`, dummy XSM policy in `xen/include/xsm/dummy.h`, `opt_psr == 0`).

All 11 functions remain in the non-guest-reachable D0/BOOT tier of `xen/arch/x86/psr.c` (8 D0 functions and 3 `__init` boot-only functions inside the D0-classified file):

## Per-Function Reachability Summary

1. `psr_alloc_cos` (1512-1517) and `psr_domain_init` (1519-1523) - **D0 (unchanged)**
   - Call chain: `psr_alloc_cos` <- `psr_domain_init` (`psr.c:1522`) <- `arch_domain_create` (`xen/arch/x86/domain.c:902`) <- `domain_create` (`xen/common/domain.c:1034`) <- early boot `create_dom0` (`xen/arch/x86/setup.c:1076`) or runtime `do_domctl(XEN_DOMCTL_createdomain)` (`xen/common/domctl.c:684`).
   - Access control: `do_domctl` checks `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` -> `xsm_default_action(XSM_PRIV, current->domain, d)` (`xen/include/xsm/dummy.h:98`: `is_control_domain(src)`). Only dom0 passes.
   - Guest data: none. `psr_alloc_cos` reads only boot-time `nr_sockets` and global `socket_info`; it reads no fields from `config`, xenstore, or guest memory.

2. `psr_free_cos` (1481-1510) and `psr_domain_free` (1525-1529) - **D0 (unchanged)**
   - Call chain: `psr_free_cos` <- `psr_domain_free` (`psr.c:1528`) <- `arch_domain_create` failure path (`xen/arch/x86/domain.c:943`) or `arch_domain_destroy` (`xen/arch/x86/domain.c:981`) <- `domain_create` failure path (`xen/common/domain.c:1103`) or `complete_domain_destroy` RCU callback (`xen/common/domain.c:1510`) <- `domain_destroy` (`xen/common/domain.c:1547-1561`).
   - Access control and guest influence: `domain_destroy()` requires `d->is_dying != DOMDYING_alive` (`BUG_ON(!d->is_dying)`), which is only set by dom0 via `XEN_DOMCTL_destroydomain` -> `domain_kill()` (`xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`). Even if a stub domain or another domain drops the final `put_domain(d)` reference on an already-dying domain, every field inspected by `psr_domain_free` -> `psr_free_rmid` + `psr_free_cos` (`d->arch.psr_rmid`, `d->arch.psr_cos_ids`, `d->domain_id`, `socket_info`, `nr_sockets`) is created and populated solely by boot or dom0 `XSM_PRIV` domctls (`XEN_DOMCTL_psr_cmt_op`, `XEN_DOMCTL_psr_alloc`), and both helpers are complete no-ops under Qubes default `opt_psr == 0`.

3. `psr_cpu_prepare` (1554-1573), `psr_cpu_init` (1575-1644), `psr_cpu_fini` (1646-1659), and `cpu_callback` (1661-1682) - **D0 (unchanged)**
   - Call chain: direct BSP boot calls from `psr_presmp_init()` (`psr.c:1702,1708`), plus `cpu_nfb` CPU hotplug notifier (`psr.c:1710`) invoked from `cpu_up()` / `cpu_down()` / `notify_cpu_starting()` (`xen/common/cpu.c:138,166,182,190`).
   - Callers of `cpu_up()` / `cpu_down()`:
     - Boot AP bringup: `xen/arch/x86/setup.c:2150,2158`.
     - Runtime CPU hotplug sysctl: `do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/arch/x86/sysctl.c:116-162`) gated by `xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:45` (dom0 only).
     - Runtime CPU hotplug / S3 sleep platform ops: `do_platform_op(XENPF_cpu_online | XENPF_cpu_offline | XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:502,734-782`) gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254` (dom0 only).
     - PV shim (`xen/arch/x86/pv/shim.c:866,899`): only active when Xen itself runs inside a guest with `pv-shim` on the command line; Qubes OS host Xen never runs in PV shim mode (and even inside a shim, the guest is the sole domain of that nested shim instance).

4. `init_psr` (1531-1546), `psr_free` (1548-1552), and `psr_presmp_init` (1694-1713) - **BOOT within D0 file (no class change to G)**
   - All three are marked `__init` and invoked strictly once during early BSP boot via `presmp_initcall(psr_presmp_init)` (`psr.c:1714`) <- `do_presmp_initcalls()` (`xen/arch/x86/setup.c:2129`), before APs start and before dom0 or any guest exists; their `.init.text` is discarded after boot.
