# XV-036 variants

For each of the 16 leads I ran `xenidx.py similar` on the function that holds the lead line and two `query` runs that describe the pattern, 48 runs in total, all on r44. `XENIDX-RUNS.txt` has the commands and the top 12 hits of each. Where the index alone wasn't conclusive I also grepped for the pattern itself: every use of `platform_limit`, `x86_mcinfo_next()`, `free(xchg(...))`, `on_each_cpu()`, and lookups followed by `ASSERT()`.

## LEAD V-036-01 | xen/drivers/acpi/pmstat.c:300 | do_get_pm_info() reports state_count - platform_limit with the unchecked platform_limit
VERDICT V-036-01: code-note

Found from X44-0261-01, by grepping every use of `platform_limit` after the similar and query runs. `do_get_pm_info(PMSTAT_get_pxstat)` returns `op->u.getpx.usable = state_count - platform_limit` (pmstat.c:300), and `usable` is a `uint8_t` (public/sysctl.h:224). With the out-of-range `platform_limit` that `set_px_pminfo()` keeps (X44-0261-01), the subtraction wraps and dom0 gets a meaningless count. Only dom0 stores the value, and only dom0 can call `XEN_SYSCTL_get_pmstat` (`xsm_sysctl`, `XSM_PRIV`). The same line is in dev-qubes and staging, and r43 computes it at pmstat.c:102 and copies it out at pmstat.c:128. It belongs in the same report as X44-0261-01: the range check in `set_px_pminfo()` fixes it too.

## Hits checked that are not new variants

| Lead | Hits and greps checked | Result |
|---|---|---|
| X44-0261-01, X44-0262-02 | the two verify hooks of the leads; `amd_cppc_cpufreq_verify()` and `hwp_cpufreq_verify()` don't read `perf->states` (amd-cppc.c:186-192, hwp.c:169-181); `cpufreq_limit_change()` checks before it reads (cpufreq.c:227); every other `platform_limit` use | one new location, V-036-01 |
| X44-0261-02 | `extract_msr()` maps through `.index` (acpi.c:58-61); `acpi_cpufreq_guess_freq()`, `check_freqs()`, `get_cur_val()`; query hits in radix-tree, xz, zstd and the xmalloc helpers | none |
| X44-0262-01 | `acpi_cpufreq_target()` passes `_PSS` positions (acpi.c:282, 322, 430); the amd-cppc and hwp targets don't update the Px statistics, and only acpi.c and powernow.c call `cpufreq_statistic_update()`; the C-state statistics in cpu_idle.c index by state, not by a hardware number | none |
| X44-0262-03 | the acpi, hwp and amd-cppc init hooks take `policy->cur` from the hardware or set 0; query hits are unrelated loop counters (qinval, MSI-X, x86_emulate) | none |
| X44-0264-01 | `do_set_timer_op()` clamps far deadlines (sched/core.c:2044-2078); `vlapic_update_timer()` stays far below the 2^62 ns `stime2tsc()` threshold, since its period is a 32-bit count times the divisor; the guest-TSC conversions and viridian `trc_val()` were handled in XV-020; `ns2ticks()` in the HPET broadcast code (hpet.c:118-124, 166-178) | the HPET conversion wraps for deadlines more than 2^32 ticks away, and a wrapped 0 never leaves the force loop of `hpet_broadcast_enter()`. That is already V-020-01 (XV-020) and X44-0277-01 (XF44-0277), from upstream 5eedd1fa1d; r43 keeps the 10 s cap (r43 hpet.c:24, 170) and staging still has the r44 code. I reached the same result independently, so it gets no new entry |
| X44-0266-01 | lookups followed only by `ASSERT()`: the other one is `late_hwdom_init()` (domain.c:557-558), which isn't built (`CONFIG_LATE_HWDOM` is off) and looks up dom0 at boot; `get_pg_owner()` handles the system domains | none |
| X44-0267-01 | `free(xchg(...))` occurs only in `mca_cap_init()`; `mctelem_xchg_head()` is a lock-free push with no free | none |
| X44-0267-02 | the other `sizeof(struct mc_info)` uses are `mcinfo_clear()` and the `mctelem_init()` call; query hits in vchan, xenconsoled, bunzip2 and the cpu-policy buffer copies have their own bounds | none |
| X44-0267-03, X44-0268-03 | every `x86_mcinfo_next()` use: `x86_mcinfo_reserve()` and `x86_mcinfo_lookup()` stop at `mi_nentries`, the other two are the leads; the ERST record walks parse firmware data at boot or on panic | none |
| X44-0267-04, X44-0268-01 | every `on_each_cpu()` caller in r44: only `do_mc_get_cpu_info()` writes into a caller-sized array | none |
| X44-0267-05, X44-0268-02 | `vmx_add_msr()` stops when the list fills its page (vmcs.c:1536); `copy_msr_to_buffer()` and `copy_leaf_to_buffer()` check their counts; the hypercall continuation, multicall and hypercall-page hits don't walk an array embedded in the argument | none |
| X44-0271-01 | `vm_event_release_slot()`, `active_entry_release()` and the page reference helpers each drop a reference they hold; no other code acks by a caller-supplied cookie | none |
