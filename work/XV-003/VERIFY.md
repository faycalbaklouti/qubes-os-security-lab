VERDICT X44-0021-01: code-note
VERDICT X44-0021-02: confirmed-source
VERDICT X44-0022-01: duplicate XEN-KITS-stime2tsc (tracker proofs/xenproject__xen__stime2tsc-overflow, bug report mailed to security@xenproject.org on 16 Dec 2026)
VERDICT X44-0026-01: code-note
VERDICT X44-0026-02: code-note
VERDICT X44-0027-01: code-note
VERDICT X44-0027-02: code-note
VERDICT X44-0027-03: code-note
VERDICT X44-0027-04: refuted
VERDICT X44-0027-05: code-note
VERDICT X44-0027-06: code-note
VERDICT X44-0027-07: code-note
VERDICT X44-0027-08: code-note
VERDICT X44-0027-09: code-note
VERDICT X44-0027-10: code-note

# XV-003: second review of the leads from XF44-0021 to 0027, 0286, 0290 and 0298

Second reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The first reviewers' transcripts show Gemini 4 Neon (`gemini/gemini-4-neon`) for every assistant message. Lanes XF44-0023, 0024, 0025, 0286, 0290 and 0298 noted no leads.

Code read: the r44 tree (Xen 4.22.0 plus the qubes-vmm-xen `main` queue, `/srv/lanes/xenwave/trees/r44`), with r43 (Xen 4.19.6, `release4.3` rel 9) compared function by function, and the QubesOS/xen `dev-qubes` branch at `119f9b8f47` (22 Nov 2026) on the lab host as the newer code. Line numbers are r44 unless stated.

Qubes defaults assumed for reach: the Xen command line `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` (no `vpmu=`, no `iommu=intpost`, no `sched-gran=`), credit2 as the scheduler, XSM off, PV32 and shadow paging off, a release build (`# CONFIG_DEBUG is not set`, so `ASSERT()` is compiled out). AppVMs are PVH, sys-net and sys-usb are HVM with PCI devices assigned, and stub domains are PV with one vCPU (`tools/libs/light/libxl_dm.c:2085`).

How the verdicts were set: ten of the twelve code-notes are real defects that no domain can reach until dom0's administrator turns on a non-default boot option (`vpmu=` for nine of them, `iommu=intpost` for X44-0021-01). I filed them as code-notes because "only dom0 can trigger" is the closest definition, and each section below says what the defect would do with the option on. No lead needed a lab test, because no guest-supplied value reaches a defect with an unknown effect under the Qubes defaults.

None of these functions changed in dev-qubes: the hunks in their files are type renames, printk format specifiers and unrelated functions (`tmp/DEVQ-DIFF.txt`). The r43 bodies are the same except where noted. Neither xsa-history.tsv nor the public XSA list (checked on 21 Dec, newest XSA-552) has an advisory for any of them. The only related one, XSA-163, says vPMU is not security supported.

## X44-0021-01 | xen/common/sched/core.c:1429 | a blocking call that aborts leaves the vCPU on the posted-interrupt blocking list

What the code does. `vcpu_block()` sets `_VPF_blocked`, calls `arch_vcpu_block(v)` (core.c:1429), and if `local_events_need_delivery()` is true it clears `_VPF_blocked` and returns (core.c:1432-1435). `do_poll()` calls `arch_vcpu_block(v)` (core.c:1468) and every early exit (core.c:1487-1488, 1493-1494, 1496-1501) goes to `out:`, which clears the poll bit and `_VPF_blocked` but doesn't undo the hook (core.c:1516-1520). On x86 `arch_vcpu_block()` calls `d->arch.hvm.pi_ops.vcpu_block` when it is set (hvm.h:815-820). That hook is `vmx_vcpu_block()`, which puts `v->arch.hvm.vmx.pi_blocking.list` on the per-CPU `vmx_pi_blocking` list and points the descriptor's notification vector at `pi_wakeup_vector` (vmx.c:101-133). The undo, `vmx_pi_do_resume()` → `vmx_pi_unblock_vcpu()`, only runs on VM entry (vmx.c:4944-4945). An entry that is already on a list is detected only by `ASSERT(old_lock == NULL)` (vmx.c:111-119), which a release build drops, and the same node is added again with `list_add_tail()` (vmx.c:121-122).

The defect. Two hook calls can happen without a VM entry in between. `do_multicall()` runs the next entry unless `hypercall_preempt_check()` sees a pending softirq or a pending event (multicall.c:54-57, sched.h:954-957). A `SCHEDOP_poll` whose port number is invalid makes `evtchn_port_poll()` return `-EINVAL` (event.h:290-307), and one whose port list faults returns `-EFAULT`. Neither leaves an event pending, so the next entry (`SCHEDOP_poll` or `SCHEDOP_block`, both in the hvm64 table, hypercall-defs.c:245 and 267) calls `vmx_vcpu_block()` again while the node is still listed. The `vcpu_block()` exit on a pending event is normally caught by the preemption check, unless another vCPU of the guest clears its own pending flag in between.

Effect. If the node is the list's tail, which it is when nothing else was added on that CPU between the two calls, the second `list_add_tail()` leaves `node->next == node->prev == node` while the previous entry still points at it. `pi_wakeup_interrupt()` walks the list in interrupt context with the list lock held (vmx.c:2922-2951). If the node's ON bit is clear, the walk loops forever. If it is set, `list_del()` poisons the node (list.h:181-188), and the next step dereferences `LIST_POISON1/2` (0x00100100, 0x00200200), which is a fatal page fault in Xen. After the domain is destroyed, its neighbour on the list still points into the freed `struct vcpu`. The result is a host hang or crash, or a stale pointer, on any CPU where a vCPU using posted interrupts blocks.

Reach. None under Qubes defaults. The hook is installed only by `vmx_pi_hooks_assign()`, which returns at once unless `iommu_intpost` is set (vmx.c:315-320). `iommu_intpost` defaults to false (drivers/passthrough/x86/iommu.c:58), the documentation says it "is disabled by default due to some corner cases in the implementation" (docs/misc/xen-command-line.pandoc:1592-1598), and the Qubes command line doesn't set it. With `iommu=intpost` on VT-d hardware with posted interrupts, an HVM domain with an assigned device (sys-net, sys-usb) reaches it with two `SCHEDOP_poll` entries in one multicall.

Newer code and earlier reports. The code is unchanged in dev-qubes and identical in r43. The tracker has no earlier report: `vmx_vcpu_block`, `pi_blocking` and `arch_vcpu_block` appear only in this wave's own records.

Why code-note. The effect would be host-wide, but only after the administrator enables an option the project documents as unfinished. If that configuration ever matters, a test on VT-d posted-interrupt hardware would look for a CPU stuck in `pi_wakeup_interrupt()` or a Xen page fault at 0x00100100 or 0x00200200 after such a multicall.

## X44-0021-02 | xen/common/sched/core.c:1054 | the urgent-vCPU count is moved to the CPU picked, but credit2 places the unit on the next CPU

What the code does. `sched_unit_move_locked()` moves one count of `per_cpu(sched_urgent_count)` from `unit->res->master_cpu` to `new_cpu` for every urgent vCPU of the unit (core.c:1041-1061), then calls the scheduler's migrate hook. Under credit2, the Qubes default, `csched2_unit_migrate()` calls `migrate()` when `new_cpu` is in another runqueue (credit2.c:2885-2909). `migrate()` places a unit that isn't running on `cpumask_cycle(trqd->pick_bias, ...)` (credit2.c:2659-2667). Just before that, `csched2_res_pick()` stored `new_cpu` itself in `pick_bias` (credit2.c:2419-2422 and 2545-2546), so `cpumask_cycle()` returns the CPU after `new_cpu` whenever the target runqueue has two or more CPUs in the unit's affinity. `v->processor` then names a CPU that never got the count. With the non-default `sched-gran=core` or `socket`, the same loop charges every vCPU of the unit to `master_cpu`, although `sched_set_res()` gives each vCPU a different sibling (private.h:148-160).

The defect. A later wake (`vcpu_urgent_count_update()`, core.c:242-249) or vCPU destruction (`sched_destroy_vcpu()`, core.c:857-858) decrements `per_cpu(sched_urgent_count, v->processor)`. `new_cpu` keeps +1 and the CPU the vCPU really landed on goes to -1.

Reach. Any guest vCPU blocked in `SCHEDOP_poll` is urgent (core.c:250-258); Linux guests use this for their PV spinlocks. The bug needs that vCPU's unit to finish a cross-runqueue move in `sched_unit_migrate_finish()` (core.c:1110-1204), for example after credit2's `balance_load()` asked a running unit to move (credit2.c:2639-2647). That needs at least two credit2 runqueues: more than one socket, or more than 16 CPUs in one socket (`sched_credit2_max_cpus_runqueue`). On such hosts it happens in normal operation under the defaults.

Effect. The count is read only by the two cpuidle drivers, which hold a CPU at C1 while it is non-zero, either way (`sched_has_urgent_vcpu()`, sched.h:1110-1113; acpi/cpu_idle.c:704; cpu/mwait-idle.c:1053). Both CPUs stay out of deep C-states until they go offline and online again (the reset at core.c:2828). The cost is power and wake latency only: no crash, and no data crosses a domain boundary.

Newer code and earlier reports. The code is unchanged in dev-qubes and identical in r43, and the tracker has nothing on it.

Why confirmed-source. The defect, the path and the only effect all follow from the lines above, and a test would only show a counter value that nothing but cpuidle reads. This is not a security issue. Under the 14 Dec rule for non-security findings it is worth a tracker note at most. The same drift also happens without this function (V-003-01, V-003-02).

## X44-0022-01 | xen/common/sched/core.c:1509 | poll, watchdog and periodic timers accept far-future expiry times that overflow stime2tsc()

What the code does. `do_poll()` arms `v->poll_timer` at the guest's absolute `sched_poll->timeout` (core.c:1508-1509). `domain_watchdog()` arms `d->watchdog_timer[id]`, which lives on CPU 0 (core.c:1621), at `NOW() + SECONDS(timeout)` for a `uint32_t` timeout (core.c:1575, 1596). `VCPUOP_set_periodic_timer` accepts periods up to `STIME_DELTA_MAX` (2^62 - 1 ns, common/domain.c:2238-2244), and `vcpu_periodic_timer_work_locked()` arms the timer at `last_event + period` or `now + period` (core.c:2152-2162). None of them limits how far ahead the timer may be, unlike `do_set_timer_op()` (core.c:2053-2069). `timer_softirq_action()` programs the earliest timer of the CPU with no upper bound (timer.c:527-538). With the TSC-deadline timer, `reprogram_timer()` writes `stime2tsc(deadline)` (apic.c:1220-1223). `stime2tsc()` hands the delta to `scale_delta()`, which shifts it left by the reciprocal scale's shift before multiplying (time.c:136-151, 1179-1199). The shift is +2 for a TSC of 2-4 GHz and +3 for 4-8 GHz, so a delta of 2^(64 - shift) ns or more wraps to a deadline in the past.

Reach. Every guest has `SCHEDOP_poll`, `SCHEDOP_watchdog` and `VCPUOP_set_periodic_timer`. The poll timeout and the periodic timer, whose expiry is 2^62 - 1 ns plus the time since the CPU's last calibration, cross the 2^62 limit for shift +2. The watchdog maximum, 4,294,967,295 s (about 2^61.9 ns), crosses only the 2^61 limit, so only on hosts whose TSC runs at 4 GHz or more.

Effect. When the far timer is the earliest on its CPU, the deadline fires at once, the timer stays queued, and the same past deadline is written again. `TIMER_SOFTIRQ` runs before `SCHEDULE_SOFTIRQ` and `TIME_CALIBRATE_SOFTIRQ`, so the CPU stops scheduling.

Duplicate. The sink is the `stime2tsc()` overflow that is already proven (tracker `proofs/xenproject__xen__stime2tsc-overflow`, first published in commit `6c56d05b5e2e`), judged as XEN-KITS-stime2tsc in `work/XEN-KITS-PUBLIC/VERDICTS.md`, and mailed to security@xenproject.org on 16 Dec 2026 as "x86/time: a far single-shot timer can stop scheduling on a host CPU" (`ops/completion-2026-12-12/ACTIONS.md:859`). That record's evidence already lists `SCHEDOP_poll` as another caller (`work/XEN-KITS-PUBLIC/council/evidence-stime2tsc.md:106-107, 150`). The watchdog and periodic-timer callers aren't named there, but the saturating `stime2tsc()` fix in the same proof folder covers them. If that report gets a follow-up, these two callers can be added to it, and they need no item of their own. `stime2tsc()`, `scale_delta()` and `timer_softirq_action()` are unchanged in dev-qubes. r43 has the older `stime2tsc()` body with the same unchecked shift.

## X44-0026-01 | xen/arch/x86/cpu/mcheck/vmce.c:111 | the vMCE bank index is bounds-checked without a speculation barrier

What the code does. For MSRs 0x400-0x47f, `vmce_rdmsr()` and `vmce_wrmsr()` call `bank_mce_rdmsr()` and `bank_mce_wrmsr()` when `mce_bank_msr()` finds the MSR below `MCx_CTL(mcg_cap count)` (mce.h:165-172, vmce.c:221). The bank is `(msr - MSR_IA32_MC0_CTL) / 4`, and the STATUS, ADDR and MISC cases touch `v->arch.vmce.bank[bank]` only when `bank < GUEST_MC_BANK_NUM`, which is 2 (vmce.c:95, 108-136, 237, 248-273). Architecturally the index is always in range. Neither check uses `array_index_nospec()` or `evaluate_nospec()`.

Reach. Every HVM, PVH and PV guest, under the defaults, with RDMSR or WRMSR of 0x408-0x47f.

Effect. Only if both bound checks (`mce_bank_msr()` and `bank < 2`) are mispredicted can a load read as far as bank 31, about 1 KB past the array, inside the caller's own `struct vcpu`. The loaded value only feeds a branch (`if ( *val )` before a printk) and a store to the caller's result, and no load depends on it, so this function has no cache-based way to pass it on. The write side stores only zero, and only when the bound check really passes.

Newer code and earlier reports. The code is unchanged in dev-qubes and identical in r43. EXP-U26 reviewed these functions for architectural bounds and found them bounded (`work/EXP-U26/notes/04-vmce-mca.md:13-14`, `covered-clean.md:126-127`), without considering speculation.

Why code-note. There's no architectural defect, and the speculative read stays inside the calling vCPU's own structure with no dependent load. It is a hardening gap like V-003-03.

## X44-0026-02 | xen/arch/x86/cpu/mcheck/vmce.c:536 | unmmap_broken_page() would hit BUG_ON() for a page mapped as mmio_direct

What the code does. `unmmap_broken_page()` accepts `p2m_mmio_direct` in `P2M_UNMAP_TYPES` (vmce.c:502-506) and passes the queried type as the old type to `p2m_change_type_one(d, gfn, pt, p2m_ram_broken)` (vmce.c:532-536). `p2m_change_type_one()` starts with `BUG_ON(p2m_is_special(ot) || p2m_is_special(nt))` (p2m.c:829), and `p2m_mmio_direct` is one of the special types (p2m.h:151-153). So the `mmio_direct` branch would crash Xen if it were ever taken. In addition, `ASSERT(mfn_eq(r_mfn, mfn))` (vmce.c:535) is compiled out of release builds, so a stale M2P entry would retype the gfn of a different frame.

Reach. The only caller is `mc_memerr_dhandler()` (mcaction.c:88). It runs from the machine-check softirq, either for a real memory error or for dom0's `XEN_MC_inject_v2` (XSM_PRIV). The gfn comes from the M2P entry of the failed frame, which must be owned by `d`. A guest can't choose the frame or the type, and can't cause the machine check. In normal configurations no guest-owned RAM frame is mapped as `mmio_direct` in its owner's p2m; dom0's own `XEN_DOMCTL_set_broken_page_p2m` filters with `p2m_is_ram()` (domctl.c:1135-1136).

Effect. A host crash (`BUG()`), but only from hardware or dom0.

Newer code and earlier reports. `unmmap_broken_page()` and `p2m_change_type_one()` are unchanged in dev-qubes. r43 differs only in the HAP test (`!paging_mode_hap(d)` rather than `paging_mode_shadow(d)`). EXP-U26 already classified this function as reached only from the host MCE softirq or dom0's injection (`covered-clean.md:137`).

Why code-note. Only dom0 or the hardware can reach it.

## The vPMU leads (X44-0027-01 to X44-0027-10): common reach

All ten leads in `vpmu.c` and `vpmu_amd.c` need the vPMU, which is off by default. `opt_vpmu_enabled` starts at 0 and `vpmu_mode` at `XENPMU_MODE_OFF` (vpmu.c:35-36), and only the `vpmu=` boot option turns them on (vpmu.c:45-85). With the vPMU off, `do_xenpmu_op()` returns `-EOPNOTSUPP` before reading anything (vpmu.c:649-650), `vpmu_lvtpc_update()` and `vpmu_do_msr()` return at once (vpmu.c:92-93, 115-118), and `VPMU_INITIALIZED` is never set (vpmu.c:413-414), so the interrupt, load and save paths return early too. The Qubes command line doesn't set `vpmu=`, and SUPPORT.md lists vPMU as "Supported, Not security supported" (SUPPORT.md:869-880, XSA-163).

With `vpmu=1`, HVM and PVH vCPUs get a vPMU when they are created. PV domains, including Qubes' one-vCPU Linux stub domains, can call `XENPMU_init`, `finish`, `lvtpc_set` and `flush` (XSM_HOOK, xsm/dummy.h:694-708). The sections below judge the code with `vpmu=1`. A real defect there is a code-note, because only dom0's administrator can make it reachable.

dev-qubes changes nothing relevant in `vpmu.c` (two printk format specifiers and one field rename) and nothing at all in `vpmu_amd.c`. r43 has the same code, and its AMD write path also calls `acquire_pmu_ownership()`.

## X44-0027-01 | xen/arch/x86/cpu/vpmu.c:526 | finishing the vPMU of the running vCPU saves the context on the CPU it last left, not the one it runs on

What the code does. `vpmu_arch_destroy()` unloads a loaded context by running `vpmu_save_force()` on `vpmu->last_pcpu` (vpmu.c:526-528). `last_pcpu` is written only by `vpmu_save()` when the vCPU is descheduled (vpmu.c:362), and `vpmu_load()` never updates it (vpmu.c:375-396). When a PV vCPU calls `XENPMU_finish` on itself, `pvpmu_finish()` doesn't pause it (vpmu.c:624-625). The context is then loaded on the current CPU, while `last_pcpu` still names the CPU the vCPU last left. `vpmu_save_force()` runs on that other CPU. On AMD it starts by writing 0 to every event-select MSR there (vpmu_amd.c:280-282), which stops the counters of whichever vCPU is running there. It then reads that CPU's counters into a context that `amd_vpmu_destroy()` frees right afterwards (vpmu_amd.c:414-426). The caller's own counters on its current CPU are never stopped, and once `VPMU_CONTEXT_ALLOCATED` is cleared `vpmu_save()` no longer touches them at deschedule (vpmu.c:359-360). This second cross-CPU call also lacks the `cpu_online()` check that the first one has (vpmu.c:517 against 526-528). If dom0 had taken `last_pcpu` offline while the context was loaded elsewhere, the caller would wait forever for an IPI to a CPU that is gone.

Reach. `vpmu=1`, and a PV domain calling `XENPMU_finish` on its own vCPU after that vCPU moved between CPUs. A Qubes stub domain qualifies. The offline case also needs dom0 to take a CPU offline.

Effect. Another vCPU's AMD counters stop counting until its next context switch, and the caller's counter programming keeps running on its CPU after its context is gone. The offline case would hang the caller with the cross-CPU call lock held.

## X44-0027-02 | xen/arch/x86/cpu/vpmu.c:507 | destroying a vPMU whose context was never allocated leaves VPMU_INITIALIZED set

What the code does. `vpmu_arch_destroy()` returns at once when `VPMU_CONTEXT_ALLOCATED` is clear (vpmu.c:507-508). The arch destroy hook, which ends in `vpmu_clear()` (vpmu_intel.c:802-813, vpmu_amd.c:414-426), then doesn't run, and `VPMU_INITIALIZED` stays set. On Intel an HVM vCPU gets `VPMU_INITIALIZED` when it is created (vpmu.c:436), but its context only on its first PMU MSR access (vpmu_intel.c:503-505). `domain_cpu_policy_changed()` calls `vpmu_destroy()` for every vCPU of an Intel domain whose CPUID policy has `pmu_version == 0` (x86/domain.c:455-463), which is how a toolstack that hides the PMU from a guest disables its vPMU. For a guest that hasn't touched a PMU MSR yet, this leaves `VPMU_INITIALIZED` set, while `put_vpmu()` drops the vCPU from `vpmu_count` (vpmu.c:464-483). The guest's next PMU MSR access passes the check in `vpmu_do_msr()` (vpmu.c:121) and allocates and loads a context. The guest gets a working vPMU despite its CPUID, and `vpmu_count` no longer counts it, so dom0 may change the vPMU mode or features while the guest uses it (vpmu.c:692-695, 728-729).

Reach. `vpmu=1` on Intel, for a guest whose CPUID policy has `pmu_version` 0.

Effect. The guest regains PMU access that its configuration removed, and dom0's mode accounting is off by one. Nothing crosses into another domain.

## X44-0027-03 | xen/arch/x86/cpu/vpmu.c:92 | a guest's LVTPC write reaches the physical LVTPC in every mode, including dom0's system-wide profiling

What the code does. Every write by an HVM or PVH guest to its virtual LVTPC calls `vpmu_lvtpc_update()`, which writes `PMU_APIC_VECTOR` with the guest's mask bit to the physical LVTPC (vpmu.c:97-102). It checks only `vpmu_mode != XENPMU_MODE_OFF`, not `XENPMU_MODE_ALL` and not `VPMU_INITIALIZED`. `vpmu_do_msr()` hides the PMU MSRs from guests in `XENPMU_MODE_ALL` (vpmu.c:115-118), but the LVTPC write still goes through. The vector is fixed, and the guest chooses only the mask bit.

Reach. `vpmu=1` plus dom0 switching to `XENPMU_MODE_ALL` (XSM_PRIV) to profile the whole host. A smaller case exists in SELF mode: a vCPU whose vPMU failed to initialise can leave the physical mask set or clear. A next vCPU whose vPMU isn't running then doesn't reset it, because `vpmu_load()` writes LVTPC only for running contexts (vpmu.c:384-389).

Effect. A guest can mask the PMU interrupt of the CPU it runs on, so dom0's system-wide profiler loses samples there. The vector always stays Xen's, and there is no other effect.

## X44-0027-04 | xen/arch/x86/cpu/vpmu.c:389 | vpmu_load() unmasks LVTPC before loading the context

The claim checked. `vpmu_load()` writes the saved LVTPC before calling the arch load (vpmu.c:389-391), with interrupts enabled on both callers (context switch, x86/domain.c:2234-2235; `XENPMU_flush`, vpmu.c:772-773). A PMU interrupt in that window could save the previous owner's counters into this guest's shared page, or mix up the flags.

Why there is no defect. A PMU interrupt needs a running counter that overflows, and every save stops the counters before anything else. `amd_vpmu_save()` zeroes the event selects first (vpmu_amd.c:280-282). `core2_vpmu_save()` zeroes `GLOBAL_CTRL` for PV vCPUs (vpmu_intel.c:282-283), and for VMX vCPUs `GLOBAL_CTRL` is 0 in the host load list whenever the guest isn't running (vpmu_intel.c:443-450). `vpmu_save()` runs for the previous vCPU on every context switch before the next load (x86/domain.c:2188, before 2235). The interrupt path itself saves and stops the counters before `XENPMU_flush` reloads (vpmu.c:204-206). So on every path that reaches `vpmu_load()`, no counter is running in the window, and none can overflow. The one state with counters left running and no saved context comes from X44-0027-01, and it is recorded there.

## X44-0027-05 | xen/arch/x86/cpu/vpmu.c:600 | XENPMU_init returns success after the arch init failed and keeps the guest page mapped

What the code does. `pvpmu_init()` maps the guest page and stores it in `v->arch.vpmu.xenpmu_data` (vpmu.c:581-606). It then calls `vpmu_arch_initialise()`, and on failure it only calls `put_vpmu()` and still returns 0 (vpmu.c:608-613). The guest is told the call worked. The page stays mapped and referenced until `XENPMU_finish` or vCPU destruction (`vpmu_cleanup()`, vpmu.c:535-556). `VPMU_AVAILABLE` is gone, so a retry gets `-ENOENT`.

The race part of the claim. `pvpmu_init()` can target another vCPU of the caller's domain without pausing it. That vCPU's vPMU paths all wait for `VPMU_INITIALIZED` or `VPMU_CONTEXT_ALLOCATED` (vpmu.c:121, 187, 359, 380), and the initialiser sets those last, after the context is complete (vpmu_amd.c:489-500, vpmu_intel.c:471-481, vpmu.c:435-436). The shared-page pointer changes only under `vpmu->vpmu_lock`, which `pvpmu_finish()` also takes. I found no lost update with an effect.

Reach. `vpmu=1` and a PV domain.

Effect. A wrong return code, and a page mapping held until finish. Both stay within the caller's own domain.

## X44-0027-06 | xen/arch/x86/cpu/vpmu.c:572 | the guest's vCPU number indexes d->vcpu[] without a speculation barrier

What the code does. `pvpmu_init()` and `pvpmu_finish()` check `params->vcpu` against `d->max_vcpus`, then load `d->vcpu[params->vcpu]` and use the pointer (vpmu.c:572-576, 620-627), with no `array_index_nospec()`. Xen's helper for exactly this case, `domain_vcpu()`, clamps the index (sched.h:1091-1097), and `do_vcpu_op()` uses it (x86/domain.c:1678).

Reach. `vpmu=1` and a PV domain, which chooses `params->vcpu`.

Effect. If the bound check is mispredicted, one load reads past the end of the vCPU pointer array and a second load goes through the value it read. This is the Spectre v1 pattern; architecturally the code is correct. The same pattern appears elsewhere as V-003-04 and V-003-05.

## X44-0027-07 | xen/arch/x86/cpu/vpmu.c:187 | in XENPMU_MODE_ALL the PMU interrupt writes a dom0 vCPU's vPMU state without a lock

What the code does. In `XENPMU_MODE_ALL`, `vpmu_do_interrupt()` picks a dom0 vCPU by `smp_processor_id() % max_vcpus` (vpmu.c:151-161, 176-182). It then writes that vCPU's flags, context and shared page from interrupt context (vpmu.c:200-293), without a lock. Meanwhile that vCPU may run elsewhere, another CPU's PMU interrupt may pick the same vCPU, or the vCPU may be in `XENPMU_finish`. `vpmu_cleanup()` frees the context under `vpmu->vpmu_lock`, which the interrupt path doesn't take (vpmu.c:540-546). The interrupt path checks `VPMU_INITIALIZED` but not `VPMU_CONTEXT_ALLOCATED`.

Reach. `vpmu=1` and dom0 selecting `XENPMU_MODE_ALL` (XSM_PRIV, xsm/dummy.h:705-706). The freed-memory case also needs dom0 to call `XENPMU_finish` while it profiles. Guests can't select the mode or the sampled vCPU.

Effect. Corrupted samples or flags in dom0's own profiling data, and a write to freed memory only when dom0's own finish races an interrupt. This is dom0 only.

## X44-0027-08 | xen/arch/x86/cpu/vpmu_amd.c:392 | guest accesses to the Fam15h PMU MSRs run raw RDMSR/WRMSR on AMD families that don't have them

What the code does. The SVM and PV MSR handlers send both the K7 PMU MSRs and the Fam15h range 0xc0010200-0xc001020b to the vPMU on every AMD host (svm.c:1791-1813, 1961-1983; pv/emul-priv-op.c:1020-1025, 1202-1213). `amd_vpmu_do_rdmsr()` runs `rdmsrl(msr)` for whatever MSR it gets (vpmu_amd.c:409). `amd_vpmu_do_wrmsr()` runs `wrmsrl(msr)` after checking only the reserved bits of control MSRs (vpmu_amd.c:350-352, 392). `rdmsrl` and `wrmsrl` are bare instructions with no fault recovery (msr.h:43-56). Families 0x10, 0x12, 0x14 and 0x16 use the K7 set (`amd_vpmu_init()`, vpmu_amd.c:572-580). The core performance counter extensions behind 0xc0010200 arrived with family 15h, so families 10h, 12h and 14h raise #GP inside Xen on such an access. I didn't check whether family 16h hardware implements the extended MSRs.

Reach. `vpmu=1` on one of those old AMD families, from any HVM or PVH guest (its vPMU is initialised when the vCPU is created), or from a PV guest after `XENPMU_init`.

Effect. An unhandled #GP in Xen, which crashes the host. It's a code-note only because both the boot option and the hardware are non-default.

## X44-0027-09 | xen/arch/x86/cpu/vpmu_amd.c:355 | the forced GuestOnly bit doesn't stop an AMD guest counter from also counting in host mode

What the code does. For SVM vCPUs, `amd_vpmu_do_wrmsr()` sets the GuestOnly bit (40) of an event select only when the guest left it clear (vpmu_amd.c:354-359). HostOnly (bit 41) isn't in `CTRL_RSVD_MASK` (vpmu_amd.c:77-79), so the guest can set it. With both bits set, AMD counters count in host and guest mode (11b behaves like 00b). So while this vCPU's counters are loaded, they also count Xen's own execution on that CPU: VM exits, interrupts and softirqs, including work done for other domains.

Reach. `vpmu=1` on an AMD host, from an HVM or PVH guest.

Effect. A guest can count events in Xen's execution while its counters are loaded. That makes it a measuring tool against the hypervisor, in a feature that isn't security supported.

## X44-0027-10 | xen/arch/x86/cpu/vpmu.c:624 | XENPMU_finish on a sibling vCPU pauses it without the deadlock guard

What the code does. `pvpmu_finish()` pauses another vCPU of the caller's domain with `vcpu_pause()` (vpmu.c:624-625), which spins until that vCPU stops running (common/domain.c:1564-1569, sched/core.c:964-975). If two vCPUs each call `XENPMU_finish` on the other, both run in Xen and each waits for the other to stop, forever. Xen guards this situation elsewhere with a trylock on `d->hypercall_deadlock_mutex` and `-ERESTART` before it pauses a sibling: `map_guest_area()` at common/domain.c:1894-1905 and `domain_pause_except_self()` at common/domain.c:1748-1753. `pvpmu_finish()` has no such guard.

Reach. `vpmu=1` and a PV domain with at least two vCPUs. Qubes stub domains have one vCPU (libxl_dm.c:2085), so in Qubes only dom0 qualifies. In other Xen setups any PV guest with two vCPUs would.

Effect. Two physical CPUs spin in Xen with no softirq processing, so RCU and anything else that needs those CPUs stalls.
