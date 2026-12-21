# Findings - Chunk X44-0188

No leads

## Why the bug-class pass found nothing

All 145 lines (`xen/arch/x86/time.c:2931-3075`) and all 3 functions in chunk `X44-0188` (`tsc_set_info`, `dump_softtsc`, `setup_dump_softtsc`) were audited in source order and across bug classes `a` through `l` (details in `CHECKLIST.md`):

1. None of the three functions is reachable by an untrusted HVM/PVH qube, PV64 stub domain, or driver domain under Qubes OS defaults (`CONFIG_XSM` disabled, `CONFIG_MEM_SHARING` disabled):
   - `tsc_set_info` (`2940-3011`) is called only from `arch_domain_create` (`xen/arch/x86/domain.c:920`, boot or `XEN_DOMCTL_createdomain` under `XSM_PRIV` with hardcoded defaults) and `XEN_DOMCTL_settscinfo` (`xen/arch/x86/domctl.c:904`, gated by `xsm_domctl(XSM_PRIV, d, op)` at `xen/common/domctl.c:550` -> `is_control_domain()` in `xen/include/xsm/dummy.h:98`). The `mem_sharing.c:1776` caller is not compiled under Qubes config (`# CONFIG_MEM_SHARING is not set`).
   - `dump_softtsc` (`3014-3058`) is debug keyhandler `'s'`, reachable only via `XEN_SYSCTL_debug_keys` (`xen/common/sysctl.c:45, 133`, gated by `xsm_sysctl(XSM_PRIV, op)` -> `is_control_domain()`), physical Xen serial console input (`xen/drivers/char/console.c:624`), or `crash-debug-*` boot/runtime parameters (`xen/common/keyhandler.c:573`).
   - `setup_dump_softtsc` (`3060-3064`) is a boot-only `__init` function invoked once via `__initcall` (`time.c:3065` -> `do_initcalls()` at `xen/arch/x86/setup.c:2173`) and discarded after boot.

2. Across bug classes `a`-`l`, no guest-reachable defect, memory safety issue, locking/RCU bug, refcount leak, uninitialized copy, XSM gap, or incomplete historical fix was found.
   - Arithmetic in `tsc_set_info` avoids 32-bit overflow (`d->arch.tsc_khz * 1000UL`, commit `ad15a0a8ca`) and divide-by-zero (`gtsc_khz ?: cpu_khz`, normalized shift loops in `set_time_scale` and `scale_reciprocal`, and overflow guard in `hvm_get_tsc_scaling_ratio`).
   - `XEN_DOMCTL_settscinfo` holds `rcu_lock_domain_by_id`, `domctl_lock`, and `domain_pause(d)` across `tsc_set_info`, rejecting `d == currd`; `dump_softtsc` runs in non-IRQ context and wraps `for_each_domain(d)` with `rcu_read_lock(&domlist_read_lock)`.
   - One non-security dom0-only edge case was observed and dismissed as outside the threat model: calling `XEN_DOMCTL_settscinfo` with `XEN_CPUID_TSC_MODE_NEVER_EMULATE` (`time.c:2972-2974`) does not reset `d->arch.tsc_khz` to `cpu_khz`, so if dom0 previously installed an unscalable `gtsc_khz` on an HVM domain and then switched it to `NEVER_EMULATE`, `time.c:2990-2991` would set `d->arch.hvm.tsc_scaling_ratio = 0`. Normal domain creation (`arch_domain_create` initializes `tsc_khz = cpu_khz`) and toolstack paths never issue that conflicting sequence, and untrusted domains cannot invoke `XEN_DOMCTL_settscinfo`.

## Cross-tree and upstream check

- `r43` comparison (`xen/arch/x86/time.c:2798-2942`): functionally equivalent; `r44` differs only in dropping the unused `at_tsc` argument to `hvm_set_tsc_offset` (upstream commit `b70825ee3a`) and renaming `max_cstate` to `max_usable_cstate` in `dump_softtsc`.
- Newest upstream (`/srv/qubes-lab/repos/xen` on `aws`): latest commit touching `tsc_set_info` is `b70825ee3a` (matching `r44`); `dump_softtsc` and `setup_dump_softtsc` are unchanged.
- Tracker check (`/srv/qubes-lab/tracker` on `aws`): no prior findings against `tsc_set_info`, `dump_softtsc`, or `setup_dump_softtsc`; earlier xenwave chunks (`XF44-0035`, `XF44-0059`) likewise recorded `tsc_set_info`'s HVM callees as dom0-only (`unreachable`).
