VERDICT X44-0296-01: duplicate XV-020 V-020-03 (fixed upstream by f294e3abe4, stable-4.22 75c4992c38; r44 and r43 still have the old code)
VERDICT X44-0296-02: code-note
VERDICT X44-0296-03: code-note
VERDICT X44-0297-01: code-note
VERDICT X44-0299-01: code-note
VERDICT X44-0299-02: code-note
VERDICT X44-0299-03: duplicate XV-017 V-017-05 (also X44-0018-01 in XV-002 and X43-0012-02 in XV-028, all code-note)
VERDICT X44-0300-01: duplicate X44-0307-03 and X43-0091-02 (policy lifetime race and unbounded fill; my check agrees: real, dom0-only)
VERDICT X44-0300-02: duplicate X43-0095-06 (r43 copy in utility.c; my check agrees: real, dom0-only)
VERDICT X44-0300-03: duplicate X43-0095-03 (r43 copy with both triggers; the shared-_PSD half is also X44-0307-05)
VERDICT X44-0301-01: code-note
VERDICT X44-0301-02: code-note
VERDICT X44-0301-03: code-note
VERDICT X44-0301-04: code-note
VERDICT X44-0302-01: code-note
VERDICT X44-0303-01: duplicate X43-0092-01 (r43 copy; my check agrees: real, boot option plus dom0 S3)
VERDICT X44-0303-02: duplicate X43-0092-02 (r43 copy; my check agrees: real, boot option or firmware)
VERDICT X44-0304-01: duplicate X43-0093-03 (r43 copy; my check agrees: real, boot option only)
VERDICT X44-0306-01: code-note
VERDICT X44-0306-02: duplicate X43-0094-01 (r43 copy of the same capability walk and paths)
VERDICT X44-0306-03: code-note
VERDICT X44-0306-04: code-note
VERDICT X44-0306-05: code-note

# XV-039: verification of the leads in X44-0296 to X44-0306

Reviewer: Claude Opus 5.5 (anthropic), a second model family. All ten reviewer lanes ran on Gemini 4 Neon: every assistant message in their transcripts is `gemini/gemini-4-neon`. The one `anthropic/claude-opus-5-5` entry in each is the background memory reflection, not review work.

Line numbers are r44 (`/srv/lanes/xenwave/trees/r44`) unless marked. "dev-qubes" is `/srv/qubes-lab/repos/xen` at 119f9b8f47 (22 Nov 2026).

## Reach facts used for every lead

| Fact | Where |
|---|---|
| XSM is off, so the dummy policy decides. Every domctl that falls to the default case, and `do_sysctl()`, need `XSM_PRIV`, which only dom0 has. | `xen/.config:83`, `xen/include/xsm/dummy.h`, `domctl.c:550` |
| RTDS is built but not used. The default scheduler is credit2 and Qubes creates no extra cpupool. An RTDS pool needs `XEN_SYSCTL_cpupool_op` from dom0. | `.config:91,96` |
| Qubes boots Xen with `console=none` and no `com1=`, `com2=` or `dbgp=`. So ns16550, the EHCI debug port and the xHCI DbC never register, and `sercon_handle` is -1. | ns16550.c `ns16550_parse_port_config()`, `ehci_dbgp_init()`, `xhci_dbc_uart_init()` |
| Release build: `ASSERT()` compiles to nothing. | `.config:140` (`# CONFIG_DEBUG is not set`) |
| `NR_CPUS=256`, so `cpumask_var_t` is a heap pointer. | `.config:21`, `include/xen/cpumask.h:308-311` |
| S3 suspend and resume start only from dom0 (`XENPF_enter_acpi_sleep`, `XSM_PRIV`). | `platform_hypercall.c` |

None of the 23 leads has a guest-supplied value that reaches it under these defaults, except X44-0299-03, which is already recorded. So nothing here is needs-lab or confirmed-source. Each code-note below still names what breaks, for the tracker or an upstream bug report.

## X44-0296-01 | xen/common/sched/rt.c:768

**Code.** `move_repl_timer()` reads `get_sched_res(old_cpu)->cpupool->res_valid` (rt.c:768). It runs from `rt_deinit_pdata()` (rt.c:796) when the RTDS replenishment timer sits on the CPU being removed. It also runs from `rt_move_timers()` (rt.c:814) when a CPU comes back after S3 (`sched_migrate_timers()`, core.c:1320-1338, called from cpupool.c:1050).

**Defect.** `schedule_cpu_rm()` sets `sr->cpupool = NULL` (core.c:3383) before it calls `sched_deinit_pdata()` (core.c:3391), so the removal path reads through NULL. On resume, `old_cpu` is the CPU that held the timer during suspend, usually one outside the RTDS pool. The mask read there belongs to another pool, or the pointer is NULL for a free CPU. So the timer can end up on a CPU that RTDS doesn't own.

**Reach and effect.** Both paths need dom0: an RTDS pool and its CPU changes for the first, S3 for the second. The first gives a Xen page fault (host crash).

**Newer code and earlier reports.** f294e3abe4 (21 Jul 2026, reviewed by Juergen Gross) makes `move_repl_timer()` take `ops` and use `ops->cpupool`. That fixes both callers, including the resume half that XV-020 didn't spell out. It is on stable-4.22 as 75c4992c38. The code is the same in r44 and r43. XV-020 already has this as V-020-03.

## X44-0296-02 | xen/common/sched/rt.c:1217

**Code.** `runq_tickle()` builds its candidate set in `cpumask_scratch_cpu(smp_processor_id())` (rt.c:1217), the scratch mask of whichever CPU runs the wake-up. It then walks that mask and reads `rt_unit(curr_on_cpu(cpu))` for each CPU in it (rt.c:1230-1246). The callers hold only the RTDS `prv->lock`: `rt_unit_wake()` (rt.c:1349), `rt_context_saved()` (rt.c:1371) and `repl_timer_handler()` (rt.c:1599, lock at 1550).

**Defect.** The scratch mask rule says that the CPU must belong to the scheduler and that the caller must hold that CPU's scheduler lock (private.h:201-206). `vcpu_wake()` runs on the CPU that sends the wake-up. An event channel sent from a domain in a credit2 pool therefore runs RTDS code on a credit2 CPU, without that CPU's runqueue lock. Credit2 code on another CPU of the same runqueue can use the same mask at the same moment: `get_fallback_cpu()` (credit2.c:746-796), `runq_tickle()` (credit2.c:1655), `csched2_res_pick()` (credit2.c:2394-2545) and the migrate path (credit2.c:2660-2666). `rt_dump_unit()` in the same file explains this hazard and avoids it (rt.c:326-333).

**Effect.** The two schedulers write one mask at the same time. RTDS can then pick a credit2 CPU and read that CPU's current unit data as `struct rt_unit`, which ends in a wrong tickle or a wild pointer at `latest_deadline_unit->unit` (rt.c:1256). Credit2 can end with an empty mask and hit `BUG_ON(new_cpu >= nr_cpu_ids)` (credit2.c:2547). Which one happens depends on timing.

**Reach.** This needs an RTDS pool next to another pool, which only dom0 can set up and Qubes never does. In such a setup, guests in other pools drive the wake-ups. So it is a real upstream bug, but not reachable under Qubes defaults.

**Newer code and earlier reports.** Unchanged in dev-qubes (rt.c:1340) and in r43. It dates from 0504233bf7 (2019). There is no earlier report; the XV-020 notes on `runq_tickle` are about credit2's own locking.

## X44-0296-03 | xen/common/sched/rt.c:421

**Code.** `rt_dump()` holds only `prv->lock`. It walks `prv->sdom` and, for each domain, `for_each_sched_unit()` (rt.c:419-425). It passes `rt_unit(unit)` to `rt_dump_unit()`, which dereferences it (rt.c:319-353).

**Defect.** `prv->lock` doesn't protect a domain's unit list. `sched_init_vcpu()` links a new unit (core.c:515, through `sched_alloc_unit()`) before it sets `unit->res` (core.c:582) and `unit->priv` (core.c:584). `sched_destroy_vcpu()` frees `unit->priv` while the unit is still linked (core.c:868), then unlinks and frees the unit (core.c:869, then 396-419). The domain stays on `prv->sdom` through both, because `rt_free_domdata()` runs only from `sched_destroy_domain()`, after all vCPUs are gone.

**Effect.** A NULL `svc` dereference, or reads of a freed `svc` or unit. Either one crashes Xen.

**Reach.** The dump is debug key `r`, from the serial console or `XEN_SYSCTL_debug_keys` (dom0). The racing domain creation and destruction are dom0 domctls. RTDS isn't a default.

**Newer code and earlier reports.** The same code is in dev-qubes (rt.c:456-459) and r43. X44-0295-04 is the same pattern for `null_dump()`. The credit2 copy, which runs under Qubes defaults, is V-039-01.

## X44-0297-01 | xen/common/sched/rt.c:1479

**Code.** `rt_dom_cntl()` reads `rt_unit(d->vcpu[vcpuid]->sched_unit)` under the RTDS `prv->lock` (rt.c:1456 and 1479), and `putinfo` walks `for_each_sched_unit(d)` (rt.c:1428-1433). It drops the lock between vCPUs for the guest copies. The caller, `sched_adjust()`, checks `op->sched_id` against `dom_scheduler(d)` (core.c:2093). It then calls `sched_adjust_dom(dom_scheduler(d))` (core.c:2111) with only the `sched_res` RCU read lock held. It is reached from `do_domctl()` under `domctl_lock` (domctl.c:784).

**Defect.** `sched_move_domain()` (core.c:712-846) runs from `XEN_SYSCTL_cpupool_op` under `cpupool_lock`, not `domctl_lock`. It replaces `d->cpupool` (787), each `v->sched_unit` (802) and `d->sched_unit_list` (805). It frees the old units and their scheduler data at once (core.c:843, then 667-683, `xfree()` at 679), with no grace period.

**Effect.** Use after free of the old units and `svc`. Or, after the swap, RTDS writes its fields into another scheduler's per-unit structure: an overflow for the smaller null and credit structures, and list operations on foreign memory through `q_remove()` and `runq_insert()` (rt.c:1512-1513). The two reads of `dom_scheduler(d)` can also disagree.

**Reach.** Both hypercalls need `XSM_PRIV`, so this is dom0 racing dom0. It also needs an RTDS pool and a second pool.

**Newer code and earlier reports.** dev-qubes only routes `sched_adjust()` through `->ops` (58db743e3b). Its `rt_free_udata()` now takes `prv->lock`, which closes one window, but `sched_move_domain_cleanup()` still frees at once. r43's `rt_dom_cntl()` lacks the extratime refill block (37b49cb48e) but has the same lookups. There is no earlier report. The shared root in `sched_adjust()` is recorded as V-039-02.

## X44-0299-01 | xen/common/vm_event.c:53

**Code.** The first statement of `vm_event_enable()` reads `d->arch.hvm.params[param]` (vm_event.c:53).

**Defect.** The monitor enable path (vm_event.c:702-706) checks neither `is_hvm_domain(d)` nor HAP, unlike paging (653) and sharing (746). `arch_monitor_init_domain()` doesn't check either (arch/x86/monitor.c:25-35). On x86, `d->arch.hvm` shares a union with `d->arch.pv`. For a PV domain the `params` pointer lies past the PV part of the union, so it is zero, and the read goes to address `28 * 8`. The only other x86 reader outside `arch/x86/hvm` is guarded by `is_pv_domain(d) ||` (mm/p2m-basic.c:224-225).

**Effect.** A Xen page fault (host crash) instead of an error, when monitoring is enabled on a PV domain such as a stub domain.

**Reach.** `XEN_DOMCTL_vm_event_op` other than `GET_VERSION` goes through `xsm_domctl(XSM_PRIV)` (domctl.c:550), so only dom0 can call it. Qubes doesn't use vm_event monitoring.

**Newer code and earlier reports.** vm_event.c is the same in dev-qubes. In r43 only `vm_event_resume()` differs. XSA-492 (b4a7c17146, which dropped the `vm_event_control` XSM hook) added no type check. There is no earlier report.

## X44-0299-02 | xen/common/vm_event.c:220

**Code.** `vm_event_disable()` (vm_event.c:184-224) closes the Xen-side event channel (201), unmaps the ring (213), frees the per-vCPU vm_event data (215), and frees `ved` and clears the domain's pointer (220-221). It doesn't wait for notification callbacks already running.

**Defect.** `evtchn_send()` from the ring consumer drops the sender's channel lock (event_channel.c:882). It then calls the Xen notification function (883), here `monitor_notification()` (vm_event.c:551-554). That reads `d->vm_event_monitor` and runs `vm_event_resume()` (553). `vm_event_resume()` checks the ring (371) and loops over responses (375), using `ved`, its lock, the ring page and `v->arch.vm_event`. All of these can be freed or unmapped by a concurrent disable.

**Effect.** Use after free or an access to an unmapped page in Xen.

**Reach.** The monitored guest can't send on the port (event_channel.c:859 refuses Xen-attached ports). The other end is bound by the domain that enabled the ring (`alloc_unbound_xen_event_channel()` with `current->domain`, vm_event.c:89), which is dom0 under Qubes defaults. Disable is a dom0 domctl or `domain_kill()`. So both sides are dom0.

**Newer code and earlier reports.** Unchanged in dev-qubes and r43. X44-0289-02 reports the same race for `v->arch.vm_event` (no verifier verdict yet). X44-0131-02 reports the stub domain's read of `d->vm_event_monitor` in `mem_access_memop()` (XV-014: code-note). One tracker note should cover all three, because the fix is the same: make disable wait for, or exclude, notifications that are already running.

## X44-0299-03 | xen/common/vm_event.c:599

`do_domctl()` looks up `op->domain` before the vm_event `GET_VERSION` shortcut (domctl.c:355-372) and runs `GET_VERSION` without an XSM check (517-519). `vm_event_domctl()` then returns success (599-602). So any guest sees 0 for a domain that exists and -EPERM for one that doesn't. This is exactly V-017-05 in XV-017 (code-note). X44-0018-01 (XV-002) and X43-0012-02 (XV-028) cover the same pre-XSM lookup. It is unchanged in dev-qubes.

## X44-0300-01 | xen/drivers/acpi/pm-op.c:370

**Code.** `do_pm_op()` checks `cpu_online()` (pm-op.c:370) without `get_cpu_maps()`. Its handlers then read `per_cpu(cpufreq_cpu_policy, cpu)` (105, 211, 240) and use it across allocations and guest copies. `get_cpufreq_para()` checks `cpu_num` against `cpumask_weight(policy->cpus)` (117-125) and allocates `max(cpu_num, freq_num)` entries (127-130). It then fills `data[i++]` for every CPU in `policy->cpus` with no bound (132-133).

**Defect.** `cpufreq_del_cpu()` runs at `CPU_DOWN_PREPARE`, while `cpu_online()` is still true (cpufreq.c:935-936), and frees the policy. `cpufreq_add_cpu()` adds CPUs to a shared policy (cpufreq.c:378).

**Effect.** Use after free of the policy, and a heap overflow of `data[]` if the policy gains a CPU between the check and the loop.

**Reach.** `XEN_SYSCTL_pm_op`, CPU hotplug and `XENPF_set_processor_pminfo` are all dom0-only.

**Newer code and earlier reports.** dev-qubes differs only by the dynamic `processor_pminfo[]` (05457c29c0). X44-0307-03 reports the same unlocked policy lifetime and names every pm-op handler. X43-0091-01 and X43-0091-02 are the r43 copies, the second being the unbounded fill (r43 sizes the array by `cpu_num` alone). None of these has a verifier verdict yet.

## X44-0300-02 | xen/drivers/acpi/pmstat.c:106

**Code.** `cpufreq_statistic_init()` always runs `spin_lock_init()` on the CPU's statistics lock (pmstat.c:106). It runs at `CPU_ONLINE` and `CPU_DOWN_FAILED` (cpufreq.c:931-933, then 381) and from `set_px_pminfo()`. At those times the CPU is already online, and the lock may be held by `do_get_pm_info()` or by `cpufreq_statistic_update()` from the governor on a shared policy (the CPU joins `policy->cpus` at cpufreq.c:378 before line 381).

**Effect.** Resetting a held ticket lock lets two holders in. After the original holder unlocks, head is ahead of tail, so the next `spin_lock()` on that lock spins forever.

**Reach.** dom0 hotplug or Px upload, racing a dom0 sysctl or Xen's own governor. It also needs a non-HWP Px driver. No guest value reaches it.

**Newer code and earlier reports.** The same in dev-qubes. X43-0095-06 reports the r43 copy (utility.c:96) and already notes that r44's pmstat.c:106 has it.

## X44-0300-03 | xen/drivers/acpi/pmstat.c:89

**Code.** `cpufreq_statistic_update()` increments `pt[to]` and `trans_pt[from * count + to]` (pmstat.c:90, 94). `cpufreq_residency_update()` adds to `pt[state]` (66). The arrays have `state_count` entries (141, plus the `count * count` array), and neither index is checked.

**Defect.** powernow stores `control & HW_PSTATE_MASK` as the table index (powernow.c:263). That is the hardware P-state number, and powernow passes it as `to` (115, 130). acpi-cpufreq uses the _PSS index (acpi.c:430). A _PSS whose control values are not 0 to count-1 writes past both arrays. The other path is a shared _PSD whose CPUs report different `state_count`.

**Reach.** _PSS and _PSD are firmware data that dom0 uploads with `XENPF_set_processor_pminfo`. No guest value reaches them.

**Newer code and earlier reports.** Unchanged in dev-qubes. X43-0095-03 reports the r43 copy with both triggers. X44-0307-05 reports the shared-_PSD half in r44.

## X44-0301-01 | xen/drivers/char/ehci-dbgp.c:487

**Code.** For an IN transfer, `dbgp_check_for_completion()` stores `ctrl & DBGP_LEN`, a 4-bit field (0 to 15), in `in.chunk` (487), while `dbgp_get_data()` copies at most 8 bytes. `ehci_dbgp_getc()` then shifts `in.buf` by `--in.chunk` bytes (1243), up to 14 bytes in an 8-byte buffer. The buffer is followed by `timeout` and the timer in the static `struct ehci_dbgp` (332-335).

**Effect.** Reads and writes past `in.buf` into the next fields, and garbage console input.

**Reach.** Needs `dbgp=ehci` with the console on it, and a controller that reports more than 8 bytes (the spec allows 8 at most). Hardware only; when active, the controller is hidden from all domains.

**Newer code and earlier reports.** The same in dev-qubes and r43. No earlier report.

## X44-0301-02 | xen/drivers/char/ehci-dbgp.c:1098

**Code.** `ehci_dbgp_setup()` takes the debug port number from HCSPARAMS (1099) and only rejects `n_ports == 0` (1107). `ehci_reset_port()` and `ehci_dbgp_external_startup()` index `port_status[port - 1]` with an unsigned port (806, 816 and others). The retry path shifts by `debug_port - 1` (1149).

**Effect.** A port number of 0, which in EHCI means "no debug port", gives index 0xffffffff: an access about 16 GiB past the one mapped page, so a Xen page fault at boot or on resume. The shift is undefined.

**Reach.** The `dbgp=ehci` boot option and a controller that has the debug capability but reports port 0. Hardware and boot only.

**Newer code and earlier reports.** The same in dev-qubes and r43. No earlier report.

## X44-0301-03 | xen/drivers/char/ehci-dbgp.c:941

The GET_DESCRIPTOR loop accepts any positive length (943). It then copies the endpoint numbers (951-952) from a 4-byte stack descriptor (872) that a reply of 1 to 3 bytes leaves partly unset. The bytes are `u8`, so this gives unspecified endpoint numbers and a debug device that doesn't work, with no memory-safety effect. It needs `dbgp=ehci` and a non-compliant USB debug device. This is a robustness defect in hardware-only code, with no earlier report.

## X44-0301-04 | xen/drivers/char/ehci-dbgp.c:557

**Code.** `dbgp_wait_until_done()` waits for completion into a fresh `u8 pid` (557) and retries on NAK or `DBGP_ERR_BAD`. `dbgp_check_for_completion()` moves the state to idle after a completion unless the state is unsafe (508). In the idle state it returns 0 without writing `*ppid` (454).

**Defect.** If startup runs with the state not unsafe, the first NAK leaves the state idle. Every later round then returns 0 at once without waiting, and tests an unset `pid` (580, 584). The reissued transfer is never waited for. That happens when dom0 calls `PHYSDEVOP_dbgp_op` RESET_DONE without a preceding RESET_PREPARE (1594), or twice in a row (startup ends in the idle state, 993).

**Effect.** Broken retry logic, so the debug port misbehaves. There is no memory-safety effect.

**Reach.** dom0 (`is_hardware_domain`) plus `dbgp=ehci`. Linux sends RESET_PREPARE first.

## X44-0302-01 | xen/drivers/char/ehci-dbgp.c:1568

**Code.** `dbgp_op()` tests `ehci_dbgp.ehci_debug` without the lock (1568). RESET_PREPARE drops the lock and then calls `ehci_dbgp_check_release()` (1591). When nothing has gone through the output buffer, that clears `ehci_debug` without the lock (1405). RESET_DONE runs `ehci_dbgp_external_startup()` with no lock at all (1594).

**Effect.** A second `dbgp_op()` on another dom0 vCPU dereferences the cleared pointer, which crashes Xen. Startup can also race console output.

**Reach.** `PHYSDEVOP_dbgp_op` is for the hardware domain only, and it needs `dbgp=ehci`. dom0-only. No earlier report.

## X44-0303-01 | xen/drivers/char/ns16550.c:619

**Code.** `ns16550_init_postirq()` returns before `init_timer()` for `timer` and `resume_timer` when the IRQ is negative (458-465). `ns16550_resume()` arms `resume_timer` with `set_timer()` when the UART reads back as invalid (619). `set_timer()` on a zeroed timer reaches `activate_timer()`, which runs `list_del()` on a NULL-linked entry (common/timer.c:224-228, include/xen/list.h:181-185). The list ASSERTs are compiled out in this build.

**Effect.** A Xen page fault on S3 resume.

**Reach.** Needs `com1=` or `com2=` with a negative IRQ (or a failed MSI allocation) and the console on that port, a dom0-started S3, and a UART that reads 0xff at wake-up.

**Newer code and earlier reports.** The same in dev-qubes. X43-0092-01 reports the r43 copy.

## X44-0303-02 | xen/drivers/char/ns16550.c:644

**Code.** `ns16550_irq()` returns any positive IRQ (644). `smp_intr_init()` uses it through `irq_to_desc()` and writes `desc->arch.cpu_mask` and `desc->affinity` (arch/x86/smpboot.c:1477-1488). `ns16550_init_postirq()` passes it to `setup_irq()` (543), which calls `desc->handler->startup()` (arch/x86/irq.c:1103-1121). The IRQ comes from the command line or from `PCI_INTERRUPT_LINE` and is never range-checked. Descriptors past `nr_irqs_gsi` are not initialised (irq.c:429-438), so their cpumask and handler pointers are NULL.

**Effect.** A NULL dereference at boot, or a write past `irq_desc[]` for an IRQ at or above `nr_irqs`.

**Reach.** The boot command line or firmware, both trusted. X43-0092-02 reports the r43 copy.

## X44-0304-01 | xen/drivers/char/ns16550.c:1895

`reg-shift=` is taken from the command line without a range check (1809). The sanity checks (1888-1902) don't cover it. Register addresses are `remapped_io_base + (reg << reg_shift)` (132, 153) inside a single fixmap page (408-412). A large or negative shift is undefined and reaches beyond the page at boot. Only the person who writes the boot command line can do this, and they can already point `io-base=` anywhere. X43-0093-03 reports the r43 copy.

## X44-0306-01 | xen/drivers/char/xhci-dbc.c:697

**Code.** `dbc_pop_events()` calls `dbc_alert()`, which is `printk()` (76), for a transfer event that matches neither ring (697). `dbc_pop_events()` runs from `dbc_ensure_running()` (1039) with `port->tx_lock` held: `dbc_uart_poll()` takes it with a trylock (1175), and the putc and flush hooks run inside `serial_puts()`, which holds it (serial.c:211). `printk()` ends in `serial_puts()` on the same port (serial.c:199-231). That takes the same lock, a plain `spinlock_t` (include/xen/serial.h:59).

**Effect.** The CPU deadlocks on its own lock with interrupts off, and the host hangs.

**Reach.** Needs `dbgp=xhci` with the console on it. The event ring is written by the controller. With `share=hwdom` or `share=no` that means hardware and dom0's use of the controller. With `share=yes` a driver domain can write the DMA buffers, but the Xen docs state that "The `share=yes` configuration is not security supported" (docs/misc/xen-command-line.pandoc:743-755).

**Newer code and earlier reports.** Unchanged in dev-qubes. Marek's 9fafd46515, which is Qubes patch 0306 in r44, deliberately avoids printing on this path to prevent recursion, which confirms the hazard. The same in r43 (xhci-dbc.c:701). No earlier report.

## X44-0306-02 | xen/drivers/char/xhci-dbc.c:405

`xhci_find_dbc()` follows capability offsets read from registers (401-409), limited only to 48 steps and never checked against the mapped BAR. `dbc_reset_debug_port()` does the same at boot (819-827). An all-ones read while the device is in D3 or reset jumps up to 256 KiB past a 64 KiB mapping, which gives a page fault. This runs on the runtime re-init path (`dbc_ensure_running()`, when DCE clears) and on resume. X43-0094-01 reports the r43 copy with the same paths. All of it needs `dbgp=xhci`.

## X44-0306-03 | xen/drivers/char/xhci-dbc.c:673

The event loop runs while the next TRB's cycle bit matches (673-712). It has no iteration limit, runs under `tx_lock` with interrupts off, and reads each TRB's fields from DMA memory several times. A producer that keeps writing matching TRBs keeps the CPU in the loop. With `share=hwdom` or `share=no`, the producer is the controller. Only with the unsupported `share=yes` can a driver domain write the ring. So this needs `dbgp=xhci` and is not reachable under Qubes defaults.

## X44-0306-04 | xen/drivers/char/xhci-dbc.c:643

`dbc_rx_trb()` checks the buffer address, the length order and the ring end with `ASSERT()` only (643-648). `rx_len = norm_len - not_transferred` (645) can wrap, but `enq` is masked to the ring (649). So in a release build a bad transfer event moves `enq` within the ring, and stale ring bytes become console input, with no access outside the ring buffer. Under `share=yes` the driver domain can also read the console output buffer and inject console input, which is what the docs warn about. It needs `dbgp=xhci`; the lengths come from hardware, or from the unsupported `share=yes`.

## X44-0306-05 | xen/drivers/char/xhci-dbc.c:861

**Code.** `dbc_enable_dbc()` spins with no timeout until DCE reads 1 (862-863), and `dbc_disable_dbc()` until it reads 0 (889-890). Both run under `tx_lock` from `dbc_ensure_running()`, through `dbc_init_dbc()`, when DCE has cleared, and on resume. The timeout from 9fafd46515 covers only the later DCR wait (873-875).

**Effect.** If the controller stops answering during re-init (reset, D3, memory decode off), the CPU spins forever with interrupts off, and the host hangs.

**Reach.** Needs `dbgp=xhci`. The trigger is hardware, or the domain that shares the controller: dom0 with `share=hwdom`, or a driver domain only with the unsupported `share=yes`. Unchanged in dev-qubes and r43 (866). No earlier report.
