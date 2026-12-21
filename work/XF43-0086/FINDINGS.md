# Findings for chunk X43-0086 (`r43`, `xen/arch/x86/acpi/cpufreq/cpufreq.c:1-690`)

No security (guest-reachable) leads were found. All 22 functions remain non-guest-reachable (`D0` or `BOOT` init inside this `D0` file) under the Qubes OS 4.3 threat model.

Three clear memory-safety defects reachable only by dom0 (or firmware ACPI tables forwarded by dom0) are recorded below as `code-note` leads.

---

## LEAD X43-0086-01 | xen/arch/x86/acpi/cpufreq/cpufreq.c:457 | code-note: acpi_cpufreq_verify indexes perf->states[perf->platform_limit] without bounds checking

**Classification:** `code-note` (not security; dom0/firmware only).

**Defect:**
`acpi_cpufreq_verify()` indexes `perf->states[perf->platform_limit]` without checking `perf->platform_limit < perf->state_count`:

```c
/* xen/arch/x86/acpi/cpufreq/cpufreq.c:445-460 */
static int cf_check acpi_cpufreq_verify(struct cpufreq_policy *policy)
{
    struct acpi_cpufreq_data *data;
    struct processor_performance *perf;

    if (!policy || !(data = cpufreq_drv_data[policy->cpu]) ||
        !processor_pminfo[policy->cpu])
        return -EINVAL;

    perf = &processor_pminfo[policy->cpu]->perf;

    cpufreq_verify_within_limits(policy, 0,
        perf->states[perf->platform_limit].core_frequency * 1000);

    return cpufreq_frequency_table_verify(policy, data->freq_table);
}
```

In `xen/drivers/cpufreq/cpufreq.c:559-578`, `set_px_pminfo()` writes `pxpt->platform_limit = perf->platform_limit;` (a 32-bit unsigned integer) without checking `perf->platform_limit < pxpt->state_count`. Bounds checking happens only inside `cpufreq_limit_change()` (`xen/drivers/cpufreq/cpufreq.c:182`), which leaves two out-of-bounds heap read paths on `perf->states` (allocated with `perf->state_count` elements of `struct xen_processor_px`, 48 bytes each):

1. Initial full Px upload (`pxpt->init != XEN_PX_INIT`): When `perf->flags == (XEN_PX_PCT | XEN_PX_PSS | XEN_PX_PSD | XEN_PX_PPC)` and `perf->platform_limit >= perf->state_count`, `set_px_pminfo()` skips `cpufreq_limit_change()`, sets `pxpt->init = XEN_PX_INIT`, and calls `cpufreq_cpu_init(cpu)` -> `cpufreq_add_cpu(cpu)` -> `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()`, immediately reading `perf->states[perf->platform_limit]` out of bounds.
2. Subsequent `_PPC` update (`pxpt->init == XEN_PX_INIT`): When `XEN_PX_PPC` carries `perf->platform_limit >= perf->state_count`, `set_px_pminfo()` overwrites `pxpt->platform_limit` before calling `cpufreq_limit_change(cpu)`. `cpufreq_limit_change()` returns `-EINVAL`, but the out-of-bounds value stays stored in `processor_pminfo[cpu]->perf.platform_limit`. Any later policy verification (`SET_CPUFREQ_GOV`, `SET_CPUFREQ_PARA`, CPU hotplug, or S3 resume) then reads `perf->states[perf->platform_limit]` out of bounds in `acpi_cpufreq_verify()`.

**Path:**
- Initial path: `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:217,229` `xsm_platform_op(XSM_PRIV, op->cmd)`, `:532` `XENPF_set_processor_pminfo` / `XEN_PM_PX`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:460,561,577`) -> `cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:682,687`) -> `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:193,314`) -> `__cpufreq_set_policy()` (`xen/drivers/cpufreq/utility.c:441,450`) -> `acpi_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:445,457`).
- Subsequent sysctl path after rejected `XEN_PX_PPC`: `do_sysctl()` (`xen/common/sysctl.c:32,45` `xsm_sysctl(XSM_PRIV, op)`, `:175` `XEN_SYSCTL_pm_op`) -> `do_pm_op()` (`xen/drivers/acpi/pmstat.c:430,489,495`) -> `set_cpufreq_gov()` (`pmstat.c:320,334`) or `set_cpufreq_para()` (`pmstat.c:337,359,370`) -> `__cpufreq_set_policy()` (`utility.c:450`) -> `acpi_cpufreq_verify()` (`cpufreq.c:457`).

**Preconditions (including Qubes OS 4.3 defaults):**
- Caller must be dom0 (`XSM` is disabled in Qubes `r43/xen/.config`: `# CONFIG_XSM is not set`, so dummy `XSM_PRIV` requires `is_control_domain(current->domain)`). Untrusted HVM/PVH qubes, stub domains, and driver domains cannot call `XENPF_set_processor_pminfo` or `XEN_SYSCTL_pm_op`.
- `acpi_cpufreq_driver` must be registered (`cpufreq_controller == FREQCTL_xen`, Intel CPU). Under Qubes 4.3 defaults (`1016-cpufreq-enable-HWP-by-default.patch` in `xen/drivers/cpufreq/cpufreq.c:67-69`), `cpufreq_xen_opts = { CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1`, so Intel hosts try only `CPUFREQ_hwp` by default and do not register `acpi_cpufreq_driver` unless `cpufreq=xen` (or `cpufreq=hwp;xen` on non-HWP Intel) is passed on the Xen command line.
- Dom0 (or a malformed host ACPI `_PPC` table forwarded by dom0 Linux) must pass `platform_limit >= state_count`.

**Duplicate search:**
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 2026-11-22): Still present unfixed at `xen/arch/x86/acpi/cpufreq/acpi.c:340` (`git log -L` shows commit `887cccf03e` removed `cpufreq_drv_data[]` without adding a `platform_limit` check) and `xen/drivers/cpufreq/cpufreq.c:661`.
- Other tree (`r44`): Same unchecked read at `xen/arch/x86/acpi/cpufreq/acpi.c:340` and `xen/drivers/cpufreq/cpufreq.c:659`.
- `xsa-history.tsv`: No XSAs touch `xen/arch/x86/acpi/cpufreq/cpufreq.c`.
- Tracker (`/srv/qubes-lab/tracker`): Recorded for `r44` in `work/XF44-0261/FINDINGS.md` as `X44-0261-01`; no prior `r43` or upstream submission.
- Variants (`xenidx.py similar` and `query` on `r43`): `xen/arch/x86/acpi/cpufreq/powernow.c:196` (`powernow_cpufreq_verify`) has the identical unchecked `perf->states[perf->platform_limit]` read (and `powernow` is registered by default on AMD/Hygon in `r43`).

**Ratings:**
- `defect: medium` — Clear unchecked out-of-bounds heap read with a 32-bit index scaled by 48 bytes (`sizeof(struct xen_processor_px)`), capable of faulting Xen if a bad `platform_limit` is supplied.
- `trigger under Qubes defaults: low` — Dom0/firmware-only (not reachable from guests), and on Qubes 4.3 Intel hosts `acpi_cpufreq_driver` is inactive by default unless `cpufreq=xen` (or `cpufreq=hwp;xen` without HWP) is set on the Xen command line.

---

## LEAD X43-0086-02 | xen/arch/x86/acpi/cpufreq/cpufreq.c:67 | code-note: extract_io indexes data->freq_table with raw _PSS index and reads uninitialized heap memory when states are skipped

**Classification:** `code-note` (not security; dom0/firmware only).

**Defect:**
`acpi_cpufreq_cpu_init()` allocates `data->freq_table` with uninitialized `xmalloc_array(struct cpufreq_frequency_table, (perf->state_count + 1))` (`cpufreq.c:532-533`) and inserts only strictly decreasing frequencies (`cpufreq.c:547-557`), skipping duplicate or non-decreasing `_PSS` entries (`valid_states < perf->state_count`) and terminating the table with `data->freq_table[valid_states].frequency = CPUFREQ_TABLE_END`. Slots `data->freq_table[valid_states + 1 .. perf->state_count]` remain uninitialized heap memory.

Unlike `extract_msr()` (`cpufreq.c:80-83`), which walks `data->freq_table` up to `CPUFREQ_TABLE_END` and uses `data->freq_table[i].index`, `extract_io()` loops over `perf->states[i]` up to `perf->state_count` and indexes `data->freq_table[i].frequency` directly with the raw `_PSS` index `i`:

```c
/* xen/arch/x86/acpi/cpufreq/cpufreq.c:58-70 */
static unsigned extract_io(u32 value, struct acpi_cpufreq_data *data)
{
    struct processor_performance *perf;
    int i;

    perf = data->acpi_data;

    for (i=0; i<perf->state_count; i++) {
        if (value == perf->states[i].status)
            return data->freq_table[i].frequency;
    }
    return 0;
}
```

When `acpi_cpufreq_cpu_init()` skips entries so `valid_states < perf->state_count`:
- If `value == perf->states[i].status` for `i > valid_states` (at least two skipped entries), `extract_io()` reads and returns uninitialized heap memory from `data->freq_table[i].frequency`.
- If `i == valid_states`, it returns `CPUFREQ_TABLE_END` (`~1U`).
- If `i < valid_states` after an earlier skipped entry, it returns the wrong P-state's frequency.

**Path:**
- `do_platform_op()` (`XENPF_set_processor_pminfo` `XSM_PRIV`) / `do_sysctl()` (`XEN_SYSCTL_pm_op` `XSM_PRIV`) / internal `cpufreq_ondemand` timer -> `__cpufreq_driver_target()` (`xen/drivers/cpufreq/utility.c:356,366`) -> `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:364,431`, when `acpi_pstate_strict` is true) -> `check_freqs()` (`cpufreq.c:349,356`) -> `extract_freq()` (`cpufreq.c:87,93`) -> `extract_io()` (`cpufreq.c:58,67`).
- Also reachable via `get_cur_freq_on_cpu()` (`cpufreq.c:328`) -> `extract_freq()` -> `extract_io()` if another CPU in the same host previously enabled `cpufreq_driver.get = get_cur_freq_on_cpu` on `ACPI_ADR_SPACE_FIXED_HARDWARE` while this CPU uses `ACPI_ADR_SPACE_SYSTEM_IO`.

**Preconditions (including Qubes OS 4.3 defaults):**
- Dom0/firmware only (`XSM_PRIV` on `XENPF_set_processor_pminfo` and `XEN_SYSCTL_pm_op`; `# CONFIG_XSM is not set` in Qubes `r43/xen/.config`). No guest-controlled input reaches `extract_io()`.
- Requires `acpi_cpufreq_driver` active (off by default on Intel in Qubes 4.3 due to patch 1016 `cpufreq_xen_cnt = 1`, needs `cpufreq=xen` or `cpufreq=hwp;xen` on non-HWP Intel).
- Requires `perf->control_register.space_id == ACPI_ADR_SPACE_SYSTEM_IO` (`SYSTEM_IO_CAPABLE`, uncommon on modern Intel CPUs which use `FIXED_HARDWARE` MSRs).
- Requires `acpi_pstate_strict=1` on the Xen command line (Qubes/Xen default is `false` at `cpufreq.c:55-56`) to reach `check_freqs()`.
- Requires `_PSS` entries with duplicate or non-decreasing `core_frequency` so `valid_states < perf->state_count` (at least two skipped entries for uninitialized heap read).

**Duplicate search:**
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 2026-11-22): Still present unfixed at `xen/arch/x86/acpi/cpufreq/acpi.c:45` (moved unchanged in `aed2b87eeb`).
- Other tree (`r44`): Same defect at `xen/arch/x86/acpi/cpufreq/acpi.c:45`.
- `xsa-history.tsv`: No XSAs touch `xen/arch/x86/acpi/cpufreq/cpufreq.c`.
- Tracker (`/srv/qubes-lab/tracker`): Recorded for `r44` in `work/XF44-0261/FINDINGS.md` as `X44-0261-02`; no prior `r43` or upstream submission.
- Variants (`xenidx.py similar` on `r43`): `extract_msr()` (`cpufreq.c:72-85`) correctly walks `data->freq_table` up to `CPUFREQ_TABLE_END` via `.index`; `powernow.c` does not have an `extract_io()` equivalent.

**Ratings:**
- `defect: medium` — Clear uninitialized heap memory read (`xmalloc_array` tail) and mismatched array indexing in `extract_io()`.
- `trigger under Qubes defaults: low` — Dom0/firmware only and gated behind multiple non-default conditions (`cpufreq=xen`, `ACPI_ADR_SPACE_SYSTEM_IO`, `acpi_pstate_strict=1`, and skipped `_PSS` entries).

---

## LEAD X43-0086-03 | xen/arch/x86/acpi/cpufreq/cpufreq.c:597 | code-note: acpi_cpufreq_cpu_init publishes cpufreq_drv_data[cpu] early and frees allocations before clearing it on error

**Classification:** `code-note` (not security; dom0-only concurrency bug specific to `r43`).

**Defect:**
In `r43`, `acpi_cpufreq_cpu_init()` stores the newly allocated `data` pointer into the global `cpufreq_drv_data[cpu]` array immediately at line 504 (before `data->acpi_data`, `data->arch_cpu_flags`, and `data->freq_table` are initialized), and on its error paths (`err_freqfree` and `err_unreg`) frees `data->freq_table` and `data` before clearing `cpufreq_drv_data[cpu] = NULL`:

```c
/* xen/arch/x86/acpi/cpufreq/cpufreq.c:500-507 */
    data = xzalloc(struct acpi_cpufreq_data);
    if (!data)
        return -ENOMEM;

    cpufreq_drv_data[cpu] = data;

    data->acpi_data = &processor_pminfo[cpu]->perf;
```

```c
/* xen/arch/x86/acpi/cpufreq/cpufreq.c:596-601 */
err_freqfree:
    xfree(data->freq_table);
err_unreg:
    xfree(data);
    cpufreq_drv_data[cpu] = NULL;

    return result;
```

By contrast, `acpi_cpufreq_cpu_exit()` (`cpufreq.c:608-612`) clears `cpufreq_drv_data[policy->cpu] = NULL` before calling `xfree(data->freq_table)` and `xfree(data)`.

Because `set_px_pminfo()` sets `pxpt->init = XEN_PX_INIT` (`xen/drivers/cpufreq/cpufreq.c:575`) and `cpufreq_add_cpu()` publishes `per_cpu(cpufreq_cpu_policy, cpu) = policy` (`xen/drivers/cpufreq/cpufreq.c:279`) before invoking `acpi_cpufreq_cpu_init(policy)`, all under `xenpf_lock`, a concurrent dom0 `XEN_SYSCTL_pm_op` (serialized only by the separate `sysctl_lock` at `xen/common/sysctl.c:54`) can enter `set_cpufreq_gov()` (`xen/drivers/acpi/pmstat.c:320`, which checks only `if (!old_policy)` and does not require `policy->governor`) -> `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()` (or `get_cur_freq_on_cpu()` / `set_cpufreq_para()` after line 544 sets `policy->governor`):
- Between line 504 and line 532 (or on `err_unreg` before line 599), `acpi_cpufreq_verify()` observes non-NULL `cpufreq_drv_data[policy->cpu]` with `data->freq_table == NULL` and passes NULL to `cpufreq_frequency_table_verify()`, causing a NULL pointer dereference (`table[0].frequency` at `utility.c:259`).
- On `err_freqfree` / `err_unreg` (lines 597-598 before line 599), `data->freq_table` and `data` are freed while `cpufreq_drv_data[cpu]` still points to `data`, exposing a heap use-after-free in concurrent `acpi_cpufreq_verify()` or `get_cur_freq_on_cpu()` readers.

(Note: the broader lack of lock synchronization between `xenpf_lock` in `cpufreq_add_cpu`/`cpufreq_del_cpu` and `sysctl_lock` in `do_pm_op` lives in `xen/drivers/cpufreq/cpufreq.c` and `xen/drivers/acpi/pmstat.c`, outside this chunk.)

**Path:**
- Writer (under `xenpf_lock`): `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:217,229` `XSM_PRIV`, `:532`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:575,577`) -> `cpufreq_cpu_init()` (`cpufreq.c:687`) -> `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:279,281`) -> `acpi_cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:504,596-599`). (Also via CPU hotplug `XENPF_cpu_online` -> `cpu_callback()` -> `cpufreq_add_cpu()`.)
- Concurrent reader (under `sysctl_lock`): `do_sysctl()` (`xen/common/sysctl.c:32,45` `XSM_PRIV`, `:54`, `:175`) -> `do_pm_op()` (`xen/drivers/acpi/pmstat.c:484-497`) -> `set_cpufreq_gov()` (`pmstat.c:320,334`) / `set_cpufreq_para()` (`pmstat.c:337,359,370`) -> `__cpufreq_set_policy()` (`utility.c:450`) -> `acpi_cpufreq_verify()` (`cpufreq.c:450,459`), or `get_cpufreq_para()` (`pmstat.c:251`) -> `get_cur_freq_on_cpu()` (`cpufreq.c:323-328`).

**Preconditions (including Qubes OS 4.3 defaults):**
- Both concurrent hypercalls require dom0 (`XSM_PRIV`, `# CONFIG_XSM is not set` in Qubes `r43/xen/.config`). Not reachable from untrusted guests.
- Requires `acpi_cpufreq_driver` active (off by default on Intel in Qubes 4.3 due to patch 1016 `cpufreq_xen_cnt = 1`, needs `cpufreq=xen` or `cpufreq=hwp;xen` without HWP).
- Requires racing a dom0 `XEN_SYSCTL_pm_op` against `XENPF_set_processor_pminfo` or CPU hotplug online (and for the UAF on `err_freqfree`/`err_unreg`, a failing `acpi_cpufreq_cpu_init`, e.g., unsupported `space_id`, missing `X86_FEATURE_EIST`, allocation failure, or invalid `_PSS` table).

**Duplicate search:**
- Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 2026-11-22): The `cpufreq_drv_data[]` array and `err_unreg` free-before-NULL were eliminated in commit `887cccf03e` ("cpufreq: eliminate cpufreq_drv_data[]", 2026-01-26), which embedded `drv_data.acpi` into `struct cpufreq_policy` and changed `err_freqfree` to `XFREE(data->freq_table)` (the broader `xenpf_lock` vs `sysctl_lock` race on `per_cpu(cpufreq_cpu_policy, cpu)` in `xen/drivers/cpufreq/cpufreq.c` remains).
- Other tree (`r44`): Fixed for `cpufreq_drv_data[]` via commit `887cccf03e` (`r44/xen/arch/x86/acpi/cpufreq/acpi.c:468-471`).
- `xsa-history.tsv`: No XSAs touch `xen/arch/x86/acpi/cpufreq/cpufreq.c`.
- Tracker (`/srv/qubes-lab/tracker`): Not previously reported for `acpi_cpufreq_cpu_init` or `cpufreq_drv_data[]`.
- Variants (`xenidx.py similar` on `r43`): `xen/arch/x86/acpi/cpufreq/powernow.c:216,298-303` (`powernow_cpufreq_cpu_init`) has the identical premature `cpufreq_drv_data[cpu] = data` publication and `xfree(data->freq_table); xfree(data); cpufreq_drv_data[cpu] = NULL;` cleanup order in `r43` (also eliminated in `r44` by commit `887cccf03e`).

**Ratings:**
- `defect: medium` — Clear NULL pointer dereference and heap use-after-free race window on `cpufreq_drv_data[cpu]` in `r43` due to premature publication and free-before-clear across unsynchronized `xenpf_lock` and `sysctl_lock`.
- `trigger under Qubes defaults: low` — Dom0-only race window, requires `cpufreq=xen` on Intel under Qubes 4.3 defaults, and already removed in Xen 4.22 (`r44`) by commit `887cccf03e`.
