# CHECKLIST: X44-0149 (r44 xen/arch/x86/nmi.c:1-607)

The chunk has no hypercall, no guest handle, no domain or page reference and no guest-supplied size. Its only runtime entry from outside is the NMI vector through `do_nmi()` (xen/arch/x86/traps.c:1941, 1970-1971), and that entry only reaches `nmi_watchdog_tick()` when `nmi_watchdog != NMI_NONE`. Each class below says what was checked and where.

a. Sizes, counts and indices from a guest. Checked `opt_watchdog_timeout` (nmi.c:79, 85; command line, `__init`), `nmi_hz` (nmi.c:38, 204; clamped to at least 1, so the divisions at nmi.c:157 and 292 cannot divide by zero), the `count` computation in `write_watchdog_counter()` (nmi.c:292, 64-bit), `nmi_p6_event_width` (nmi.c:324-331, bounded to [32, BITS_PER_LONG] before the shift at nmi.c:536), the `clear_msr_range()` loops (nmi.c:282-288, constant bounds at nmi.c:305-378) and the `alert_counter` threshold compare (nmi.c:497-498). None of these values come from a guest. The threshold compare counts NMIs of any origin: LEAD X44-0149-01.

b. Guest-controlled array indices without array_index_nospec(). Per-CPU accesses use `this_cpu()`/`per_cpu()` with `smp_processor_id()` or `for_each_online_cpu` (nmi.c:156, 211, 432, 437, 479, 489-509, 587). `cpu_nmi_callback()` takes the CPU number from the CPU notifier chain (nmi.c:427), which only boot, S3 and dom0 sysctl CPU hotplug drive. No guest-controlled index. No leads.

c. Double fetch and guest copies. The chunk has no copy_from_guest, copy_to_guest, __copy_* or guest_handle_okay. `do_nmi_stats()` reads dom0 vCPU0 NMI state (nmi.c:589-596) only to print it. No leads.

d. Locking, RCU, teardown races. `lapic_nmi_owner_lock` (nmi.c:101, 254-257, 269-272) is used only by the uncalled `reserve_lapic_nmi()`/`release_lapic_nmi()`. `self_nmi()` disables interrupts around the ICR write (nmi.c:567-570). `watchdog_disable_count` is atomic (nmi.c:453-468). `do_nmi_stats()` reads `hardware_domain` from a keyhandler with NULL checks (nmi.c:589) and no domain lock, which is a dom0/console-only debug path. Timer setup and kill in `cpu_nmi_callback()` (nmi.c:431-438) follow the CPU notifier order. No leads.

e. Reference counts. The chunk takes no page, domain or grant references (no get_page, get_domain, rcu_lock_domain_by_id). `domain_vcpu()` at nmi.c:589 takes no reference. No leads.

f. Error paths that leave state half-updated. `setup_apic_nmi_watchdog()` resets `nmi_watchdog = NMI_NONE` when no counter was configured (nmi.c:413-418). `setup_p6_watchdog()` returns before writing any MSR when the width is out of range (nmi.c:329-331), and `setup_p4_watchdog()` returns early without PERF_AVAIL (nmi.c:355-356); in both cases `nmi_perfctr_msr` stays 0 and the caller disables the watchdog. `reserve_lapic_nmi()` returns -EBUSY after already setting the RESERVED bit, but it has no callers. No leads.

g. Continuations and preemption. No hypercall and no continuation in the chunk. Loops: `wait_for_nmis()` is bounded by a TSC timeout (nmi.c:157-167, `__init`); `clear_msr_range()` has constant bounds; `do_nmi_stats()` loops over online CPUs. No leads.

h. ASSERT/BUG/panic paths. The chunk has no ASSERT, BUG or BUG_ON. The only crash path is `fatal_trap(regs, 1)` in `nmi_watchdog_tick()` (nmi.c:503), reached only with the watchdog on. Counting non-watchdog NMIs toward it is LEAD X44-0149-01. The SERR/IOCHK `fatal_trap()` calls are in traps.c (1895, 1911), outside this chunk, and the release default `nmi=dom0` (traps.c:63-64) avoids them.

i. Uninitialised data copied to a guest. Nothing in the chunk writes to guest memory. `do_nmi_stats()` prints to the Xen console only. No leads.

j. Compat, PV/HVM/PVH differences, other vCPUs. No compat code (PV32 is off). `do_nmi_stats()` reads `v->arch.nmi_pending` and `async_exception_mask` of dom0 vCPU0, which exist for every domain type (asm/domain.h:41-50). The physical NMI path is the same whichever guest type was running when the NMI arrived. No leads.

k. XSM. The chunk has no xsm_* call. The privileged entries to its code are `XEN_SYSCTL_debug_keys` (xsm_sysctl(XSM_PRIV), xen/common/sysctl.c:45, 133) for the `N` and `n` keys, and dom0 platform ops (S3, microcode) for `watchdog_disable()`/`watchdog_enable()`/`self_nmi()`. A stub domain or driver domain reaches none of them. No leads.

l. XSA history. xsa-history.tsv lists no XSA for xen/arch/x86/nmi.c. Instead I compared with the newest upstream (lab host, QubesOS/xen dev-qubes): upstream dc5a77c6c4 fixes the P6 counter width detection at nmi.c:324, and r44 lacks it. It is host-only and needs the non-default watchdog, so it is recorded in FINDINGS.md under "Other observations", not as a lead. The stuck-test ordering of LEAD X44-0149-01 is unchanged upstream.
