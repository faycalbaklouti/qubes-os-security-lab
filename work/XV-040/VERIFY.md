VERDICT X44-0307-01: code-note
VERDICT X44-0307-02: code-note
VERDICT X44-0307-03: code-note
VERDICT X44-0307-04: duplicate X44-0261-01 (R/XV-036/VERIFY.md, code-note; the same unchecked platform_limit, and XV-036 names this store in set_px_pminfo() as the place for the one range check)
VERDICT X44-0307-05: code-note
VERDICT X44-0308-01: code-note
VERDICT X44-0308-02: code-note
VERDICT X44-0308-03: duplicate X44-0307-02 (the same NULL governor left on a shared policy, seen from __cpufreq_set_policy())
VERDICT X44-0308-04: duplicate X44-0307-03 (the same missing serialisation between the pm_op sysctls and CPU hot-unplug)
VERDICT X44-0309-01: code-note
VERDICT X44-0310-01: code-note
VERDICT X44-0310-02: code-note
VERDICT X44-0310-03: code-note
VERDICT X44-0310-04: code-note
VERDICT X44-0310-05: code-note
VERDICT X44-0311-01: code-note
VERDICT X44-0311-02: refuted
VERDICT X44-0311-03: code-note
VERDICT X44-0311-04: duplicate X44-0039-02 (R/XV-005/VERIFY.md, needs-lab; the same publication-order race in hvm_next_io_handler(), here reached from vPCI init_msix() on a PVH dom0; XV-015 handled the msixtbl_init() caller X44-0142-06 the same way)
VERDICT X44-0312-01: duplicate X44-0310-03 (the same dangling v->vpci.pdev after pci_remove_device())
VERDICT X44-0312-02: duplicate X44-0310-02 (the same lock mismatch between vpci_reinit_ext_capabilities() and PHYSDEVOP_pci_device_reset)
VERDICT X44-0313-01: duplicate X44-0307-02 (the same NULL governor, seen at the call in __cpufreq_governor())
VERDICT X43-0083-01: code-note
VERDICT X43-0084-01: duplicate X44-0190-02 (R/XV-020/VERIFY.md, needs-lab; XV-020 checked that r43's acpi_processor_idle() has the same order)
VERDICT X43-0084-02: code-note

# XV-040: second review of the leads from XF44-0307 to XF44-0313, XF44-0315, XF43-0083 and XF43-0084

Second reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The ten first-review lanes ran only on Gemini 4 Neon: every assistant message in their `out.jsonl` on aws2 is `ai-gateway` `gemini/gemini-4-neon` (95 to 155 messages per lane). XF44-0315 (sha2-256.c) noted no lead.

Code read: r44 (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 with the qubes-vmm-xen `main` queue), r43 compared function by function (`R43-R44-FUNCDIFF.txt`), and QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) as the newer code (`devq-diff-r44.txt`). Line numbers are r44 unless a line says otherwise.

Qubes defaults assumed for reach: XSM off, so the dummy policy decides (`XSM_PRIV` means the control domain, dom0); dom0 is PV; release build (`ASSERT()` compiled out); the Xen command line from qubes-anaconda (`console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`). vPCI on x86 exists only for a PVH dom0: `emulation_flags_ok()` requires `X86_EMU_VPCI` for a PVH hardware domain and refuses it for every PVH and HVM domU (arch/x86/domain.c:753-793), and `CONFIG_HAS_VPCI_GUEST_SUPPORT` is not set. So no vPCI code runs under the Qubes defaults.

cpufreq under the defaults: Qubes patch 1016 sets `cpufreq_xen_opts = { CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1` (drivers/cpufreq/cpufreq.c:68-70). On r44 an Intel host therefore gets the HWP driver or none, and an AMD host gets no driver at all, because the AMD loop in `cpufreq_driver_init()` has no case for `CPUFREQ_hwp` (arch/x86/acpi/cpufreq/cpufreq.c:136-190). With HWP active the ondemand governor isn't even registered (cpufreq_ondemand.c:366) and HWP's own governor can't fail (hwp.c:34-56). On r43 an Intel host also gets HWP or nothing, while an AMD host gets powernow with the ondemand governor (r43 arch/x86/acpi/cpufreq/cpufreq.c:635-661). Every runtime entry into cpufreq is dom0's: `XENPF_set_processor_pminfo` and CPU on/offline behind `xsm_platform_op(XSM_PRIV)` (platform_hypercall.c:254), `XEN_SYSCTL_pm_op` and `XEN_SYSCTL_cpu_hotplug` behind `xsm_sysctl(XSM_PRIV)` (common/sysctl.c:45), and S3 entry.

How the verdicts were set. All ten chunks are class D0, and every lead holds up against that class: each needs a dom0 action (a privileged hypercall, a debug key, a PVH dom0 config or MMIO write, a xenstore control request), sometimes together with firmware data or a device that stops answering. Sixteen leads are real defects and are code-notes. Eight are duplicates: three are earlier verifier results (X44-0261-01, X44-0039-02, X44-0190-02) and five repeat another lead of this batch. One lead is refuted: the arithmetic it points at differs from its neighbour only in a case no access reaches.

## X44-0307-01 | xen/drivers/cpufreq/cpufreq.c:484 | cpufreq_del_cpu() frees a policy whose ondemand timer is still armed

What the code does. For a `_PSD` domain with software coordination (`SW_ALL` or `SW_ANY`), `cpufreq_add_cpu()` starts the governor only when the last CPU of the domain joins, that is when `cpumask_weight(cpufreq_dom->map) == num_processors` (385-399). `cpufreq_del_cpu()` mirrors that: it sends `CPUFREQ_GOV_STOP` only when the weight equals `num_processors` (484-486), then frees the policy once its CPU mask is empty (493-497).

The defect. The stop rule assumes the governor runs only on a fully populated domain. `set_cpufreq_gov()` (pm-op.c:207-233) has no such rule. On a policy whose domain is not complete, switching to another governor and back to ondemand runs `CPUFREQ_GOV_START` (utility.c:257-268), which arms `per_cpu(dbs_timer, policy->cpu)` and stores the policy in `cur_policy` of every CPU in the mask (cpufreq_ondemand.c:231-282). When those CPUs go offline, or at S3 entry (acpi/power.c:196-202), the weight never equals `num_processors`, so no stop is sent and the policy is freed with the timer still armed. CPU_DEAD then moves the timer to another CPU (common/timer.c:581-603, 667-669), where `do_dbs_timer()` and `dbs_check_cpu()` read the freed policy and pass it to `__cpufreq_driver_target()` (cpufreq_ondemand.c:99-189). On hosts that don't park offline CPUs (AMD, or Intel with `mce=0`; cpu/common.c:435-436), the timer and `cpu_dbs_info` themselves live in the per-CPU area that CPU_DEAD frees (common/percpu.c:84-89), while the timer stays queued on the new CPU.

Reach. Only dom0: the governor switch is `XEN_SYSCTL_pm_op`, and CPU offline and S3 are dom0 requests. It needs the ondemand governor, so under the defaults only r43 on AMD (powernow), and a domain that isn't fully online, for example `smt=off` leaving one thread of each pair offline when the firmware's `_PSD` domains span both threads.

Effect. Use of freed memory from timer softirq context, every sampling period: wrong frequency writes, heap corruption or a Xen crash.

Newer code and earlier reports. Unchanged in dev-qubes (its cpufreq.c changes only turn `processor_pminfo` into an allocated array). Same in r43 (cpufreq.c:354-420). No XSA touches the file and nothing in the tracker or earlier lanes covers it.

Why code-note. A real lifetime bug that only dom0's governor change plus CPU removal triggers.

## X44-0307-02 | xen/drivers/cpufreq/cpufreq.c:395 | a failed governor start leaves a shared policy with a NULL governor

What the code does. When the last CPU of a software-coordinated domain joins, `cpufreq_add_cpu()` copies the shared policy, sets `policy->governor = NULL` on the live policy to force a start (394-395), and calls `__cpufreq_set_policy()` (399). If that call fails, the error path removes only the joining CPU (418-429). The policy stays installed on the other CPUs of the domain.

The defect. Every failure inside `__cpufreq_set_policy()` leaves `governor` NULL: an early `-EINVAL` (utility.c:242-243), a driver `verify` failure (245-248), or a start failure, after which the code restores the previous governor, which is the NULL just written (264-278). Ondemand refuses to start when `policy->cur` is 0 or the transition latency exceeds 10 ms (cpufreq_ondemand.c:231-239); XV-036 (X44-0262-03) found that powernow's init can leave `policy->cur` taken from a slot it never wrote. Later, `cpufreq_limit_change()` (a `_PPC` upload; 215-235) or a retry of `cpufreq_add_cpu()` for the failed CPU calls `__cpufreq_set_policy()` with both governors NULL. The governor check is skipped and line 283 calls `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)`, which loads `policy->governor->governor` through the NULL pointer (cpufreq.h:286-289). Only `get_cpufreq_para()` and `set_cpufreq_para()` check for a NULL governor (pm-op.c:111, 242).

Reach. dom0 and firmware data (`_PSS`, `_PSD`), with a governor-based driver (acpi-cpufreq or powernow) and a multi-CPU software-coordinated domain. HWP's governor never fails (hwp.c:34-56), so the r44 Intel default doesn't get here; r43 on AMD does when the start fails.

Effect. A NULL function-pointer load in Xen: a fatal page fault, so the host crashes.

Newer code and earlier reports. Unchanged in dev-qubes. Same in r43 (cpufreq.c:306-345, utility.c:439-487), where XF43-0095 reports it as X43-0095-04 (not yet verified). X44-0308-03 and X44-0313-01 in this batch are the same defect.

Why code-note. A real error-path bug that needs dom0's uploads or CPU operations.

## X44-0307-03 | xen/drivers/cpufreq/cpufreq.c:298 | nothing serialises the cpufreq domain list and per-CPU policies

What the code does. `cpufreq_dom_list_head`, the per-domain CPU masks and `per_cpu(cpufreq_cpu_policy)` are created, read and freed in `cpufreq_add_cpu()`, `cpufreq_del_cpu()` and the pm_op handlers. No lock exists anywhere in drivers/cpufreq/cpufreq.c.

The defect. The callers hold different locks. `XENPF_set_processor_pminfo` runs under `xenpf_lock` (platform_hypercall.c:262-265). `XEN_SYSCTL_pm_op` runs under `sysctl_lock` (common/sysctl.c:54-177) and checks only `cpu_online()` (pm-op.c:370). CPU on/offline from `XENPF_cpu_online`/`XENPF_cpu_offline` and `XEN_SYSCTL_cpu_hotplug` runs later through `continue_hypercall_on_cpu()` (platform_hypercall.c:751, 778; arch/x86/sysctl.c:160), after those locks are released, under `cpu_add_remove_lock` only (common/cpu.c:110-185). Nothing on the pminfo or pm_op paths takes `get_cpu_maps()`. Two dom0 vCPUs can therefore free a policy while the other uses it, unlink and add list nodes at the same time, or see a newly linked domain node whose map is still empty (317 before 379). Then `cpumask_first()` returns `nr_cpu_ids`, and `get_psd_info(nr_cpu_ids)` reads `processor_pminfo[nr_cpu_ids]`. That entry is NULL when `nr_cpu_ids < NR_CPUS`, past the array when they are equal, and past the end of the `nr_cpu_ids`-sized array in dev-qubes. The init-failure path also publishes the policy before the driver init and frees it before unpublishing it (357-365).

Reach. Only dom0, and only with two of its own hypercalls running at once.

Effect. Use of freed policies, list corruption or a NULL or out-of-range read in Xen, likely a crash.

Newer code and earlier reports. dev-qubes adds no locking. Same in r43, reported there as X43-0095-05 (not yet verified). X44-0308-04 in this batch is the same defect seen from the readers.

Why code-note. A real concurrency bug between trusted dom0 operations; Linux dom0 doesn't normally hot-unplug CPUs while it uploads Px data or runs xenpm.

## X44-0307-04 | xen/drivers/cpufreq/cpufreq.c:659 | set_px_pminfo() stores platform_limit without a range check

`set_px_pminfo()` stores `perf->platform_limit` (659) before any range check. The only check, in `cpufreq_limit_change()` (227-228), runs later and leaves the value in place when it fails, and the first upload with all four flags skips it. The verify hooks then read `perf->states[platform_limit]` (acpi.c:330-344, powernow.c:186-200). XV-036 verified exactly this as X44-0261-01 (acpi.c) and X44-0262-02 (powernow.c), code-notes, and wrote that one range check in `set_px_pminfo()` fixes all the readers. This lead is that producer side. dom0 only; unchanged in dev-qubes; same in r43 (X43-0095-01, X43-0086-01).

## X44-0307-05 | xen/drivers/cpufreq/cpufreq.c:328 | CPUs that share a policy may have different P-state counts, and the statistics are written past the smaller arrays

What the code does. A CPU that joins an existing software-coordinated domain is checked only for the same `coord_type` and `num_processors` as the first CPU (318-341). It then shares that CPU's policy (369-376), while `cpufreq_statistic_init()` sizes its own `pt[]` and `trans_pt[]` from its own `state_count` (cpufreq.c:381; pmstat.c:99-163).

The defect. `acpi_cpufreq_target()` and `powernow_cpufreq_target()` take `perf` and the next state from the policy's own CPU (acpi.c:272, powernow.c:96) and call `cpufreq_statistic_update(j, perf->state, next_perf_state)` for every online CPU of the policy (acpi.c:320-322; powernow.c:115, 130). `cpufreq_statistic_update()` increments `pt[to]`, updates `pt[from]` and increments `trans_pt[from * state_count_j + to]` with no bound (pmstat.c:72-97). A CPU whose `_PSS` has fewer states than the policy's CPU gets 64-bit increments past its arrays.

Reach. dom0, which uploads `_PSS` per ACPI processor. Real firmware normally gives SMT siblings the same `_PSS`. Needs acpi-cpufreq or powernow and a shared policy, so under the defaults only r43 on AMD.

Effect. Heap writes (counter increments) past two small Xen allocations.

Newer code and earlier reports. Unchanged in dev-qubes. The same write sink is X44-0262-01 (XV-036, code-note: powernow's hardware P-state numbers used as indices) and X43-0095-03 on r43 (not yet verified). XF44-0261 mentioned this cause only as an outside-chunk note. A bound check in `cpufreq_statistic_update()` against the CPU's own count would cover all three, but this cause is new, so it gets its own verdict.

Why code-note. A real out-of-bounds write whose index only dom0-supplied firmware data sets.

## X44-0308-01 | xen/drivers/cpufreq/cpufreq_ondemand.c:303 | ondemand's cached cur_policy is never cleared and can outlive its policy

What the code does. `CPUFREQ_GOV_START` stores the policy in `cur_policy` of every CPU in it (250). `CPUFREQ_GOV_STOP` stops the timer but leaves `cur_policy` (286-293). `CPUFREQ_GOV_LIMITS` refuses only a NULL `cur_policy`; otherwise it reads `cur_policy->cur` and calls `__cpufreq_driver_target(cur_policy, ...)` (296-309).

The defect. After a stop, `cpufreq_del_cpu()` can free the policy (cpufreq.c:493-497) while `cur_policy` still points at it. A new policy for the same CPU gets the ondemand governor from the driver init (acpi.c:422, powernow.c:253) but isn't started while its domain is incomplete. A limits request on it, from `set_cpufreq_para()` (`SCALING_MAX_FREQ`/`MIN`, pm-op.c:250-270), `cpufreq_limit_change()` or `set_cpufreq_gov()` naming the current governor, keeps the governor, so `__cpufreq_set_policy()` goes straight to LIMITS (utility.c:283) and uses the freed policy. The stale pointer survives only where the per-CPU area does: parked CPUs (Intel with MCE on, `park_offline_cpus = opt_mce`, cpu/common.c:435-436) and S3, where areas are kept (common/percpu.c:84-89). On AMD the area of an offlined CPU is freed, and `init_percpu_area()` zeroes the new one (percpu.c:28-46), so the pointer comes back NULL.

Reach. Only dom0 (CPU offline or S3, then a limits request), with ondemand on a multi-CPU software-coordinated domain. Under the defaults, Intel hosts use HWP on both trees, so this needs `cpufreq=xen` on Intel, or an S3 cycle on r43 AMD where a sibling CPU fails to come back.

Effect. Reads and writes through a freed policy in `__cpufreq_driver_target()` and the driver's target hook.

Newer code and earlier reports. cpufreq_ondemand.c is byte-identical in dev-qubes; the governor function is identical in r43. Nothing earlier covers it.

Why code-note. Real, dom0-only, and it needs parked CPUs or S3 to keep the pointer alive.

## X44-0308-02 | xen/drivers/cpufreq/cpufreq_ondemand.c:403 | the idle path re-arms the ondemand timer outside the stop handshake

What the code does. `cpufreq_dbs_timer_resume()` runs on the local CPU after idle with interrupts on (acpi/cpu_idle.c resume call sites after `local_irq_enable()`; mwait-idle.c likewise). If the CPU's timer is stoppable it either runs the expired handler inside a `cmpxchg(stoppable, 1, -1)` handshake, or calls `set_timer()` without it (385-405). `cpufreq_dbs_timer_suspend()` calls `stop_timer()` without it too (373-383). `dbs_timer_exit()` on another CPU waits only while `stoppable` is -1, then kills the timer (207-219). A later `dbs_timer_init()` re-initialises it with `init_timer()`, which zeroes the whole timer before it fills it and links it under the timer lock (timer.c:295-311).

The defect. If the idle CPU has passed the `stoppable` check and is stalled before its `set_timer()` or `stop_timer()` while dom0 switches the governor away from ondemand and back (two `set_cpufreq_gov()` calls on another CPU), the idle CPU can lock and modify the timer while `init_timer()` is between its `memset()` and its `list_add()`. `activate_timer()` then runs `list_del()` on zeroed list links (timer.c:224-232). `stoppable` is set only for CPUs with hardware coordination (`HW_ALL`, cpufreq_ondemand.c:200-204).

Reach. Only dom0's governor switching; the idle path is the other half. The window is a few instructions on the idle CPU, and that CPU must stay stalled across two dom0 hypercalls, for example by a long interrupt, NMI or SMI.

Effect. A NULL write in the timer list code, so Xen crashes.

Newer code and earlier reports. Unchanged in dev-qubes. r43 differs only in the `align_timer()` argument. Nothing earlier.

Why code-note. A real but very narrow race that only dom0 can start.

## X44-0308-03 | xen/drivers/cpufreq/utility.c:283 | the NULL governor reaches __cpufreq_set_policy()

The same defect as X44-0307-02: `cpufreq_add_cpu()` leaves the shared policy's governor NULL after a failed set, and the next limits call through `__cpufreq_set_policy()` reaches line 283. The lead adds no other way to get a NULL governor. A NULL new governor with a non-NULL old one (line 267) can't occur: every caller passes a governor found by name or copied from the policy, and every driver init sets one (acpi.c:422, powernow.c:253, hwp.c:367, amd-cppc.c:379). One fix (restore the governor on the error path, or check for NULL before LIMITS) covers both.

## X44-0308-04 | xen/drivers/cpufreq/utility.c:224 | cpufreq_driver_getavg() and the policy setters race with CPU offline

The same missing serialisation as X44-0307-03, seen from the readers. `GET_CPUFREQ_AVGFREQ` (pm-op.c:407-409) and the policy setters run under `sysctl_lock`, while `cpufreq_del_cpu()` frees the policy at CPU_DOWN_PREPARE under `cpu_add_remove_lock` (cpu.c:115, 125). The ondemand timer's own call into `cpufreq_driver_getavg()` is not part of this: the stop it gets before the free kills the timer and waits for a running handler (timer.c:419-442), except in the X44-0307-01 case. dom0 only; unchanged in dev-qubes; same in r43.

## X44-0309-01 | xen/drivers/pci/physdev.c:105 | PHYSDEVOP_pci_device_reset locks pdev->domain without checking it

What the code does. The reset handler finds the device with `pci_get_pdev(NULL, sbdf)`, which returns any device on the segment list whatever its owner (passthrough/pci.c:548-578), and takes `write_lock(&pdev->domain->pci_lock)` (96-106).

The defect. A device can stay on that list with `domain == NULL`. `pci_add_device()` sets it back to NULL and keeps the device when `vpci_assign_device()` or `iommu_add_device()` fails (passthrough/pci.c:781-810). The reviewer also names a failed `pci_ro_device()` and boot-time IOMMU setup failure; I checked only the `pci_add_device()` paths. Its siblings check: `pci_remove_device()` takes the lock only `if ( pdev->domain )` (pci.c:875), and `device_assigned()` treats a missing owner as busy (pci.c:1570-1587). The reset handler doesn't.

Reach. Only dom0: `xsm_resource_setup_pci(XSM_PRIV)` comes first (physdev.c:92), and `hvm_physdev_op()` refuses the op for non-hardware HVM domains. The pre-XSM code a stub domain reaches is only a fixed-size copy and a flags check. It needs a device whose add failed, then a reset request for it.

Effect. A write lock on an address near NULL: a Xen page fault, so the host crashes.

Newer code and earlier reports. dev-qubes changed only the `default:` case to `BUILD_ERROR`. r43 has no reset op. XF44-0160 noted the assumption in passing (FINDINGS.md:147).

Why code-note. A real missing check on a dom0-only hypercall.

## X44-0310-01 | xen/drivers/vpci/cap.c:380 | MSI and MSI-X cleanup is skipped when the device no longer answers config reads

What the code does. `vpci_cleanup_capabilities(pdev, false)` calls the cleanup of a legacy capability only if `pci_find_cap_offset()` finds that capability in live config space (379-380). For a device that reads as all ones, `pci_find_cap_offset()` sees ID 0xff and returns 0 (drivers/pci/pci.c:11-39).

The defect. Then `cleanup_msix()` and `cleanup_msi()` don't run, although both need no hardware access when `hide` is false (msix.c:669-680, msi.c:205-208). The `vpci_msix` stays linked on `d->arch.hvm.msix_tables` with its mappings, and `vpci_deassign_device()` frees `pdev->vpci` (vpci.c:119-123). After `pci_remove_device()` the `pci_dev` is freed too (pci.c:877-885). `msix_find()` walks that list for every MMIO intercept check of the domain and reads `msix->pdev->vpci->header.bars` (msix.c:156-186): a NULL `vpci` after a deassign, freed memory after a remove. r43 freed the MSI-X state unconditionally in `vpci_deassign_device()` (r43 vpci.c:112-125), so this came with the 4.22 capability rework.

Reach. PVH dom0 only, so never under the Qubes defaults: a device that stops answering (surprise removal, link down, D3cold) and then dom0's remove, deassign or reset.

Effect. A NULL or freed-memory read on the next MMIO intercept, so Xen crashes; also a leak.

Newer code and earlier reports. cap.c is unchanged in dev-qubes. Not in r43. Nothing earlier.

Why code-note. Real, but only a PVH dom0 has vPCI.

## X44-0310-02 | xen/drivers/vpci/cap.c:392 | vpci_reinit_ext_capabilities() changes pdev->vpci without the domain's pci_lock

What the code does. `PHYSDEVOP_pci_mmcfg_reserved` re-checks extended config space for each device of the segment through `pci_segment_iterate()`, which holds only `pcidevs_lock` (pci.c:1922-1942), and calls `vpci_reinit_ext_capabilities()` (arch/x86/physdev.c:168-188, 538-543). That function removes and re-adds handlers in `pdev->vpci` (cap.c:392-411).

The defect. `pdev->vpci` belongs to `d->pci_lock`; assign and deassign assert it (vpci.c:94, 131). `PHYSDEVOP_pci_device_reset` takes `pdev->domain->pci_lock`, drops `pcidevs_lock`, and then `vpci_reset_device()` frees and reallocates `pdev->vpci` (drivers/pci/physdev.c:105-118; vpci.h:241-245). With disjoint locks, the re-init can work on a `vpci` the reset just freed.

Reach. Two concurrent dom0 hypercalls (both `XSM_PRIV`) on a PVH dom0.

Effect. Use of freed memory (the vPCI lock and handler list) in Xen.

Newer code and earlier reports. Unchanged in dev-qubes. Not in r43, which has neither function. X44-0312-02 is the same defect.

Why code-note. Real, PVH dom0 only.

## X44-0310-03 | xen/drivers/vpci/header.c:188 | a deferred BAR map keeps a raw pci_dev pointer that device removal doesn't clear

What the code does. `defer_map()` stores the device in `current->vpci.pdev` (297). `vpci_process_pending()` loads that pointer and reads `pdev->vpci` and `pdev->domain` before it decides whether the work is still valid (177-194). The work can span several scheduling rounds, because a preempted map returns true and `hvm_do_resume()` reschedules (header.c:211-216; hvm.c:527-531).

The defect. Neither `vpci_deassign_device()` nor `pci_remove_device()` clears `vpci.pdev` in the domain's vCPUs, and `pci_remove_device()` frees the `pci_dev` right after dropping the lock (pci.c:875-885). The check at line 188 handles a deassigned device that still exists, not a freed one. If the memory was reused, the following code uses whatever `vpci` and `domain` values it now holds.

Reach. A PVH dom0 vCPU with a pending map while another dom0 vCPU removes the device.

Effect. A freed-memory read, with worse follow-on use if the memory was reused.

Newer code and earlier reports. dev-qubes changed only a printk in header.c. Same in r43 (header.c:176-193). X44-0312-01 is the same defect.

Why code-note. Real, PVH dom0 only.

## X44-0310-04 | xen/drivers/vpci/header.c:228 | the failure path empties BAR rangesets without their lock, while another vCPU may be using them

What the code does. When a map step fails, `vpci_process_pending()` calls `rangeset_purge()` on each BAR rangeset (221-235). `rangeset_purge()` takes no lock (rangeset.c:464-473); `rangeset_consume_ranges()` takes the rangeset's write lock (360-386). The caller holds only the shared `read_lock(&d->pci_lock)`.

The defect. Two vCPUs can have pending work for the same device. `defer_map()` admits this in its FIXME (header.c:291-296). `cmd_write()` compares only `bars_mapped`, which `modify_decoding()` updates at the end (162-166, 543-552), and a preempted map drops the read lock, which lets a second config write queue another operation. One vCPU's unlocked purge can then free range nodes while the other walks them inside `rangeset_consume_ranges()`.

Reach. A PVH dom0 writing the same device's command register from two vCPUs, plus a map failure such as a denied MMIO range.

Effect. A double free or list corruption in the Xen heap.

Newer code and earlier reports. Unchanged in dev-qubes and r43. XF44-0190's checklist noted that `rangeset_purge()` takes no lock, without a lead.

Why code-note. Real, PVH dom0 only.

## X44-0310-05 | xen/drivers/vpci/header.c:388 | a 64-bit BAR address near the top wraps the computed end, and the rangeset code dereferences NULL

What the code does. For the hardware domain, `bar_write()` caches the written address without aligning it to the BAR size; only the low dword is masked with `PCI_BASE_ADDRESS_MEM_MASK` (562-612). `modify_bars()` computes `end = PFN_DOWN(addr + size - 1)` (334-339) with no wrap check, and x86 `pci_check_bar()` always returns true (arch/x86/pci.c:105-121).

The defect. With both dwords set to all ones and the BAR not mapped, the end wraps below the start. `rangeset_add_range()` and `rangeset_remove_range()` only `ASSERT(s <= e)` (rangeset.c:121, 189). In a release build the BAR's set gets a range with start above end, and removing it from an earlier BAR's set that has no range below the wrapped end takes the `x != y` branch: `x` becomes NULL and line 242 writes `x->s` (rangeset.c:223-244). The MSI-X table removal in `modify_bars()` has the same unchecked end (422). A debug build stops at the `ASSERT` instead.

Reach. A PVH dom0 that writes such a BAR and then enables memory decoding with another BAR of the device being mapped in the same call. Linux sizes BARs with decoding off and restores them, so a normal dom0 doesn't do this.

Effect. A NULL write in Xen (release) or an assertion (debug): a host crash either way.

Newer code and earlier reports. dev-qubes changed only printks in header.c. Its `rangeset_remove_range()` (upstream 4e3c0eeac5, the X44-0190-01 fix) still dereferences `x` at the same point. Same `bar_write()` and `pci_check_bar()` in r43. Nothing earlier.

Why code-note. Real, PVH dom0 only.

## X44-0311-01 | xen/drivers/vpci/msi.c:404 | the MSI dump key drops the device-list lock inside the list walk

What the code does. `vpci_dump_msi()` walks `for_each_pdev(d, pdev)` and, for each device, drops `pdev->vpci->lock` and `d->pci_lock`, processes softirqs, takes the read lock again and continues from the same `pdev` (406-414). The comment calls this "potentially unsafe". `vpci_msix_arch_print()` does the same every 64 entries and assumes the device can't go away for a live domain (arch/x86/hvm/vmsi.c:1069-1085).

The defect. dom0 can remove the device, which frees it, or move it to another domain while the lock is dropped. The walk then follows freed memory, the `list_del()` poison, or another domain's list.

Reach. The 'M' debug key (arch/x86/msi.c:1519), from the serial console or dom0's `XEN_SYSCTL_debug_keys`, with a PVH dom0, since `has_vpci()` is false otherwise. The softirq processing is safe for RCU: `process_pending_softirqs()` blocks RCU processing inside the `rcu_read_lock()` (common/softirq.c:57-66).

Effect. Freed-memory reads or a fault in a debug dump.

Newer code and earlier reports. Unchanged in dev-qubes and r43. Nothing earlier.

Why code-note. A real, already commented weakness in a dom0 debug path.

## X44-0311-02 | xen/drivers/vpci/msix.c:221 | get_table() computes the tail page from the table end without "- 1"

What the code does. For the tail slots, `get_table()` maps the page of `host_addr + size` (208-242), while `get_slot()` picks the tail slot for the page of `addr + size - 1` (244-261).

Why no defect is reached. The two pages differ only when the table or PBA ends exactly on a page boundary. A table that ends on a page boundary fills its tail page, so every address there is inside the table: `msix_read()` and `msix_write()` handle it as a table entry (`adjacent_handle()` returns false inside the table, msix.c:270-271), and `adjacent_read()`/`adjacent_write()` never ask for the TBL_TAIL slot. The PBA is at most 256 bytes (`ROUNDUP(DIV_ROUND_UP(max_entries, 8), 8)`, msix.c:747), so a PBA that ends on a page boundary lies in one page, and `get_slot()` returns PBA_HEAD, which it checks first. In every reachable case the two computations give the same page. The only exception is a device whose PBA overlaps the end of its table, which the PCIe specification forbids, and it would still need a PVH dom0.

Newer code. Same in dev-qubes and r43, apart from r43 using the guest address, which is the same for dom0.

Why refuted. The missing "- 1" changes the mapped page only in a case where no access selects that slot.

## X44-0311-03 | xen/drivers/vpci/msix.c:794 | init_msix() registers a new MMIO handler each time the domain's MSI-X list goes from empty to non-empty

What the code does. `init_msix()` calls `register_mmio_handler()` whenever `d->arch.hvm.msix_tables` is empty (794-795). `cleanup_msix()` unlinks entries but never unregisters the handler, and there is no unregister function (intercept.c:251-277).

The defect. Each empty to non-empty cycle takes a new slot of the 32-entry handler array (hvm.c:636). The list empties when the last MSI-X device of dom0 leaves vPCI: a deassign for passthrough, a removal, or `vpci_reset_device()` on a host where it is the only MSI-X device (vpci.h:241-245). At slot 32, `hvm_next_io_handler()` crashes the domain, which for the hardware domain shuts the host down. It also keeps incrementing the count, so a later call would return a slot past the array (intercept.c:253-263). That overflow check was already noted as unreachable for domUs (ENTRY-XEN-20261217 FINDINGS.md:100); this lead is a PVH dom0 path that reaches it.

Reach. A PVH dom0 that repeats such cycles about two dozen times.

Effect. The hardware domain is crashed, which stops the host.

Newer code and earlier reports. Unchanged in dev-qubes and r43 (msix.c:787-788). XF44-0142 and XF44-0039 mentioned this call only for the publication race (X44-0311-04).

Why code-note. Real, PVH dom0 only.

## X44-0311-04 | xen/drivers/vpci/msix.c:795 | runtime handler registration races with handler lookup

`hvm_next_io_handler()` increments `io_handler_count` before the caller fills the slot, so a lookup on another vCPU can see a zeroed slot (`IOREQ_TYPE_PIO`, `ops == NULL`) and call `ops->accept` (intercept.c:223-233, 251-277). XV-005 verified this as X44-0039-02 (needs-lab) for `msixtbl_init()` during a live PCI attach, and XV-015 judged `msixtbl_init()` itself (X44-0142-06) a duplicate of it. The vPCI `init_msix()` call is one more caller of the same defect, reached only on a PVH dom0, and the same fix (fill the slot before publishing the count) covers it. Unchanged in dev-qubes and r43.

## X44-0312-01 | xen/drivers/vpci/vpci.c:90 | vpci_deassign_device() doesn't clear vCPUs' pending vpci.pdev

The same defect as X44-0310-03, seen from the teardown side. The reviewer's extra remark is right: if `vpci_reset_device()` runs between `defer_map()` and `vpci_process_pending()`, the check at header.c:188 passes against the new `vpci`, and the old command is applied to fresh state. That needs the same fix, which is clearing or validating the pending pointer under `d->pci_lock`.

## X44-0312-02 | xen/drivers/vpci/vpci.c:340 | vpci_remove_registers() on a vpci that the reset path frees

The same defect as X44-0310-02: `vpci_remove_registers()` is the first call of `vpci_reinit_ext_capabilities()`. I checked the other callers (`vpci_capability_hide()`, `cleanup_msi()`, `cleanup_msix()`, `cleanup_rebar()`); they run from assign or deassign with `d->pci_lock` held, so the reinit path is the only one.

## X44-0313-01 | xen/include/acpi/cpufreq/cpufreq.h:288 | __cpufreq_governor() calls through a NULL governor

The same defect as X44-0307-02, at the call site. A NULL check here would only hide the state the error path in `cpufreq_add_cpu()` leaves behind.

## X43-0083-01 | tools/xenstored/lu_daemon.c:114 (r43) | a failed filename copy leaves a live-update session active with no binary

What the code does. `lu_binary()` starts the session with `lu_begin()`, which sets the global `lu_status` (lu.c:32-44), then copies the filename and returns "Allocation failure." if `talloc_strdup()` fails, without ending the session (lu_daemon.c:109-115). The control table's comment says a failed first sub-operation needs no abort (control.c:283-298).

The defect. The session stays active with `filename == NULL` until the dom0 connection closes. While it is active, `consider_message()` delays every domain's new transaction starts (core.c:2117-2140). If the same connection then sends `-s`, `lu_start()` checks only that a session exists (lu.c:340-361), and the activation ends in `lu_exec()`, which calls `execvp(NULL, argv)` (lu_daemon.c:84-90).

Reach. Only a privileged xenstore connection: `XS_CONTROL` carries `XS_FLAG_PRIV` and `do_control()` refuses unprivileged connections (core.c:2006-2007, 2066-2070; control.c:341-342). It also needs xenstored to run out of memory exactly at that copy, and a client that ignores the error. `xenstore-control` exits on the error, which closes the connection and frees the session. Qubes doesn't use live update.

Effect. xenstored crashes in libc, which stops every domain's xenstore access, or new transactions stall while the connection stays open.

Newer code and earlier reports. Identical in r44 (lu_daemon.c:17-48) and dev-qubes. XF44-0258 noted the missing free in passing (FINDINGS.md:124).

Why code-note. A real error-path bug that only dom0's own control client can trigger.

## X43-0084-01 | xen/arch/x86/acpi/cpu_idle.c:759 (r43) | a CPU marked idle for RCU still runs softirqs and interrupt handlers

In r43, `acpi_processor_idle()` calls `rcu_idle_enter()`, then `process_pending_softirqs()` (758-760), enables interrupts before `rcu_idle_exit()` (886-905), and so runs timer callbacks and the waking interrupt while its bit is set in `idle_cpumask`, which new grace periods leave out. XV-020 verified this as X44-0190-02 (needs-lab), named `do_IRQ_guest()`'s lockless pirq radix-tree lookups as the guest-driven case, and checked that r43 has the same order apart from the `max_cstate` rename. dev-qubes has the same order (cpu_idle.c:746-892). The reviewer marked it security; XV-020's needs-lab verdict and test description already cover it.

## X43-0084-02 | xen/arch/x86/acpi/cpu_idle.c:1405 (r43) | the Qubes mwait-idle-from-ACPI patch initialises every present CPU, including CPUs without a per-CPU area

What the code does. Qubes patch 0627 (0625 in r44) adds to `set_cx_pminfo()`: when dom0 uploads CPU 0's Cx data and `mwait_idle_init(&cpu_nfb, true)` succeeds, it calls the notifier with `CPU_UP_PREPARE` and `CPU_ONLINE` for every present CPU (r43 1395-1411). `mwait_idle_cpu_init(CPU_UP_PREPARE)` calls the governor's `enable()` (mwait-idle.c:1791-1796), and `menu_enable_device()` clears `per_cpu(menu_devices, cpu)` (cpuidle_menu.c:278-283).

The defect. For an offline CPU whose per-CPU area was freed or never allocated, `__per_cpu_offset[cpu]` is `INVALID_PERCPU_AREA` (r43 arch/x86/percpu.c:15-23, 55), so the `memset()` writes to a non-canonical address. Upstream's own path below calls `enable()` only for online CPUs (r43 1414-1421).

Reach. Only dom0's `XENPF_set_processor_pminfo`, and only with the non-default boot option `mwait-idle-acpi` (mwait-idle.c:74-75; not in the Qubes boot line) on an Intel CPU without a built-in table. It also needs a present CPU without a per-CPU area. Intel hosts park offline CPUs by default (`park_offline_cpus = opt_mce`), so that means `mce=0`, a CPU that failed to come up, or a removed CPU.

Effect. A general protection fault in Xen, so the host crashes when dom0 uploads the Cx data during its boot.

Newer code and earlier reports. The same loop is in r44 (cpu_idle.c:1379-1396) and dev-qubes (1406-1416). Nothing earlier.

Why code-note. A real defect in a Qubes patch, behind a non-default option, triggered only by dom0.
