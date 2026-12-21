# XV-002B variants

For each of the 18 leads I did not refute, I ran `xenidx.py similar` on the lead's function and two `query` runs that describe its code pattern, all with `-k 15`. The raw TSVs are in `xenidx/` in this lane dir, named `<lead>.similar.tsv`, `<lead>.q1.tsv` and `<lead>.q2.tsv`, and the exact commands are in `xenidx/run.sh`. I read the top hits by hand. Four new locations follow. The other searches found only the lead's own code or code that is already reported (details at the end).

## LEAD V-002B-01 | xen/arch/x86/irq.c:3010 | allocate_and_map_gsi_pirq() reports success when map_domain_pirq() skipped an already-mapped pirq
VERDICT V-002B-01: code-note

This one came from X44-0011-02 (`similar`, rank 5). It has the same cause as that lead: `map_domain_pirq()` returns 0 when the pirq or the IRQ is already mapped elsewhere (irq.c:2205-2215). For a GSI no new IRQ is allocated, so nothing leaks. The caller still gets success and a filled-in `*pirq_p` (irq.c:3010-3012) for a pirq that is not connected. A stub domain maps its target's GSIs under `XSM_DM_PRIV`, so it can reach this, but the effect stays in the target's own interrupt routing. The same upstream commit 3b5ad9efd286 fixes it, and its message names this case ("The false 'success' meant a GSI wasn't wired properly").

## LEAD V-002B-02 | xen/common/sched/core.c:1509 | SCHEDOP_poll arms the poll timer at a guest-chosen absolute time with no upper bound
VERDICT V-002B-02: duplicate XEN-KITS-stime2tsc (same overflow, an entry point the 16 Dec report doesn't name)

This one came from X44-0017-02 (`do_poll` ranks second in the `similar` run for X44-0020-01, and the timer query led to the same code). For any non-zero timeout, `do_poll()` calls `set_timer(&v->poll_timer, sched_poll->timeout)` (core.c:1508-1509) and blocks the vCPU. On an otherwise idle pCPU that timer is the earliest one, so the same `stime2tsc()` wrap and repeated TSC-deadline interrupt as in X44-0017-02 follow. `do_set_timer_op()` clamps far timeouts (core.c:2044-2076), but this path does not. Any PVH or HVM guest can call `SCHEDOP_poll`. The report sent on 16 Dec names `VCPUOP_set_singleshot_timer`, the Viridian timers and the vLAPIC TSC deadline. A fix inside `stime2tsc()` covers this path too; a clamp added only to `VCPUOP_set_singleshot_timer` would miss it. Not tested.

## LEAD V-002B-03 | xen/arch/x86/domctl.c:302 | arch_do_domctl() resolves the GSI, and range-checks I/O ports, before the XSM check in lockless sub-ops
VERDICT V-002B-03: code-note

This one came from X44-0018-01 (`similar`, rank 2). `gsi_permission` calls `gsi_2_irq()` and returns its error before `xsm_irq_permission()` (x86/domctl.c:302-309). `ioport_permission` checks the port range before `xsm_ioport_permission()` (x86/domctl.c:241-244). `do_domctl()` hides missing domains from unprivileged callers (domctl.c:372), so these early errors give the same existence and host-layout answers as X44-0018-01. No memory contents leak and no state changes.

## LEAD V-002B-04 | xen/common/domain.c:2089 | a 32-bit guest's runstate and time areas registered near 4 GiB make Xen's periodic copies cross 4 GiB
VERDICT V-002B-04: duplicate X44-0020-01 (same PAE walk index, guest_pt.h:174)

This one came from the X44-0020-01 queries (the guest-copy helpers led to the callers below). `compat_vcpu_op()` accepts any 32-bit handle for `VCPUOP_register_runstate_memory_area` and `VCPUOP_register_vcpu_time_memory_area` (x86_64/domain.c:59 and 109), because `compat_handle_okay()` is always true for HVM. Xen then copies 44 bytes to the runstate address (domain.c:2089, through `update_runstate_area()`, which runs when the vCPU is switched out). It also copies 32 bytes to the time address (time.c:1822-1829). If the handle lies less than 44 bytes below 4 GiB, part of each copy lands at or above 4 GiB. When the vCPU is in PAE mode, the walk then reads PDPT slot 4, as in X44-0020-01. Unlike the hypercall triggers, Xen does this on its own schedule, again and again. The cause is the same, and a fix in the walker covers it. Not tested.

## Searches that found nothing new

| Lead | What the top hits were |
|---|---|
| X44-0011-03 | `find_msi_entry()`, `msixtbl_read()` and `pci_disable_msi()` are covered by advisory 85's race or run under `pcidevs_lock()` |
| X44-0011-04 | `pci_physdev_op()` and `do_physdev_op_compat()` make their XSM check first or end in `do_physdev_op()`. `dm_op()` is the existence pattern of X44-0016 |
| X44-0013-01, X44-0017-01 | the other vCPU-area users (`update_runstate_area()`, `vcpu_info_populate()`, `map_guest_page()` in event_fifo.c) are register-once or paused; the XSA-552 fix covers the time and runstate phys areas |
| X44-0013-02, X44-0014-01 | in FRED mode only the SYSENTER case clears IF (traps.c:2458); SYSCALL clears only DF, and INT and exception paths keep the interrupted flags |
| X44-0013-03, X44-0014-02 | the hits are the idle-path and setup functions of spec_ctrl; `entry_FRED_R0()` handles Xen-to-Xen events only |
| X44-0014-03 | page-table helpers that are not part of the XPTI copy |
| X44-0014-04 | `load_segments()` stores the 16-bit `regs->ss` into the failsafe frame; the other hits are unrelated |
| X44-0017-02 | vHPET is capped by `hpet_to_ns_limit`; the vLAPIC TSC deadline and Viridian timers are already named in the 16 Dec report; `SCHEDOP_watchdog` timers sit on CPU 0 next to the calibration timer. One new entry point: V-002B-02 |
| X44-0018-02 | `ept_set_entry()` checks the GFN width itself; the other `set_*_p2m_entry()` callers go through the same `p2m_set_entry()` |
| X44-0019-01 | compat/memory.c crashes the domain when it can't cancel a continuation (compat/memory.c:588-590, 684-688); no other unchecked case |
| X44-0019-02 | I checked every `hypercall_create_continuation()` call; only multicall.c:124 passes an `unsigned long` with `i` |
| X44-0019-03 | the other dispatchers keep results in `long` or `regs->rax` |
