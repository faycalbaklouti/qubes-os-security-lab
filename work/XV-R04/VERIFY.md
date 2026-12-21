# XV-R04: second review of XF43-0091-R (chunk X43-0091, r43 `xen/drivers/acpi/pmstat.c`)

VERDICT X43-0091R-01: duplicate X43-0095-06 (XV-042: duplicate X44-0300-02; my reading: real, dom0-only, code-note)
VERDICT X43-0091R-02: duplicate X43-0095-02 (XV-042: code-note; r43 only, fixed in r44 and dev-qubes by 09c316130b)
VERDICT X43-0091R-03: duplicate X43-0091-02 (XV-041: duplicate X44-0300-01; my reading: real, dom0-only, code-note)
VERDICT X43-0091R-04: duplicate X43-0091-01 (XV-041: duplicate X44-0300-01; r43 cpufreq-core side X43-0095-05; my reading: real, dom0-only, code-note)

All four defects are real. All four are reached only by dom0 racing its own hypercalls, or by dom0 uploading an absurd P-state table. Each repeats a record that a verifier has already judged, so none needs a lab test.

## What was reviewed

The lane under review is XF43-0091-R, the redo of chunk X43-0091 that XV-041 asked for. Its four `## LEAD` lines are the scope. The first review of the chunk, XF43-0091, already has XV-041 verdicts for its two leads (X43-0091-01 and X43-0091-02), so they are not repeated here. Every assistant-message record in both reviewers' transcripts names `ai-gateway/gemini/gemini-4-neon` (90 records in XF43-0091's `out.jsonl`, 140 in XF43-0091-R's), so neither review fell back to another model. This review ran on Claude Opus 5.5, so it comes from another model family.

Trees: r43 is `/srv/lanes/xenwave/trees/r43` (Xen 4.19.6, release4.3 rel 9), r44 is `/srv/lanes/xenwave/trees/r44` (4.22.0), and dev-qubes is `/srv/qubes-lab/repos/xen` at `119f9b8f47` on the lab host. Line numbers are r43 unless marked.

## Reach under Qubes defaults (all four leads)

The r43 build has `# CONFIG_XSM is not set`, so `xsm_sysctl(XSM_PRIV)` (common/sysctl.c:45) and `xsm_platform_op(XSM_PRIV)` (arch/x86/platform_hypercall.c:229) use the dummy policy, which allows only the control domain. Every call that reaches these lines goes through one of those two checks first: `XEN_SYSCTL_get_pmstat`, `XEN_SYSCTL_pm_op`, `XEN_SYSCTL_cpu_hotplug`, `XENPF_set_processor_pminfo`, `XENPF_cpu_online`, `XENPF_cpu_offline`, `XENPF_core_parking` and, for S3 suspend, `XENPF_enter_acpi_sleep`. No HVM or PVH qube, stub domain or driver domain can make these calls. No guest value reaches the data involved either: the `_PSS` and `_PSD` tables and the hotplug requests all come from dom0. The chunk stays D0, as both reviewers found.

Which driver runs matters for two of the leads. On Intel, Qubes patch 1016 makes HWP the only driver tried by default (drivers/cpufreq/cpufreq.c:67-69, `cpufreq_xen_cnt = 1`; loop at arch/x86/acpi/cpufreq/cpufreq.c:638-646). acpi-cpufreq runs only when the boot command line asks for it. On AMD the default is powernow (cpufreq.c:658-660). The Px statistics sysctls return `-EOPNOTSUPP` under HWP (pmstat.c:69), so X43-0091R-01 and X43-0091R-02 need an AMD host, or an Intel host booted with `cpufreq=xen`.

## X43-0091R-01 | xen/drivers/acpi/pmstat.c:93 | the statistics lock that do_get_pm_info() takes is re-initialised while it may be held

The code. `PMSTAT_get_pxstat` takes the CPU's `cpufreq_statistic_lock` (pmstat.c:93), reads `per_cpu(cpufreq_statistic_data)` (pmstat.c:95) and copies the tables to dom0 before it unlocks. `cpufreq_statistic_init()` calls `spin_lock_init()` on the same lock on every call (utility.c:96) and takes the lock only afterwards (utility.c:101). `spin_lock_init()` overwrites the ticket pair with the unlocked value (include/xen/spinlock.h:225). `spin_lock()` and `spin_unlock()` rely on that pair: a locker takes a ticket from the tail and waits until the head reaches it, and unlock increments the head (common/spinlock.c:322-323, 369).

Defect: real. `cpufreq_statistic_init()` runs from `cpufreq_add_cpu()` (cpufreq.c:302). That happens in `set_px_pminfo()` after `XEN_PX_INIT` is set (cpufreq.c:575-577), under `xenpf_lock`, and in the `CPU_ONLINE`/`CPU_DOWN_FAILED` notifier (cpufreq.c:680), after the CPU is already online (common/cpu.c:169-173). At both points `do_get_pm_info()` passes its checks (`cpu_online()`, pmstat.c:54; `XEN_PX_INIT`, pmstat.c:71). It may also hold the lock, because it holds only `sysctl_lock` (sysctl.c:54), which neither path takes. `PMSTAT_reset_pxstat` (utility.c:176) can hold the lock at the same time. So can `cpufreq_statistic_update()` for a sibling CPU of a shared policy (utility.c:70), because `cpufreq_add_cpu()` sets the new CPU's bit in `policy->cpus` (cpufreq.c:299) before it calls `cpufreq_statistic_init()`. If the re-initialisation lands while the lock is held, a second CPU enters the critical section. When the first holder unlocks, the head moves past the tail. From then on, no locker's ticket ever matches the head.

Effect: the effect you can count on is a lost lock. The next `spin_lock()` on that CPU's statistics lock spins forever in Xen, for example from the governor's next P-state change or the next `xenpm` query. That hangs the physical CPU. The use after free of `pxpt` that the lead describes needs more than this race. `cpufreq_add_cpu()` reaches `cpufreq_statistic_init()` only when the CPU has no policy (cpufreq.c:217), and the statistics are freed before the policy pointer is cleared (cpufreq.c:398-399 and 333-335). In the two triggers above, `do_get_pm_info()` therefore finds `pxpt == NULL` and returns `-ENODATA` at once (pmstat.c:96-99). The use after free needs a further race on top, for example two `cpufreq_add_cpu()` calls for the same CPU (a pminfo upload during a CPU online) followed by a teardown. The ledger row's extra claim that the missing `get_cpu_maps()` also hangs `PMSTAT_get_cxstat` in `on_selected_cpus()` doesn't hold; see the note at X43-0091R-04.

Reach: dom0 only (see above). It also needs a non-HWP driver.

Newer code: unchanged in r44 (pmstat.c:106) and dev-qubes (pmstat.c:106), where the function moved into `pmstat.c`. `xsa-history.tsv` lists no XSA for `pmstat.c`, `pm-op.c`, `utility.c` or `cpufreq.c`. The public XSA index (`xsa.json`, XSA-1 to XSA-552) has no cpufreq or power-management advisory.

Earlier reports: X43-0095-06 (XF43-0095, utility.c:96) is the same defect, seen from the function that resets the lock. Its text already names `PMSTAT_get_pxstat` and `PMSTAT_reset_pxstat` as holders. XV-042 rated it a duplicate of X44-0300-02, the r44 copy (second review in XV-039). This lead adds no new site. The fix belongs where the lock is re-initialised, in `cpufreq_statistic_init()`, not in `do_get_pm_info()`. Nothing in the tracker beyond these lane records.

## X43-0091R-02 | xen/drivers/acpi/pmstat.c:139 | the Px statistics reset writes count x count entries into a table that r43 sized with a 32-bit product

The code. `PMSTAT_reset_pxstat` calls `cpufreq_statistic_reset()` (pmstat.c:139). That function zeroes `trans_pt` entries `i*count + j` for `i, j < count`, where `count` is the CPU's `state_count` (utility.c:184-191). `cpufreq_statistic_init()` allocated the table with `xzalloc_array(uint64_t, count * count)` (utility.c:117), and `count` is `uint32_t` (utility.c:91). The product is therefore taken modulo 2^32 before `_xzalloc_array()`'s overflow check sees it (include/xen/xmalloc.h:89-96).

Defect: real. `set_px_pminfo()` bounds `state_count` only from below (cpufreq.c:516) and stores it (cpufreq.c:534). Both drivers accept a huge table, because their init functions only loop over it (acpi-cpufreq: arch/x86/acpi/cpufreq/cpufreq.c:533-560; powernow: powernow.c:237-274). `cpufreq_add_cpu()` calls the driver's init before `cpufreq_statistic_init()` (cpufreq.c:281, 302). With `state_count == 65536` the product is 0, so `_xmalloc(0)` returns `ZERO_BLOCK_PTR` (common/xmalloc_tlsf.c:613-614). That value is non-NULL, so the check at utility.c:118 passes. With 65537 the product wraps to 131,073 entries (1 MiB), and the loop runs on far past the block.

Effect: a host crash. On x86 `ZERO_BLOCK_PTR` is the non-canonical `0xBAD0BAD0BAD0BAD0` (arch/x86/include/asm/config.h:80), so the first store raises #GP in Xen. The reviewer's "writes zeroes starting at address 0x10" is wrong: 0x10 is Linux's `ZERO_SIZE_PTR`. For larger counts the loop corrupts the heap until it faults. The reset isn't even needed: `cpufreq_statistic_update()` writes through the same table on every P-state change (utility.c:84). The `PMSTAT_get_pxstat` copy is safe, because the 8-bit `total` (public/sysctl.h:213) makes `ct > total` true whenever `state_count > 255`, and that skips the `trans_pt` copy (pmstat.c:111-113).

Reach: dom0 only. The table size comes from `XENPF_set_processor_pminfo` (platform_hypercall.c:532) and the reset from `XEN_SYSCTL_get_pmstat` (sysctl.c:171). It needs a non-HWP driver (pmstat.c:69) and a `_PSS` with at least 65,536 entries, which no real firmware has.

Newer code: fixed in r44 and dev-qubes by 09c316130b ("xvmalloc: extend to cover 2-dimensional arrays"). `xvzalloc_array(uint64_t, count, count)` (r44 and dev-qubes pmstat.c:133) makes the allocation fail for such counts, and the reset loop there (pmstat.c:211) never sees an undersized table. Only r43 (4.19.6) keeps the 32-bit product, so this is a backport question for R4.3. No XSA.

Earlier reports: X43-0095-02 (XF43-0095, utility.c:116-117) is the same defect at its allocation. XV-042 gave it code-note and already names the reset loop (utility.c:191) as one of the writers.

## X43-0091R-03 | xen/drivers/acpi/pmstat.c:230 | get_cpufreq_para() fills affected_cpus from a CPU mask that can grow after the size check

The code. `get_cpufreq_para()` requires dom0's `cpu_num` to equal `cpumask_weight(policy->cpus)` (pmstat.c:218-226) and allocates `cpu_num` entries (pmstat.c:228). It then stores one entry per set bit of `policy->cpus`, with no bound on the index (pmstat.c:230-231).

Defect: real. Nothing stops `policy->cpus` from gaining a bit between the check and the loop. For another CPU of the same SW_ALL or SW_ANY `_PSD` domain, `cpufreq_add_cpu()` reuses the existing policy (cpufreq.c:291-294) and sets the new CPU's bit (cpufreq.c:299). It runs from `set_px_pminfo()` under `xenpf_lock`, or from the `CPU_ONLINE` notifier in a tasklet on CPU 0. By then the hotplug hypercall has already dropped its lock (arch/x86/sysctl.c:160, common/sysctl.c:483; platform_hypercall.c:686, 876). `get_cpufreq_para()` holds only `sysctl_lock`. Every CPU added inside the window writes 4 more bytes past the end of the block. A mask that shrinks instead only leaves zeroed entries, which is harmless because the buffer is zeroed.

Effect: a small heap overflow in Xen. Whether it corrupts a live object depends on how the allocator rounded the block.

Reach: dom0 only (`XEN_SYSCTL_pm_op`, `XENPF_set_processor_pminfo`, CPU online). It needs a policy that several CPUs share, that is, a dom0-uploaded `_PSD` with SW_ALL or SW_ANY coordination. One correction to XV-041's reach note for X43-0091-02: powernow doesn't refuse such a policy. Its weight check (powernow.c:223-230) runs only for the first CPU of the domain, right after setting that CPU's own bit, so it always sees 1. Later CPUs join in `cpufreq_add_cpu()` without calling the driver's init (cpufreq.c:290-296). So the window exists with powernow, the default AMD driver in r43, as well as with acpi-cpufreq. No verdict changes.

Newer code: the same loop is in r44 (pm-op.c:132-133) and dev-qubes (pm-op.c:131-132). There the buffer holds `max(cpu_num, freq_num)` entries, so the overflow needs the mask to outgrow both counts. No XSA.

Earlier reports: X43-0091-02 (XF43-0091, the first review of this chunk) is the same loop. XV-041 rated it a duplicate of X44-0300-01, the r44 record that names this overflow as its second defect.

## X43-0091R-04 | xen/drivers/acpi/pmstat.c:466 | do_pm_op() uses the CPU's policy with nothing to keep a concurrent CPU offline from freeing it

The code. `do_pm_op()` checks `cpu_online(op->cpuid)` (pmstat.c:466). Its handlers then load `per_cpu(cpufreq_cpu_policy, op->cpuid)` (pmstat.c:209, 318, 336, 417; `cpufreq_driver_getavg()` and `cpufreq_update_turbo()` in utility.c:375-420). They use the policy across allocations, guest copies, driver hooks and governor stop/start (pmstat.c:228-308, 322-328, 349-403, 425; utility.c:439-487). The only lock held is `sysctl_lock`.

Defect: real. `cpu_down()` runs the `CPU_DOWN_PREPARE` notifiers while the CPU is still online (common/cpu.c:124). `cpufreq_del_cpu()` then frees the statistics and clears the per-CPU pointer (cpufreq.c:398-399). When the policy's mask becomes empty, it also calls the driver's exit hook and frees the mask and the policy (cpufreq.c:403-407). For HW_ALL policies that happens on every offline. The offline runs in a tasklet on CPU 0, started by `continue_hypercall_on_cpu()` (common/domain.c:2172-2213) from `XEN_SYSCTL_cpu_hotplug` (arch/x86/sysctl.c:160), `XENPF_cpu_offline` (platform_hypercall.c:713) or `XENPF_core_parking` (platform_hypercall.c:740). Those hypercalls have already released `sysctl_lock` or `xenpf_lock` (sysctl.c:483, platform_hypercall.c:876). `do_pm_op()` doesn't take `get_cpu_maps()` (cpu.c:50-53), the read side that `cpu_hotplug_begin()` excludes (cpu.c:60-64). So a handler can keep using the policy after it is freed. Examples are the reads and writes in `__cpufreq_set_policy()` and the governor and driver hooks it calls on freed state. In r43's HWP path, `hwp_cpufreq_update()` also reads `per_cpu(hwp_drv_data, cpu)->ret` (hwp.c:513) after the exit hook has set that pointer to NULL (hwp.c:463-470).

Effect: a use after free of the policy and the driver data, or a NULL read, in Xen. The result is a wrong value, heap corruption or a crash.

The reviewer's extra note (in FINDINGS.md, not a LEAD line) says that `on_selected_cpus()` to a CPU that went offline in the window spins forever (smp.c:54, 69). That can't happen from these sysctls. A CPU leaves `cpu_online_map` only inside `stop_machine_run()` (cpu.c:130). That function waits in every state until all other online CPUs have run its tasklet (stop_machine.c:64-67, 110-119). The CPU that runs `do_pm_op()` only gets there after its hypercall returns. So the target stays online for the whole sysctl, and only the `CPU_DOWN_PREPARE` work runs concurrently with it. The same holds for the `PMSTAT_get_cxstat` path (cpu_idle.c:312) and for `arch_acpi_set_pdc_bits()` (acpi/lib.c:140).

Reach: dom0 only, racing `xenpm` against its own CPU offline or core parking. Any Xen cpufreq driver will do, HWP included.

Newer code: unchanged in r44 (pm-op.c:370) and dev-qubes (pm-op.c:369). There the HWP data sits inside the policy (`&policy->drv_data.hwp`, r44 hwp.c:171), so the stale access is to the freed policy itself. No XSA.

Earlier reports: X43-0091-01 (XF43-0091, pmstat.c:467) is this lead. XV-041 rated it a duplicate of X44-0300-01. The r43 cpufreq-core side is X43-0095-05 (XV-042: duplicate X44-0307-03), and `cpufreq_driver_getavg()` is X44-0308-04. All of them need the same fix: serialise these sysctls against CPU hotplug and pminfo upload.
