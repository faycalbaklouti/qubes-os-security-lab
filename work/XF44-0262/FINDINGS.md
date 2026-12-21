# Findings — X44-0262

No guest-reachable security vulnerabilities were found in chunk `X44-0262` (`xen/arch/x86/acpi/cpufreq/hwp.c:1-594`, `xen/arch/x86/acpi/cpufreq/powernow.c:1-318`, tree `r44`). All 30 functions remain unreachable from untrusted HVM/PVH qubes, PV stub domains, and PCI-passthrough driver domains under Qubes OS defaults.

Three clear memory-safety defects in `xen/arch/x86/acpi/cpufreq/powernow.c` (all reachable only via dom0 / host ACPI firmware input, outside the untrusted-guest threat model) are recorded below as `code-note` leads.

---

## LEAD X44-0262-01 | xen/arch/x86/acpi/cpufreq/powernow.c:115 | code-note: powernow_cpufreq_target passes hardware P-state ID to cpufreq_statistic_update causing OOB heap writes

**Classification:** `code-note` (not security under the Qubes OS threat model; dom0 and host ACPI `_PSS` firmware data only).

**Defect description:**
`powernow_cpufreq_cpu_init()` populates `data->freq_table[valid_states].index` with the 3-bit AMD hardware P-state register value (`perf->states[i].control & HW_PSTATE_MASK`, range `0..7`) rather than the `_PSS` array index `i`:

```c
/* xen/arch/x86/acpi/cpufreq/powernow.c:258-267 */
    for (i = 0; i < perf->state_count && i <= info.max_hw_pstate; i++) {
        if (i > 0 && perf->states[i].core_frequency >=
            data->freq_table[valid_states-1].frequency / 1000)
            continue;

        data->freq_table[valid_states].index = perf->states[i].control & HW_PSTATE_MASK;
        data->freq_table[valid_states].frequency =
            perf->states[i].core_frequency * 1000;
        valid_states++;
    }
```

In `powernow_cpufreq_target()`, `next_perf_state` is loaded from `data->freq_table[next_state].index` (even though its declaration comment at line 90 describes it as `/* Index into perf table */`) and passed directly both to `transition_pstate()` (as the hardware P-state command for `MSR_PSTATE_CTRL`) and to `cpufreq_statistic_update()` as a `_PSS` table index, then saved into `perf->state`:

```c
/* xen/arch/x86/acpi/cpufreq/powernow.c:104-135 */
    next_perf_state = data->freq_table[next_state].index;
    ...
    if (policy->shared_type == CPUFREQ_SHARED_TYPE_HW &&
        likely(policy->cpu == smp_processor_id())) {
        transition_pstate(&next_perf_state);
        cpufreq_statistic_update(policy->cpu, perf->state, next_perf_state);
    } else {
        ...
        for_each_cpu(cpu, &online_policy_cpus)
            cpufreq_statistic_update(cpu, perf->state, next_perf_state);
    }

    perf->state = next_perf_state;
```

However, `cpufreq_statistic_init()` (`xen/drivers/acpi/pmstat.c:120-143`) allocates `pxpt->u.pt` with `perf->state_count` elements (`xzalloc_array(struct pm_px_val, count)`) and `pxpt->u.trans_pt` with `count * count` elements (`xvzalloc_array(uint64_t, count, count)`). `cpufreq_statistic_update()` (`xen/drivers/acpi/pmstat.c:72-97`) indexes both arrays directly with `from` and `to` without bounds checking:

```c
/* xen/drivers/acpi/pmstat.c:86-93 */
    pxpt->u.last = from;
    pxpt->u.cur = to;
    pxpt->u.pt[to].count++;

    cpufreq_residency_update(cpu, from); /* writes pxpt->u.pt[from].residency */

    pxpt->u.trans_pt[from * pmpt->perf.state_count + to]++;
```

`set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:621-642`) copies `perf->states[i].control` without validating `(control & HW_PSTATE_MASK) < perf->state_count`. Whenever any active `_PSS` entry has `(perf->states[i].control & 0x7) >= perf->state_count` (for example, a 2- or 3-state `_PSS` table with non-contiguous hardware P-state IDs such as `0, 2` or `0, 1, 3`, or dom0 supplying `control & 7` up to `7` with `state_count == 2`), `powernow_cpufreq_target()` writes out of bounds past both `pxpt->u.pt` (`xmalloc` heap) and `pxpt->u.trans_pt` (`xvmalloc` heap). Because `perf->state` is then set to `next_perf_state`, subsequent transitions and `do_get_pm_info(PMSTAT_get_pxstat)` (`cpufreq_residency_update(op->cpuid, pxpt->u.cur)` at `pmstat.c:267`) also write out of bounds to `pxpt->u.pt[from].residency`.

By contrast, `acpi_cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/acpi.c:430`) stores the `_PSS` array index `i` in `data->freq_table[valid_states].index`, and `acpi_cpufreq_target()` looks up `perf->states[next_perf_state].control` separately for the hardware write.

**Call path:**
- `_PSS` upload: `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`) -> `XENPF_set_processor_pminfo` (`XEN_PM_PX`, `:565-581`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:561,621-642,675`) -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` (`cpufreq.c:360,382,398`) -> `powernow_cpufreq_cpu_init()` (`powernow.c:263`) and `cpufreq_statistic_init()` (`pmstat.c:99`).
- Transition trigger: `__cpufreq_driver_target()` (`xen/drivers/cpufreq/utility.c:193,203`) -> `powernow_cpufreq_target()` (`powernow.c:83,104,115,130`) -> `cpufreq_statistic_update()` (`xen/drivers/acpi/pmstat.c:72,88-93`), invoked from `do_dbs_timer()` -> `dbs_check_cpu()` (`cpufreq_ondemand.c:99,114,154,174`), `CPUFREQ_GOV_LIMITS` (`cpufreq_ondemand.c:304,307`; `cpufreq_misc_governors.c:49,52,55,152,194`), or `write_userspace_scaling_setspeed()` (`cpufreq_misc_governors.c:82` via `do_sysctl(XEN_SYSCTL_pm_op)`, `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`).

**Preconditions and Qubes OS defaults:**
- Caller uploading `_PSS` must pass `xsm_platform_op(XSM_PRIV, ...)` (dom0 only; `CONFIG_XSM` is disabled in Qubes `xen/.config`, so `xsm_default_action(XSM_PRIV)` requires `is_control_domain(current->domain)`).
- `CONFIG_HAS_CPUFREQ=y` (enabled in Qubes `xen/.config`), `CONFIG_AMD=y` (default `y` in `xen/arch/x86/Kconfig.cpu`), and `CONFIG_PM_STATS=y` (default `y` in `xen/common/Kconfig:663`).
- AMD or Hygon host with `X86_FEATURE_HW_PSTATE` running the `powernow` cpufreq driver. Under Qubes R4.3.2 (`r43`), `powernow_register_driver()` is called unconditionally for AMD/Hygon (`r43/xen/arch/x86/acpi/cpufreq/cpufreq.c:658-661`), so `powernow` is the default driver on AMD. Under Qubes R4.4 (`r44`), Qubes patch `1016-cpufreq-enable-HWP-by-default.patch` sets `cpufreq_xen_opts = { CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1` (`xen/drivers/cpufreq/cpufreq.c:68-70`), so AMD hosts in `r44` use `powernow` only when `cpufreq=xen` is specified on the Xen command line (whereas upstream Xen 4.22.0 defaults to `CPUFREQ_xen`, i.e., `powernow` on AMD).
- Requires `_PSS` data where at least one active entry has `(control & 0x7) >= state_count` (either sparse firmware `_PSS` hardware P-state IDs or dom0-supplied `XENPF_set_processor_pminfo` data).

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `xen/arch/x86/acpi/cpufreq/powernow.c` is byte-identical to `r44`; bug is present since initial import `fd9d7bdc9e9` (2008) and `c1fc9e2ecb9` (2012).
- **`r43` tree:** Identical bug present at `xen/arch/x86/acpi/cpufreq/powernow.c:104,115,130,274`.
- **`xsa-history.tsv`:** No historical XSAs (`-`) for `powernow.c` or `pmstat.c`.
- **Tracker and `submissions.md` / `JUDGE-QUEUE`:** No prior finding or submission for `powernow_cpufreq_target` or `cpufreq_statistic_update`.
- **Variants (`xenidx.py similar` and `query`):** Checked `acpi_cpufreq_target` (`acpi.c:282,322` — safe, stores `_PSS` index `i` at `acpi.c:430`), `amd_cppc_cpufreq_target` (`amd-cppc.c:221` — does not call `cpufreq_statistic_update`), and `hwp_cpufreq_target` (`hwp.c:201` — does not call `cpufreq_statistic_update`). Specific to `powernow.c` (plus lack of defensive bounds check in `pmstat.c:cpufreq_statistic_update`).

**Ratings:**
- `defect: high` — Clear out-of-bounds Xen heap writes to both `pxpt->u.pt[]` (`xmalloc`) and `pxpt->u.trans_pt[]` (`xvmalloc`) during normal frequency transitions whenever `(perf->states[i].control & 0x7) >= perf->state_count`.
- `trigger under Qubes defaults: low` — Dom0/ACPI firmware only (not reachable by untrusted guests); requires an AMD/Hygon host running `powernow` (default on AMD in `r43`, requires `cpufreq=xen` on `r44`) and sparse or crafted `_PSS` hardware P-state control values (`control & 7 >= state_count`).

---

## LEAD X44-0262-02 | xen/arch/x86/acpi/cpufreq/powernow.c:196 | code-note: powernow_cpufreq_verify indexes perf->states[perf->platform_limit] without bounds checking

**Classification:** `code-note` (not security under the Qubes OS threat model; dom0 and host ACPI `_PPC` firmware data only).

**Defect description:**
`powernow_cpufreq_verify()` indexes `perf->states[perf->platform_limit]` without verifying `perf->platform_limit < perf->state_count`:

```c
/* xen/arch/x86/acpi/cpufreq/powernow.c:186-200 */
static int cf_check powernow_cpufreq_verify(struct cpufreq_policy *policy)
{
    struct processor_performance *perf;

    if ( !policy || !processor_pminfo[policy->cpu] )
        return -EINVAL;

    perf = &processor_pminfo[policy->cpu]->perf;

    cpufreq_verify_within_limits(policy, 0,
        perf->states[perf->platform_limit].core_frequency * 1000);

    return cpufreq_frequency_table_verify(policy,
                                          policy->drv_data.acpi.freq_table);
}
```

In `xen/drivers/cpufreq/cpufreq.c:658-677`, `set_px_pminfo()` copies `pxpt->platform_limit = perf->platform_limit;` (a 32-bit `uint32_t`) without checking `perf->platform_limit < pxpt->state_count`. The only bounds check is inside `cpufreq_limit_change()` (`xen/drivers/cpufreq/cpufreq.c:225`), leaving two out-of-bounds read paths:

1. **Initial Px upload (`pmpt->init != XEN_PX_INIT`):** When `perf->flags == (XEN_PX_PCT | XEN_PX_PSS | XEN_PX_PSD | XEN_PX_PPC)` with `perf->platform_limit >= perf->state_count`, `set_px_pminfo()` skips `cpufreq_limit_change()`, sets `pmpt->init = XEN_PX_INIT`, and calls `cpufreq_cpu_init(cpu)` -> `cpufreq_add_cpu(cpu)` -> `__cpufreq_set_policy()` -> `powernow_cpufreq_verify()`, immediately reading `perf->states[perf->platform_limit]` out of bounds (scaled by `sizeof(struct xen_processor_px) == 48` bytes).
2. **Subsequent `_PPC` update (`pmpt->init == XEN_PX_INIT`):** When `XEN_PX_PPC` supplies `perf->platform_limit >= perf->state_count`, `set_px_pminfo()` overwrites `pxpt->platform_limit` at line 660 before calling `cpufreq_limit_change(cpu)`. Even though `cpufreq_limit_change()` rejects the call with `-EINVAL`, the out-of-bounds value remains stored in `processor_pminfo[cpu]->perf.platform_limit`, so any subsequent `SET_CPUFREQ_GOV`, `SET_CPUFREQ_PARA`, CPU hotplug, or S3 resume invokes `__cpufreq_set_policy()` -> `powernow_cpufreq_verify()` and reads out of bounds.

**Call path:**
- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`) -> `XENPF_set_processor_pminfo` (`XEN_PM_PX`, `:565-581`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:561,660,675`) -> `cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:252`) -> `cpufreq_add_cpu()` (`cpufreq.c:263,398`) -> `__cpufreq_set_policy()` (`xen/drivers/cpufreq/utility.c:235,246`) -> `powernow_cpufreq_verify()` (`powernow.c:186,196`).
- After a rejected `XEN_PX_PPC` update: `do_sysctl()` (`xen/common/sysctl.c:45`, `xsm_sysctl(XSM_PRIV, op)`) -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`) -> `set_cpufreq_gov()`/`:224` or `set_cpufreq_para()`/`:251,263` -> `__cpufreq_set_policy()` -> `powernow_cpufreq_verify()` (`powernow.c:196`).

**Preconditions and Qubes OS defaults:**
- Caller must pass `XSM_PRIV` (dom0 only; `CONFIG_XSM` is disabled in Qubes `xen/.config`).
- `CONFIG_HAS_CPUFREQ=y`, `CONFIG_AMD=y` (default `y`), and `CONFIG_PM_OP=y` (default `y`, needed only for the post-boot `sysctl` path).
- AMD/Hygon host with `X86_FEATURE_HW_PSTATE` running `powernow` (default on AMD in Qubes `r43`; requires `cpufreq=xen` on `r44` due to Qubes patch `1016`).
- Requires dom0 (or a malformed host ACPI `_PPC` value forwarded by dom0 Linux) to pass `platform_limit >= state_count`.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `powernow.c` is byte-identical to `r44`; unchecked read introduced in `555a0408d2f` (2009) and remains unfixed.
- **`r43` tree:** Identical bug present at `xen/arch/x86/acpi/cpufreq/powernow.c:196`.
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker and `submissions.md` / `JUDGE-QUEUE`:** No prior finding or submission for `powernow_cpufreq_verify`.
- **Variants (`xenidx.py similar` and `query`):** Sibling driver `xen/arch/x86/acpi/cpufreq/acpi.c:340` (`acpi_cpufreq_verify`, in chunk `X44-0261`, separately recorded as `LEAD X44-0261-01`) has the exact same unchecked `perf->states[perf->platform_limit]` read. `amd_cppc_cpufreq_verify` (`amd-cppc.c:186`) and `hwp_cpufreq_verify` (`hwp.c:169`) do not index `perf->states[]`.

**Ratings:**
- `defect: medium` — Clear out-of-bounds read in Xen hypervisor memory indexed by an unchecked 32-bit `platform_limit` (scaled by 48 bytes), capable of reading arbitrary heap memory into `policy->max` or causing a host `#PF` panic on invalid `_PPC` / `XENPF_set_processor_pminfo` input.
- `trigger under Qubes defaults: low` — Dom0/ACPI firmware only (outside the untrusted-guest threat model); requires an AMD/Hygon host running `powernow` (default on AMD in `r43`, requires `cpufreq=xen` in `r44`) and an out-of-range `_PPC` value.

---

## LEAD X44-0262-03 | xen/arch/x86/acpi/cpufreq/powernow.c:284 | code-note: powernow_cpufreq_cpu_init reads uninitialized freq_table[i] heap memory (or sentinel) into policy->cur

**Classification:** `code-note` (not security under the Qubes OS threat model; dom0 and host ACPI `_PSS` firmware data only).

**Defect description:**
`powernow_cpufreq_cpu_init()` allocates `data->freq_table` using uninitialized `xmalloc_array()` (size `perf->state_count + 1`), fills entries `0 .. valid_states - 1` while skipping non-decreasing frequencies, writes `CPUFREQ_TABLE_END` (`~1U`) at `data->freq_table[valid_states].frequency`, and then reads `data->freq_table[i].frequency` using the post-loop counter `i`:

```c
/* xen/arch/x86/acpi/cpufreq/powernow.c:239-285 */
    data->freq_table = xmalloc_array(struct cpufreq_frequency_table,
                                    (perf->state_count+1));
    if ( !data->freq_table )
        return -ENOMEM;
    ...
    /* table init */
    for (i = 0; i < perf->state_count && i <= info.max_hw_pstate; i++) {
        if (i > 0 && perf->states[i].core_frequency >=
            data->freq_table[valid_states-1].frequency / 1000)
            continue;

        data->freq_table[valid_states].index = perf->states[i].control & HW_PSTATE_MASK;
        data->freq_table[valid_states].frequency =
            perf->states[i].core_frequency * 1000;
        valid_states++;
    }
    data->freq_table[valid_states].frequency = CPUFREQ_TABLE_END;
    perf->state = 0;

    result = cpufreq_frequency_table_cpuinfo(policy, data->freq_table);
    if (result)
        goto err_freqfree;
    ...
    policy->cur = data->freq_table[i].frequency;
    return result;
```

When the loop finishes, `i == min(perf->state_count, info.max_hw_pstate + 1)` and `1 <= valid_states <= i <= perf->state_count`. `i` is not modified before line 284:

1. **When any `_PSS` entry was skipped by the `continue` at line 261 (`valid_states < i`):** Only slots `0 .. valid_states` were written; slot `data->freq_table[i]` was never initialized. Line 284 reads 4 bytes of **uninitialized Xen heap memory** from `xmalloc_array` into `policy->cur`.
2. **When no `_PSS` entry was skipped (`valid_states == i`):** Slot `data->freq_table[i]` holds the `CPUFREQ_TABLE_END` sentinel (`~1U = 0xfffffffe`), setting `policy->cur` to a bogus sentinel value instead of an actual frequency.

`policy->cur` is subsequently used by governor limit comparisons (`cpufreq_ondemand.c:303,306`), copied into `cpu_set_freq` by `cpufreq_governor_userspace` (`cpufreq_misc_governors.c:42`), logged in `TRACE_TIME(TRC_PM_FREQ_CHANGE, prev_freq / 1000, ...)` (`utility.c:201,206`), and returned to dom0 by `get_cpufreq_para()` (`xen/drivers/acpi/pm-op.c:148,178`, since `powernow_cpufreq_driver.get == NULL`).

**Call path:**
- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`) -> `XENPF_set_processor_pminfo` (`XEN_PM_PX`, `:565-581`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:561,675`) -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` (`cpufreq.c:263,360`) -> `powernow_cpufreq_cpu_init()` (`powernow.c:202,239,258-268,284`).
- Also reached via `cpufreq_add_cpu()` during S3 resume (`xen/arch/x86/acpi/power.c:304`, behind `XENPF_enter_acpi_sleep`, `XSM_PRIV`) and CPU hotplug (`cpufreq.c:933`, behind `XENPF_cpu_online`, `XSM_PRIV`).

**Preconditions and Qubes OS defaults:**
- Caller must pass `xsm_platform_op(XSM_PRIV, ...)` (dom0 only; `CONFIG_XSM` disabled in Qubes `xen/.config`).
- `CONFIG_HAS_CPUFREQ=y` and `CONFIG_AMD=y` (default `y`).
- AMD/Hygon host with `X86_FEATURE_HW_PSTATE` running `powernow` (default on AMD in Qubes `r43`; requires `cpufreq=xen` on `r44` due to Qubes patch `1016`).
- The sentinel read (`CPUFREQ_TABLE_END`) occurs unconditionally on every `powernow_cpufreq_cpu_init()` call when no `_PSS` entry is skipped; the uninitialized heap read occurs whenever ACPI `_PSS` contains any entry with `core_frequency >= previous` (common on AMD systems with duplicate/boost-marker `_PSS` frequencies or non-monotonic `_PSS` entries).

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `powernow.c` is byte-identical to `r44`; bug present since initial import `fd9d7bdc9e9` (2008).
- **`r43` tree:** Identical bug present at `xen/arch/x86/acpi/cpufreq/powernow.c:295`.
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker and `submissions.md` / `JUDGE-QUEUE`:** No prior finding or submission for `powernow_cpufreq_cpu_init` or `freq_table[i]`.
- **Variants (`xenidx.py similar` and `query`):** Checked `acpi_cpufreq_cpu_init` (`acpi.c:442-453` — safe, sets `policy->cur` via `acpi_cpufreq_guess_freq()` or `get_cur_freq_on_cpu()`), `hwp_cpufreq_cpu_init` (`hwp.c:291` — sets `policy->cur = 0`), and `amd_cppc_cpufreq_cpu_init` (`amd-cppc.c:386` — does not use `freq_table`). Unique to `powernow.c`.

**Ratings:**
- `defect: medium` — Clear 4-byte uninitialized Xen heap read from `xmalloc_array` into `policy->cur` whenever any `_PSS` entry is skipped (and unconditional read of the `CPUFREQ_TABLE_END` sentinel otherwise).
- `trigger under Qubes defaults: low` — Dom0/ACPI firmware only (outside the untrusted-guest threat model); requires an AMD/Hygon host running `powernow` (default on AMD in `r43`, requires `cpufreq=xen` in `r44`).
