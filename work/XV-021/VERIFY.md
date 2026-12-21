VERDICT X44-0196-01: code-note
VERDICT X44-0199-01: duplicate XEN-KITS-stime2tsc (tracker proofs/xenproject__xen__stime2tsc-overflow)
VERDICT X44-0200-01: code-note
VERDICT X44-0202-01: confirmed-source
VERDICT X44-0202-02: code-note
VERDICT X44-0202-03: code-note
VERDICT X44-0202-04: code-note
VERDICT X44-0204-01: duplicate X44-0041-04

# XV-021: second review of the leads from XF44-0196 to XF44-0205

Reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The ten finder lanes ran only on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon` for every assistant message in their transcripts), so this is a review by another model family. Five lanes had no lead: XF44-0197, XF44-0198, XF44-0201, XF44-0203 and XF44-0205.

Trees: r44 is `/srv/lanes/xenwave/trees/r44` (Xen 4.22.0 with the qubes-vmm-xen `main` queue), r43 is `trees/r43` (4.19.6 rel 9), and dev-qubes is `/srv/qubes-lab/repos/xen` on the lab host at `119f9b8f47` (2026-11-22). Line numbers are r44 unless marked otherwise. The build config is r44 `xen/.config`: `CONFIG_XSM` is not set, so the dummy policy in `xen/include/xsm/dummy.h` decides access.

None of the eight is a security issue under Qubes defaults. Two of them can hurt the host, but only after a configuration that only dom0 can make: X44-0196-01 (a Credit2 cap) and X44-0200-01 (VM introspection).

## X44-0196-01 | xen/common/sched/credit2.c:3259 | a parked unit stays linked on the domain's parked list after it is removed and freed

**Code.** `park_unit()` (credit2.c:1919-1946) sets `_VPF_parked` on the unit's vCPUs and links `svc->parked_elem` on `sdom->parked_units`. Only `unpark_parked_units()` unlinks it (2077). That function runs from `replenish_domain_budget()` (2146-2150), `csched2_context_saved()` (2348) and the cap-off branch of `csched2_dom_cntl()` (3100-3104). `csched2_unit_remove()` (3259-3277) only calls `runq_deassign()`, which sets `svc->rqd = NULL` (1158). It doesn't unlink `parked_elem` and doesn't clear `_VPF_parked`. The other schedulers clean up in the same hook: Credit1 unparks and stops accounting (credit.c:1074-1083), and RTDS removes the unit from both its queues (rt.c:950-954). `sdom->repl_timer` re-arms itself on every run (2153) and is only killed in `csched2_free_domdata()` (3209).

**Defect.** At teardown, `complete_domain_destroy()` frees each unit's `svc` and `sched_unit` through `sched_destroy_vcpu()` (domain.c:1498-1506, core.c:867-869). Only then does it call `sched_destroy_domain()` (domain.c:1514), which kills the timer. A cpupool move has the same order: `sched_move_domain()` removes the units (core.c:780), and `sched_move_domain_cleanup()` frees them (core.c:676-679) before `sched_free_domdata()` (core.c:682). A unit that is still parked leaves a dangling node on `sdom->parked_units`. If the timer then finds budget above zero, `unpark_parked_units()` locks and writes freed `svc` and `sched_unit` memory (2046-2077). After a move, a vCPU that was parked keeps `_VPF_parked`, and nothing in the new pool clears it, because the new pool's `sdom` has no cap and an empty list. A timer run between `domain_unpause()` (core.c:841) and the cleanup also calls `update_load()` and `runq_insert()` with `svc->rqd == NULL` (2073-2074).

**Reach.** The replenish timer runs only for a capped domain. It is first armed when dom0 sets a cap in `csched2_dom_cntl()` (3018-3020). Setting a cap uses `XEN_DOMCTL_scheduler_op`, which falls to the default `XSM_PRIV` rule in `xsm_domctl()` (dummy.h:151-175). Cpupool moves are dom0 sysctls, and `domain_kill()` only moves a domain that isn't in cpupool0 already (domain.c:1336, cpupool.c:393-394). Qubes sets no Credit2 cap and uses one cpupool (its libvirt template has no scheduler or cputune settings), so no qube reaches this under defaults. Once dom0 sets a cap, the guest controls only whether its vCPUs get parked (by using up its budget) and when it shuts down. The teardown case also needs the domain budget to stay at or below zero from the shutdown pause until the vCPUs are freed. A guest is paused for the whole libxl teardown and the timer adds budget every 10 ms, so that window is narrow. It is widest with very small caps, where an overrun takes several periods to repay.

**Effect.** With a cap set by dom0, a timer hit during teardown is a use-after-free in Xen (crash or heap corruption). A dom0 cpupool move of a capped domain with a parked vCPU leaves that vCPU unable to run.

**Why code-note.** The defect is real. Under Qubes defaults only dom0 can create its precondition: a cap, or a cpupool move. Credit2 caps are a supported upstream feature, so the tracker note should say so. A lab run for upstream would need a debug build and a test domain with a 1% cap and several busy vCPUs, destroyed or moved with `xl cpupool-migrate` many times. A teardown hit shows a page fault in `unpark_parked_units()`, or an assertion if `ASSERT(list_empty(&sdom->parked_units))` is added to `csched2_free_domdata()`. A move hit shows the moved vCPU keeping `_VPF_parked` in `pause_flags` (`xl debug-keys q`) and never running again.

**Newer code and r43.** dev-qubes `csched2_unit_remove()` (credit2.c:3257-3275) is unchanged, and `parked_elem` is still only unlinked at line 2077. `git log` of credit2.c shows no related change. xsa-history.tsv has no XSA for credit2.c. In r43, `csched2_unit_remove()`, `csched2_free_domdata()`, `unpark_parked_units()`, `replenish_domain_budget()` and `sched_move_domain()` are identical, and `complete_domain_destroy()` frees in the same order (r43 domain.c:1190-1206).

**Earlier reports.** There is no tracker item. XF44-0195 noticed the same missing unlink for the cpupool-move path as a remark outside its chunk (R/XF44-0195/FINDINGS.md:249, SUMMARY.md:38), not as a LEAD.

## X44-0199-01 | xen/common/timer.c:534 | a far guest timer deadline is converted to a TSC value that wraps into the past

**Code.** `timer_softirq_action()` passes every deadline below `STIME_MAX` to `reprogram_timer()` (timer.c:527-538). In TSC-deadline mode, `reprogram_timer()` writes `stime2tsc(timeout)` to `MSR_IA32_TSC_DEADLINE` (x86/apic.c:1220-1223). `stime2tsc()` (x86/time.c:1179-1199) calls `scale_delta()`, whose `delta <<= scale->shift` (time.c:143) has no overflow check, and then adds `local_tsc` without saturation. The guest chooses the deadline with `VCPUOP_set_singleshot_timer`, which only refuses deadlines in the past (domain.c:2263-2275). The defect sits in `stime2tsc()`/`scale_delta()`; timer.c:534 is the caller.

**Reach and effect.** Any PV, PVH or HVM guest. When the far timer is the earliest one on a pCPU, Xen programs a deadline that has already passed and never retires the timer, so that pCPU takes timer interrupts without end.

**Duplicate.** This is the tracker's `proofs/xenproject__xen__stime2tsc-overflow/README.md` (XEN-KITS-stime2tsc, from EXP-U19-02). It went to security@xenproject.org on 2026-12-16 18:55 UTC (ops/completion-2026-12-12/ACTIONS.md:859). The other guest entries to the same sink (`do_poll()`, `domain_watchdog()`, the periodic timer) are X44-0022-01, which XV-003 judged a duplicate of the same report. dev-qubes is unchanged (timer.c:527-538 and `stime2tsc()`), and r43 has the same code.

## X44-0200-01 | xen/common/wait.c:243 | the waitqueue's hand-made longjmp restores the stack but not the CET shadow stack

**Code.** `__prepare_to_wait()` (wait.c:148-167) copies the stack from `%rsp` up to `cpu_info` into `wqv->stack`. `check_wakeup_from_wait()` (243-248) sets `%rsp` and jumps back into the copy loop, then returns through the restored frames. Neither function saves or restores the shadow stack. When CET shadow stacks are on, every context switch runs `SHADOW_STACK_WORK` (xen/arch/x86/include/asm/current.h:155-171), which unwinds the shadow stack. After the jump, the first `ret` pops a return address that isn't on the shadow stack. That raises a supervisor #CP, and `do_entry_CP()` panics for any #CP raised in Xen.

**Reach.** `wait_event()` has one user, `vm_event_wait_slot()` (vm_event.c:504-511). It runs only when a vm_event ring exists and a vCPU of the target domain finds the ring full (`__vm_event_claim_slot()`, vm_event.c:530-540). Paging and sharing rings aren't built (`.config`:39-40), so only a monitor ring that dom0 sets up with `XEN_DOMCTL_vm_event_op` gets there. Qubes never sets one up. SUPPORT.md:805-807 lists VM introspection as "Supported, not security supported".

**Effect.** On CET-capable hardware (`CONFIG_XEN_SHSTK=y`, `.config`:26), the host panics on the first waitqueue wakeup, once dom0 has enabled introspection for a guest that fills its ring.

**Why code-note.** The defect is real, but only dom0's introspection setup can reach it. It is no security issue under Qubes defaults, nor under Xen's support statement.

**Newer code and r43.** dev-qubes wait.c has only small changes (88009f9edd, 162b97a4bb, da74c951e4), and no commit gives waitqueues shadow-stack handling. r43 `check_wakeup_from_wait()` is identical. r43 `__prepare_to_wait()` differs only in the local `esp` variable added for clang with UBSAN. xsa-history.tsv lists XSA-254 only, which is unrelated. There is no tracker item.

## X44-0202-01 | xen/drivers/char/console.c:885 | a guest's port 0xE9 output can carry its own log-level tags

**Code.** `hvm_print_line()` (x86/hvm/hvm.c:564-599) is registered for every HVM and PVH domain (hvm.c:706). It collects printable bytes and prints each line with `guest_printk(cd, XENLOG_G_DEBUG "%s\n", cons->buf)` (593). `vprintk_common()` formats first (console.c:1017) and then runs `printk_prefix_check()` on the formatted text (1025). That loop accepts any number of `<x>` tags (885-900). A guest line that starts with `<0>` or `<1>` therefore follows `<G><3>` and replaces level 3 with 0 or 1. `is_console_printable()` lets `<`, `>` and digits through (xen/include/xen/console.h:57-60). `d->console` exists for every non-system domain before the handler is registered (domain.c:1007-1009).

**Reach.** Every PVH and HVM qube, by writing a line to port 0xE9. No setting is needed.

**Effect.** Under release defaults the guest upper threshold is 2 and the lower one is 0 (console.c:154-155). A guest's port 0xE9 lines, which release builds never print, then reach Xen's console ring and `xl dmesg` under the shared printk rate limit (907-909), prefixed `(dN)`. Nothing else changes: the text is attributed to the domain and rate-limited. Guests can already use up the shared rate-limit budget through other release-build guest messages, such as the `gprintk(XENLOG_ERR, ...)` lines that `check_segment()` and `arch_set_info_hvm_guest()` print (x86/hvm/domain.c:23-169), reached through the guest's own `VCPUOP_initialise` (domain.c:2159-2163, x86/domain.c:1638).

**Why confirmed-source.** This is string handling with fixed constants. The formatted buffer and the tag loop make the effect certain, so a test would only repeat what the code shows. The impact is a bypass of the log filter only, with no security impact under the Qubes threat model: a tracker note at most.

**Newer code, r43 and earlier reviews.** dev-qubes has the same `printk_prefix_check()` (console.c:891-921) and the same `hvm_print_line()` format (hvm.c:593). r43 has the same format (r43 hvm.c:580) and an identical `printk_prefix_check()`. Xen relies on tags parsed after formatting on purpose elsewhere: `printk(XENLOG_GUEST "%s" ..., relaxed ? XENLOG_WARNING : XENLOG_ERR)` in drivers/passthrough/vtd/iommu.c:2882-2885. So a fix belongs where guest text is printed, not in the parser. Earlier reviews of `hvm_print_line()` checked only its buffer bounds: XF44-0035 LEDGER.tsv row 24, XV-004 SPOTCHECK.tsv:24 and ENTRY-XEN-20261217 reviews.md:30.

## X44-0202-02 | xen/drivers/char/console.c:1289 | the printk rate limiter refills a full burst when the time it read is older than the last one

**Code.** `__printk_ratelimit()` reads `NOW()` (1282) before it takes `ratelimit_lock` (1288), then computes `toks += ms - last_msg` (1289) on unsigned values. Suppose a caller with an older `ms` gets the lock after a caller with a newer one, while `toks` is smaller than the difference. Then `toks` wraps and is clamped to the full burst (1291-1292), and `last_msg` moves back.

**Reach.** `vprintk_common()` serialises printk callers with `console_lock` (1014). Callers of `printk_ratelimit()` on the IOMMU and PCI fault paths aren't serialised that way, and `NOW()` can differ slightly between CPUs. No domain chooses the timing. It takes two callers on different CPUs within a few nanoseconds of a millisecond boundary while the bucket is empty.

**Effect.** Each such inversion lets one extra burst of at most 10 rate-limited lines into Xen's console log. Nothing changes beyond log volume.

**Why code-note.** This is a real arithmetic defect, but its only effect stays inside Xen's own log, and no guest-chosen value reaches it, so it doesn't meet the needs-lab bar.

**Newer code and r43.** dev-qubes 73d23cc1f0 (2026-11-17) rewrote the update as `elapsed = ms - last_msg` in `unsigned int`, refilling to the limit whenever `elapsed >= limit - toks`. Any backward step now refills the whole burst, whatever `toks` holds, so the weakness is still there and slightly wider. r43 has the same unsigned subtraction (r43 console.c:1210-1252, with different integer types). No earlier report.

## X44-0202-03 | xen/drivers/char/console.c:435 | the console ring dump copies without a lock and without a bound on its buffer

**Code.** `conring_flush()` (422-451) allocates `PAGE_SIZE << get_order_from_bytes(conring_size + 1)` bytes (428-429). It then copies from `conringc` until it catches up with `conringp`, re-reading `conringp` on every pass, never comparing `sofar` with the buffer size, and without `console_lock` (433-444). If writers append more than a whole ring while the loop runs, `memcpy(buf + sofar, ...)` writes past the buffer. `read_console_ring()` with `clear` set takes `conringc` from its earlier snapshot of `conringp` (408). That can leave `conringc` more than `conring_size` behind until the next `conring_puts()` repairs it (370-371).

**Reach.** The runtime caller is the `w` debug key (`conring_dump_keyhandler()`, 453-461), reached through the dom0-only `XEN_SYSCTL_debug_keys` or from the serial console. The other call (1135) runs once at boot in `console_init_preirq()`. No guest reaches either. Writers would also have to outrun a memcpy loop by a whole ring (at least 16 KiB), while guest messages are rate-limited.

**Effect.** In principle a xenheap overflow, during a dump that dom0 requests while Xen logs extremely heavily.

**Why code-note.** Only dom0, or someone at the serial console, can trigger it.

**Newer code and r43.** dev-qubes has the same loop (console.c:422-446; 476625c50d changed only the integer types). r43 has the same loop inside `dump_console_ring_key()` (r43 console.c:426-461). No earlier report.

## X44-0202-04 | xen/drivers/char/console.c:847 | concurrent CONSOLEIO_read calls can move the serial consumer index past the producer

**Code.** The `CONSOLEIO_read` loop (847-862) reads and advances the global `serial_rx_cons` without a lock. Two concurrent readers can both add the same `len`, which leaves `serial_rx_cons` ahead of `serial_rx_prod`. On the next pass, `len = serial_rx_prod - serial_rx_cons` wraps, and `idx + len` can wrap below `SERIAL_RX_SIZE` (851-852). `copy_to_guest_offset()` (855) then reads past the 128-byte `serial_rx_ring` (501), up to `count` bytes.

**Reach.** `xsm_console_io()` (dummy.h:257-268) allows `is_console` domains and otherwise requires XSM_PRIV. `is_console` is only set in `xen/common/device-tree/dom0less-build.c:906`, which the Qubes build doesn't compile (NB in scope.tsv). So only dom0 gets here. It also needs serial input, but under Qubes' default `console=none` the ring stays empty. And it needs two concurrent readers.

**Effect.** Dom0 reads Xen memory past the array, or Xen faults. Dom0 is trusted.

**Why code-note.** Only dom0 can trigger it.

**Newer code and r43.** dev-qubes is unchanged (console.c:848-874). r43 `do_console_io()` is identical. No earlier report.

## X44-0204-01 | xen/include/xen/iocap.h:46 | revoking a domain's last I/O range calls memory_type_changed() exactly when it returns at once

**Code.** After the removal, `iomem_deny_access()` (iocap.h:35-49) calls `memory_type_changed(d)` only if `!cache_flush_permitted(d)` (40). `memory_type_changed()` starts with `if ( cache_flush_permitted(d) && ...` (x86/hvm/mtrr.c:791), so `p2m_memory_type_changed()` never runs on that transition. EPT entries computed while the domain held I/O resources keep their guest-influenced memory types instead of going back to forced WB (`epte_get_entry_emt()`, x86/mm/p2m-ept.c:508-517). `ioports_deny_access()` (xen/arch/x86/include/asm/iocap.h:38-48) has the same dead call.

**Reach.** The runtime callers are `XEN_DOMCTL_iomem_permission`, `XEN_DOMCTL_ioport_permission` and the remove path of `XEN_DOMCTL_ioport_mapping` (x86/domctl.c:234-259 and 755-781), all XSM_PRIV. The rest run at boot. The path also needs a domain without an IOMMU, which Qubes doesn't use for passthrough.

**Effect.** The affected domain keeps non-WB memory types on its own RAM. No other domain is affected.

**Duplicate.** X44-0041-04 (R/XF44-0041/FINDINGS.md:274-319) already describes these dead calls ("Dead no-op calls in iomem_deny_access() and ioports_deny_access()", line 318), and XV-005 judged it code-note (R/XV-005/VERIFY.md:21, with the iocap.h callers named in its VARIANTS.md:55). The ioports copy is X44-0179-02 (R/XF44-0179/FINDINGS.md:105). My own reading puts it at the same level, code-note. dev-qubes is unchanged (iocap.h:35-49, mtrr.c:789-792). r43 has the same calls, and its `memory_type_changed()` test (`is_iommu_enabled(d) || cache_flush_permitted(d)`, r43 mtrr.c:781) is false on that path as well.
