VERDICT X44-0261-01: code-note
VERDICT X44-0261-02: code-note
VERDICT X44-0262-01: code-note
VERDICT X44-0262-02: code-note
VERDICT X44-0262-03: code-note
VERDICT X44-0264-01: duplicate XEN-KITS-stime2tsc (tracker EXP-U19-02, proofs/xenproject__xen__stime2tsc-overflow; patchless bug report mailed to security@xenproject.org on 16 Dec 2026)
VERDICT X44-0266-01: code-note
VERDICT X44-0267-01: code-note
VERDICT X44-0267-02: code-note
VERDICT X44-0267-03: code-note
VERDICT X44-0267-04: duplicate X44-0268-01 (the same heap overflow seen from the per-CPU callback; do_mca() sizes the buffer and is where the fix goes)
VERDICT X44-0267-05: duplicate X44-0268-02 (the same missing mcinj_count bound seen from the two helpers; one check in do_mca() fixes all three loops)
VERDICT X44-0268-01: code-note
VERDICT X44-0268-02: code-note
VERDICT X44-0268-03: code-note
VERDICT X44-0271-01: code-note

# XV-036: second review of the leads from XF44-0261 to XF44-0272

Second reviewer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every assistant message of this lane). The ten first-review lanes ran only on Gemini 4 Neon: every assistant message in their `out.jsonl` on aws2 is `ai-gateway/gemini/gemini-4-neon`. XF44-0263, 0265 and 0272 noted no leads.

Code read: r44 (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 with the qubes-vmm-xen `main` queue at `9b0525df4bcc`), r43 checked for every lead line, and as newer code QubesOS/xen `dev-qubes` at `119f9b8f47` (22 Nov 2026) and upstream xen.git `staging` at `4d908c5ec8` (files fetched 21 Dec 2026). `DEVQ-DIFF.txt` has the comparisons. Line numbers are r44 unless stated.

Qubes defaults assumed for reach: XSM off, so `XSM_PRIV` means the control domain only (`xen/include/xsm/dummy.h:97-100`); `CONFIG_PV=y`, `CONFIG_PV32` off, and a release build (`# CONFIG_DEBUG is not set`, so `ASSERT()` is compiled out). The `mca` hypercall exists only for PV guests (`xen/include/hypercall-defs.c:294`). `platform_op` and `sysctl` reach their handlers only after `xsm_platform_op()` and `xsm_sysctl()` with `XSM_PRIV`. A live probe on 13 Dec (tracker `work/FINDINGS-R2-CORE-A2`) got `-EPERM` for `mca(physcpuinfo)` from an unprivileged domain. On r44 the default cpufreq driver list is `{ hwp }` only (`drivers/cpufreq/cpufreq.c:68-70`, Qubes patch 1016), so acpi-cpufreq and powernow run only with `cpufreq=xen`. On r43 powernow is the default driver on AMD (`r43 acpi/cpufreq/cpufreq.c:658-661`).

How the verdicts were set. Fifteen leads are real defects that only dom0, firmware tables that dom0 passes on, or hardware machine checks reach. Thirteen are code-notes. Two of the fifteen describe a defect that another lead in this batch already covers on the same code path, so they are marked as duplicates of that lead. X44-0264-01 is reachable from a guest and is our own reported `stime2tsc()` finding. No lead needs a lab test. None of the lead lines changed in dev-qubes or staging, no XSA touched these files (`xsa-history.tsv`), and apart from the timer finding the tracker and the earlier lanes have no report of them.

## X44-0261-01 | xen/arch/x86/acpi/cpufreq/acpi.c:340 | acpi_cpufreq_verify() indexes the P-state table with an unchecked platform_limit

What the code does. `acpi_cpufreq_verify()` caps `policy->max` at `perf->states[perf->platform_limit].core_frequency` (acpi.c:330-344). `platform_limit` is the `_PPC` value dom0 uploads with `XENPF_set_processor_pminfo`. `set_px_pminfo()` stores it without a range check (drivers/cpufreq/cpufreq.c:657-669). The only check, `platform_limit >= state_count` returning `-EINVAL`, is in `cpufreq_limit_change()` (cpufreq.c:227-228). It runs after the store, and only once `pmpt->init` is `XEN_PX_INIT`.

The defect. The bad value reaches the read in two ways. On the first upload with all four flags, `init` isn't set yet, so `cpufreq_limit_change()` is skipped. `cpufreq_cpu_init()`, `cpufreq_add_cpu()` and `__cpufreq_set_policy()` then call the driver's verify hook (utility.c:246), which reads `states[platform_limit]` at once. On a later `_PPC`-only upload, `cpufreq_limit_change()` fails but the value stays in `processor_pminfo[cpu]->perf`. Every later policy change (governor or parameter sysctl, CPU online, S3 resume) then runs verify with it.

Reach. Only dom0: `do_platform_op()` calls `xsm_platform_op(XSM_PRIV)` first (platform_hypercall.c:254). A Linux dom0 forwards the `_PPC` index its own ACPI driver kept, and that driver ignores indices outside the `_PSS` range (Linux `processor_perflib.c`, not re-checked in this lane). So normal firmware doesn't get there. On r44 acpi-cpufreq isn't registered by default.

Effect. A read up to 2^32 × 48 bytes past the `states` array (`struct xen_processor_px` is 48 bytes). A far index faults in Xen. A near one sets a wrong maximum frequency.

Newer code and earlier reports. Unchanged in dev-qubes and staging. r43 has the same read (`acpi/cpufreq/cpufreq.c:457`) and store (`drivers/cpufreq/cpufreq.c:561`). Nothing in the tracker. The same unchecked value is read by `powernow_cpufreq_verify()` (X44-0262-02) and used in `do_get_pm_info()` (V-036-01). One range check in `set_px_pminfo()` fixes all three.

Why code-note. A real missing check on a hypercall field that only the control domain supplies.

## X44-0261-02 | xen/arch/x86/acpi/cpufreq/acpi.c:45 | extract_io() indexes the compacted frequency table with a _PSS index

What the code does. `acpi_cpufreq_cpu_init()` builds `data->freq_table` from `_PSS` and skips any entry whose frequency isn't below the previous kept one. Entry k of the table is therefore the k-th kept state, and its `.index` holds the `_PSS` position (acpi.c:425-435). The table comes from `xmalloc_array()` with `state_count + 1` entries and isn't zeroed (acpi.c:408). Only `valid_states + 1` slots are written. `extract_io()` looks for the port value in `perf->states[i].status` and returns `freq_table[i].frequency` with the same `i` (acpi.c:43-46). `extract_msr()` maps through `.index` correctly (acpi.c:58-61).

The defect. When `_PSS` had skipped entries, `i` is a `_PSS` position, not a table position. The function then returns another state's frequency, `CPUFREQ_TABLE_END` when `i == valid_states`, or an unwritten slot when `i > valid_states`. Every read stays inside the allocation.

Reach. Only for the `SYSTEM_IO` register space. The callers are `check_freqs()` with `acpi_pstate_strict=1` (a boot option, off by default; acpi.c:316) and `get_cur_freq_on_cpu()` through `cpufreq_driver.get`, which `acpi_cpufreq_cpu_init()` installs only for `FIXED_HARDWARE` CPUs (acpi.c:448). `_PSS` comes from dom0 and the port value from the hardware.

Effect. A wrong current frequency. `check_freqs()` then fails and the transition returns `-EAGAIN` (acpi.c:316-319), or dom0 reads a wrong or never-written 32-bit value back. No memory corruption.

Newer code and earlier reports. Same in dev-qubes, staging and r43 (`acpi/cpufreq/cpufreq.c:58-67`). Nothing in the tracker.

Why code-note. A wrong-index bug on a path that only dom0 and firmware data drive.

## X44-0262-01 | xen/arch/x86/acpi/cpufreq/powernow.c:115 | the hardware P-state number is used as a _PSS index for the Px statistics

What the code does. `powernow_cpufreq_cpu_init()` stores `perf->states[i].control & 7`, the AMD hardware P-state number, in `freq_table[].index` (powernow.c:263). `powernow_cpufreq_target()` takes `next_perf_state` from that field and writes it to `MSR_PSTATE_CTRL`. It also passes it to `cpufreq_statistic_update()` as the `to` index and stores it in `perf->state`, which becomes the next `from` (powernow.c:104-133). The statistics are indexed by `_PSS` position: `pt[]` has `state_count` entries and `trans_pt[]` has `state_count`² entries (pmstat.c:124-153). `cpufreq_statistic_update()` updates `pt[to]`, `pt[from]` (through `cpufreq_residency_update()`) and `trans_pt[from * state_count + to]` with no bound (pmstat.c:53-97). The acpi-cpufreq driver passes `_PSS` positions (acpi.c:282, 322, 430) and is fine.

The defect. When the hardware numbers don't match the `_PSS` positions, the counts land on the wrong states. When a number is `>= state_count`, the updates go past the end of `pt[]` and `trans_pt[]`. Examples are a two-entry `_PSS` with control values 0 and 2, or anything dom0 uploads. `do_get_pm_info()` repeats the residency update with the stored `u.cur` (pmstat.c:276).

Reach. The control values come from the `_PSS` that dom0 uploads, copied unchecked (cpufreq.c:629). Transitions come from the ondemand governor or dom0 sysctls. powernow is the default AMD driver on r43; on r44 it runs only with `cpufreq=xen`. A guest can make the CPU busy or idle, but it can't choose the index.

Effect. 64-bit increments and additions (`count++`, `residency += delta`, `trans_pt[...]++`) into Xen heap memory past the two arrays, or wrong statistics when the indices stay in range.

Newer code and earlier reports. Same in dev-qubes, staging and r43 (powernow.c:115, 130, 274). Nothing in the tracker.

Why code-note. A real out-of-bounds write whose index only dom0-supplied firmware data sets.

## X44-0262-02 | xen/arch/x86/acpi/cpufreq/powernow.c:196 | powernow_cpufreq_verify() indexes the P-state table with an unchecked platform_limit

This is the read of X44-0261-01 in the AMD driver (powernow.c:186-200). It has the same two paths from `set_px_pminfo()` and is likewise reachable only from dom0. It matters more on r43, where powernow is the default AMD driver. Unchanged in dev-qubes, staging and r43 (powernow.c:196). It stays a separate code-note because it is a separate read in another file, but it belongs in the same report as X44-0261-01: the range check in `set_px_pminfo()` fixes both.

## X44-0262-03 | xen/arch/x86/acpi/cpufreq/powernow.c:284 | powernow_cpufreq_cpu_init() sets policy->cur from the slot after the last one written

What the code does. After the table loop, `i` is `min(state_count, max_hw_pstate + 1)` (powernow.c:258), and the function sets `policy->cur = freq_table[i].frequency` (powernow.c:284). The table has `state_count + 1` slots, so the index is in bounds. Slot `valid_states` holds `CPUFREQ_TABLE_END`, and the slots after it are never written (`xmalloc_array()`, powernow.c:239).

The defect. With no skipped entry, `i == valid_states` and `cur` becomes the end marker `0xfffffffe`. With skipped entries, `cur` is an unwritten slot. Neither is a frequency.

Reach. Every powernow CPU init, which dom0's `_PSS` upload, CPU online or S3 resume triggers. The data comes from dom0 and firmware.

Effect. A bogus current frequency. The governors compare against it and then choose targets from the table (utility.c:115-186), and dom0 reads it back (pm-op.c:148, 179). If the unwritten slot reads 0, the ondemand governor's start check fails (cpufreq_ondemand.c:232). No out-of-bounds access.

Newer code and earlier reports. Same in dev-qubes, staging and r43 (powernow.c:295). Nothing in the tracker.

Why code-note. A real initialisation bug whose effect is a wrong value, on a dom0 and firmware path.

## X44-0264-01 | xen/arch/x86/apic.c:1222 | reprogram_timer() passes far guest deadlines to stime2tsc()

What the code does. In TSC-deadline mode, `reprogram_timer()` writes `stime2tsc(timeout)` to `MSR_IA32_TSC_DEADLINE` with no bound (apic.c:1220-1224). The `APIC_TMICT` branch below it saturates (apic.c:1226-1238). `stime2tsc()` scales the positive delta with `scale_delta()`, which shifts left before it multiplies (time.c:1179-1199, 136-151).

The defect, reach and effect. A guest sets a timer as far as `STIME_MAX - 1` with `VCPUOP_set_singleshot_timer`, `SCHEDOP_poll` or the vLAPIC TSC-deadline MSR. On CPUs above 2 GHz the shift is at least 2, so a delta of 2^62 ns or more loses its top bits. The programmed deadline is then in the past, and the timer interrupt fires again and again while the timer stays pending, so the host CPU stops scheduling.

Newer code and earlier reports. Unchanged in dev-qubes and staging (apic.c:1222, time.c:143). r43 has the same code (apic.c:1309, time.c:141). This is our own finding EXP-U19-02 (tracker `proofs/xenproject__xen__stime2tsc-overflow`, with a patch and live traces), reported to security@xenproject.org on 16 Dec 2026. XV-002 (X44-0017-02), XV-003 (X44-0022-01, X44-0051-02) and XV-020 (X44-0186-01) recorded the same duplicate for other callers. The HPET broadcast conversion has a separate defect, already recorded as V-020-01 (see VARIANTS.md).

Why duplicate. The same sink and the same guest paths as the reported finding.

## X44-0266-01 | xen/arch/x86/cpu/mcheck/mcaction.c:84 | mc_memerr_dhandler() uses a NULL domain for frames owned by dom_io

What the code does. On a memory error, `mc_memerr_dhandler()` calls `offline_page()`. When the page has an owner, it takes the owner's domid from the status word (mcaction.c:53, 71-73). It skips `DOMID_XEN`, calls `BUG()` on `DOMID_COW`, then runs `d = rcu_lock_domain_by_id(domid)` with only `ASSERT(d)` as a check (mcaction.c:81-85). Next comes `unmmap_broken_page(d, ...)`, which reads `d->options` through `is_hvm_domain()` (vmce.c:522-528). After that come `d->domain_id`, `domain_crash(d)` and `rcu_unlock_domain(d)`.

The defect. `offline_page()` reports any owner, system domains included (page_alloc.c:1770-1781). `rcu_lock_domain_by_id()` searches only the domain hash (domain.c:1212-1225, 1243-1256). System domains return from `domain_create()` before they are added to it (domain.c:1002-1004). dom_io owns every frame below 1 MiB (mm.c:288-295), and `page_is_offlinable()` accepts any conventional RAM frame (mm.c:422-425). So a memory error on conventional RAM below 1 MiB gives `mc_domid == DOMID_IO` and `d == NULL`. The PoD check returns 0 for dom_io (p2m-pod.c:421-456). A second, narrower way is an owner destroyed between `offline_page()` dropping its page reference and the lookup. With `CONFIG_DEBUG` off, the `ASSERT()` is compiled out.

Reach. Intel hosts only, through the SRAO and SRAR handlers in the machine-check softirq (mce_intel.c:268-274, 359-360). It takes a real hardware memory error on such a frame, or dom0's error injection through `do_mca` (`XSM_PRIV`). No guest chooses the frame or causes the error.

Effect. A NULL dereference in Xen, so the host crashes where the memory error should have been handled. A debug build fails the `ASSERT()` instead.

Newer code and earlier reports. mcaction.c is identical in r43, dev-qubes and staging. XF44-0084 looked at system domains here but stopped at the `DOMID_XEN` filter. Nothing else in the tracker or the lanes.

Why code-note. A real defect that only hardware events or dom0 reach.

## X44-0267-01 | xen/arch/x86/cpu/mcheck/mce.c:668 | mca_cap_init() frees the old mca_allbanks right after swapping it out

What the code does. When a CPU comes up with more MCA banks than `mca_allbanks->num`, `mca_cap_init()` builds a new bank set and runs `mcabanks_free(xchg(&mca_allbanks, all))` (mce.c:658-669). The readers load the pointer with no lock or RCU: the #MC handler (mce.c:446), the AMD poller (amd_nonfatal.c:75), `intel_mce_post_reset()` (mce_intel.c:809), `set_poll_bankmask()` (mce.c:630) and dom0's `do_mca()` (mce.c:1473, 1548, 1578). It is the only xchg-then-free in r44.

The defect. A reader on another CPU can hold the old pointer and read `num` and `bank_map` after they were freed, and possibly after the memory was reused.

Reach. Only while a CPU with more banks than every earlier one comes online, at boot or through dom0's `XENPF_cpu_online`, on hardware with uneven bank counts. A #MC, the poller or a `do_mca` call must also run at that moment. No guest controls any of it.

Effect. A read after free: a wrong bank mask, or a fault if the memory was reused.

Newer code and earlier reports. Same in r43 (mce.c:667), dev-qubes and staging. Upstream commit 532988dccc (Sep 2025) fixed how the new set is filled but kept the immediate free. Nothing in the tracker.

Why code-note. A real lifetime race, reachable only at boot, from dom0 or from hardware.

## X44-0267-02 | xen/arch/x86/cpu/mcheck/mce.c:835 | x86_mcinfo_reserve() allows 8 bytes past struct mc_info

What the code does. The space check uses `end1 = (uint8_t *)mic_base + sizeof(struct mc_info)`, where `mic_base` is `mi->mi_data`, 8 bytes into the struct (mce.c:828-838). `struct mc_info` is 768 bytes: an 8-byte header and `mi_data[95]` (xen-mca.h:222-230).

The defect. The bound is 8 bytes too large, so an entry may end at `mi + 776`. The entry sizes are 32 (global), 48 (bank), 520 (extended) and 24 (recovery), all multiples of 8. A record therefore passes 760 bytes of `mi_data` only by reaching exactly 768, and that needs the Intel extended entry plus 216 bytes of bank and recovery entries, for example four banks and one recovery entry. `memset()` and the entry fields then write `mi + 768` to `mi + 775` (mce.c:848-850, mcaction.c:16-26).

Reach. Intel hosts with `MCG_EXT_P` when `MCG_STATUS.EIPV` is set (mce_intel.c:205-209), with enough banks logged in one record, from a hardware machine check or dom0's injection.

Effect. Every `mc_info` lives in an mctelem slot of `(768 & ~0xf) + 0x10` = 784 bytes (mce.c:796, mctelem.c:340-357). The 8 bytes therefore land in the slot's own padding, not in another object. `XEN_MC_fetch` copies only 768 bytes (mce.c:1412), so dom0 gets the last entry without its final 8 bytes, and the two size-terminated walks (X44-0267-03, X44-0268-03) can read past the struct.

Newer code and earlier reports. Same in r43 (mce.c:837), dev-qubes and staging. Nothing in the tracker.

Why code-note. A real off-by-8 bound with a contained effect, reachable only from hardware or dom0.

## X44-0267-03 | xen/arch/x86/cpu/mcheck/mce.c:943 | x86_mcinfo_dump() walks the record until it finds a zero size

What the code does. After finding the first bank entry, the loop steps with `x86_mcinfo_next()` and stops only on `mic->size == 0` (mce.c:921-946). It never consults `mi_nentries`, unlike `x86_mcinfo_lookup()` (xen-mca.h:299-316).

The defect. The walk relies on a zero header after the last entry. `mcinfo_clear()` zeroes the 768 bytes of the struct (mce.c:815-819), so that header exists whenever the entries end before `mi + 760`. The only record that ends later is the 768-byte one from X44-0267-02. Its next header is at `mi + 776`, in the slot's last 8 bytes. Nothing writes those bytes after `xvmalloc_array()` allocated them (mctelem.c:344). The array is larger than a page, so its pages come from `vmalloc()` and `alloc_domheap_page()` (vmap.c:294, 376-380).

Reach. The paths that dump a record: `mce_delayed_action()` (mce.c:1802, 1814), the panic dump and the pollers. Only hardware or dom0 injection.

Effect. Scrubbed pages hold `SCRUB_PATTERN`, which is 0 in a release build (scrub.h:7-11). The walk then stops after reading 4 bytes past the struct, still inside the slot. In a debug build the pattern is `0xc2`, so the walk goes on into the next slot. Reads only.

Newer code and earlier reports. Same in r43 (mce.c:946), dev-qubes and staging. Nothing in the tracker. `mce_action()` has the same loop (X44-0268-03).

Why code-note. A real missing bound that only the record from X44-0267-02 exposes. Bounding the loop by `mi_nentries`, or fixing the reserve check, removes it.

## X44-0267-04 | xen/arch/x86/cpu/mcheck/mce.c:973 | the callback side of the XEN_MC_physcpuinfo overflow

`do_mc_get_cpu_info()` writes a whole `xen_mc_logical_cpu_t` to `log_cpus[cindex]`, where `cindex` counts the online CPUs below the one it runs on (mce.c:959-972). It isn't told the array length. This is the write of the overflow that X44-0268-01 describes from `do_mca()`, which sizes the array, and one change in `do_mca()` fixes both. Same in r43 (mce.c:974), dev-qubes and staging.

## X44-0267-05 | xen/arch/x86/cpu/mcheck/mce.c:1132 | the helper side of the missing mcinj_count bound

`x86_mc_msrinject_verify()` and `x86_mc_msrinject()` loop over `mcinj_msr[]` up to `mcinj_count` (mce.c:1132, 1239). They read past the 8-entry array when the count is larger, and `do_mca()` doesn't prevent that. X44-0268-02 describes the same missing check and covers both loops. One check in `do_mca()` fixes all three. Same in r43 (mce.c:1138, 1245), dev-qubes and staging.

## X44-0268-01 | xen/arch/x86/cpu/mcheck/mce.c:1453 | XEN_MC_physcpuinfo allocates for the caller's count and fills one slot per online CPU

What the code does. With a non-null `info` handle, `do_mca()` allocates `nlcpu = min(num_online_cpus(), ncpus)` entries (mce.c:1442-1456) and runs `do_mc_get_cpu_info()` on every online CPU (mce.c:1457). Each CPU writes slot `cindex`, which runs from 0 to `num_online_cpus() - 1` (mce.c:965-1010). No CPU-map lock is held between the count and the call.

The defect. If `ncpus` is below the number of online CPUs, or a CPU comes online between the count and `on_each_cpu()`, the last CPUs write 304-byte records (`sizeof(xen_mc_logical_cpu_t)`) past the allocation.

Reach. Only dom0. `do_mca()` calls `xsm_do_mca(XSM_PRIV)` before it copies the argument (mce.c:1362-1367), and the hypercall exists only for PV guests. A Linux dom0 first asks with a null handle and then passes the count back (Linux `drivers/xen/mcelog.c`, not re-checked in this lane). It overflows only if a CPU comes online between the two calls, or if a caller passes a smaller count.

Effect. A Xen heap overflow of 304 bytes of CPU description data per missing slot.

Newer code and earlier reports. Same in r43 (mce.c:1457), dev-qubes and staging. Nothing in the tracker.

Why code-note. A real heap overflow that only the control domain can trigger.

## X44-0268-02 | xen/arch/x86/cpu/mcheck/mce.c:1490 | XEN_MC_msrinject has no upper bound on mcinj_count

What the code does. `do_mca()` copies `struct xen_mc` (152 bytes) to its stack as `curop` (mce.c:1340, 1366). For `XEN_MC_msrinject`, `mcinj_msr[MC_MSRINJ_MAXMSRS]`, 8 entries, ends exactly at the end of that copy (xen-mca.h:380-390). The code rejects only `mcinj_count == 0` (mce.c:1489-1490). Three loops then run up to `mcinj_count`. The `MC_MSRINJ_F_GPADDR` translation reads each value and writes back the translated address (mce.c:1513-1531). `x86_mc_msrinject_verify()` checks the MSR numbers (mce.c:1132-1200). `x86_mc_msrinject()` writes or interposes them on the target CPU (mce.c:1239-1251).

The defect. A count above 8 walks the Xen stack beyond `curop`: all three loops read past it, and the GPADDR loop writes in place. For a PV target domain the write puts back the same value, because `get_gfn()` returns the gfn itself for untranslated domains (asm/p2m.h:471-478). For an HVM or PVH domid, any stack word that reads as a mapped gfn is replaced by a machine address.

Reach. Only dom0, as for X44-0268-01. `tools/misc/xen-mceinj` flushes at 8 entries (xen-mceinj.c:279-297).

Effect. Stack reads, and with GPADDR and a translated target domain, stack writes in Xen. A very large count runs off the stack and faults. The verify loop rejects most stack words as unknown MSRs, but only after the GPADDR loop has run.

Newer code and earlier reports. Same in r43 (mce.c:1493, 1138, 1245), dev-qubes and staging. Nothing in the tracker.

Why code-note. A real missing bound on a hypercall field that only the control domain supplies.

## X44-0268-03 | xen/arch/x86/cpu/mcheck/mce.c:1762 | mce_action() walks the record until it finds a zero size

This loop has the same shape as X44-0267-03 (mce.c:1760-1780): it stops on `mic->size == 0`, not on `mi_nentries`. The recovery handler adds an entry to the same record during the walk (mcaction.c:16), which is how the 768-byte record of X44-0267-02 comes about, and the walk then reads the header at `mi + 776`. Reach: the machine-check softirq through `mce_delayed_action()` (mce.c:1795), from hardware or dom0 injection. The effect and the fix are those of X44-0267-03. Same in r43 (mce.c:1762), dev-qubes and staging.

Why code-note. A separate loop with the same missing bound, so it needs its own change unless the reserve check is fixed.

## X44-0271-01 | xen/arch/x86/cpu/mcheck/mctelem.c:541 | repeated acks of the head entry drop the reference of a fetch in progress

What the code does. A committed entry holds one reference until dom0 acks it. `XEN_MC_fetch` takes a second reference in `mctelem_consume_oldest_begin()`, drops `processing_lock`, copies the record to dom0 and releases its reference in `mctelem_consume_oldest_end()` (mctelem.c:504-529, mce.c:1407-1421). `mctelem_ack()` releases a reference whenever the cookie equals the processing head (mctelem.c:531-544). Nothing marks an entry as acked.

The defect. Two acks of the head while a fetch is copying it drop both references, so the entry is freed and the head moves on (mctelem.c:320-331). The fetch then copies a freed record and calls `consume_oldest_end()`, which hits `BUG_ON(tep != head)` (mctelem.c:325). If the slot was reused as the new head, it instead drops a reference it doesn't hold.

Reach. Only dom0 (`do_mca`, `XSM_PRIV`), with two vCPUs issuing an overlapping fetch and duplicate acks. Linux's mcelog driver serialises these calls, so only a misbehaving dom0 does this.

Effect. A host `BUG()`, or a freed record copied to dom0.

Newer code and earlier reports. Same in r43 (mctelem.c:543), dev-qubes and staging. Nothing in the tracker.

Why code-note. A real reference-count defect that only the control domain can trigger.
