# Findings — X43-0010 (`xen/common/domain.c:1-1470`, r43)

No leads.

## Why the bug-class pass found nothing

All 47 functions in `xen/common/domain.c:1-1470` cover domain/vCPU lifecycle, boot parameter parsing, domain-ID RCU/reference lookups, shutdown state transitions, and domain/vCPU pause helpers. Nineteen functions are unreachable from untrusted domains under Qubes OS defaults because they are `__init` boot routines, gated on dom0-only `XSM_PRIV` domctls (`domain_create`, `vcpu_create`, `domain_resume`, `domain_set_node_affinity`, `*_by_systemcontroller`), or require features disabled by default (`vmtrace_size`, `late_hwdom`, `debugger_attached`).

The remaining 28 functions reachable directly or indirectly by HVM/PVH qubes, PV64 stub domains, or driver domains take no guest pointers or guest-memory copies, bound the sole guest-indexed table (`domain_hash`) by bitmask, enforce RCU and refcount invariants across domain teardown, serialize shutdown transitions with `shutdown_lock` and full memory barriers paired with HVM I/O deferral, and reject self-pause in guest-reachable callers.

Two non-lead observations outside the threat model were noted during review:
- `domain_create` (`domain.c:781`) copies `d->handle` after publishing `d` to `domain_list`/`domain_hash` (dom0-only under `domctl_lock`; already moved earlier upstream in commit `1ce968d960`).
- `_domain_pause_by_systemcontroller` / `domain_unpause_by_systemcontroller` (`domain.c:1367-1436`) update `controller_pause_count` before adjusting `d->pause_count`, which could transiently misorder if `domain_pause_for_debugger` raced with dom0 unpause, but `d->debugger_attached` is `false` under Qubes defaults (dom0-only `XEN_DOMCTL_setdebugging`).
