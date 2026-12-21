# Findings — X44-0261

No guest-reachable security vulnerabilities were found in chunk `X44-0261`. Two dom0-only memory-safety defects in `xen/arch/x86/acpi/cpufreq/acpi.c` are recorded below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0261-01 | xen/arch/x86/acpi/cpufreq/acpi.c:340 | code-note: acpi_cpufreq_verify indexes perf->states[perf->platform_limit] without bounds checking

**Classification:** `code-note` (not security; dom0 and host ACPI firmware only).

**Defect description:**
`acpi_cpufreq_verify()` reads `perf->states[perf->platform_limit].core_frequency` without verifying `perf->platform_limit < perf->state_count`:

```c
/* xen/arch/x86/acpi/cpufreq/acpi.c:330-344 */
static int cf_check acpi_cpufreq_verify(struct cpufreq_policy *policy)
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

In `xen/drivers/cpufreq/cpufreq.c:658-678`, `set_px_pminfo()` stores `pxpt->platform_limit = perf->platform_limit;` unconditionally without checking `perf->platform_limit < pxpt->state_count`. Bounds checking exists only inside `cpufreq_limit_change()` (`xen/drivers/cpufreq/cpufreq.c:227`), which leaves two out-of-bounds heap read paths:

1. **Initial Px upload (`pmpt->init != XEN_PX_INIT`):** When `perf->flags == (XEN_PX_PCT | XEN_PX_PSS | XEN_PX_PSD | XEN_PX_PPC)` and `perf->platform_limit >= perf->state_count`, `set_px_pminfo()` skips `cpufreq_limit_change()`, sets `pmpt->init = XEN_PX_INIT`, and calls `cpufreq_cpu_init(cpu)` -> `cpufreq_add_cpu(cpu)` -> `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()`, which immediately indexes `perf->states[perf->platform_limit]` out of bounds.
2. **Subsequent `_PPC` update (`pmpt->init == XEN_PX_INIT`):** When `XEN_PX_PPC` supplies `perf->platform_limit >= perf->state_count`, `set_px_pminfo()` overwrites `pxpt->platform_limit` before calling `cpufreq_limit_change(cpu)`. Although `cpufreq_limit_change()` returns `-EINVAL`, the out-of-bounds `platform_limit` remains persisted in `processor_pminfo[cpu]->perf`, so any later policy verification (`SET_CPUFREQ_GOV`, `SET_CPUFREQ_PARA`, CPU hotplug, or S3 resume) triggers the out-of-bounds heap read in `acpi_cpufreq_verify()` (with an arbitrary 32-bit index scaling by `sizeof(struct xen_processor_px) == 48` bytes).

**Call path:**
- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`) or `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c:51`)
- `case XENPF_set_processor_pminfo:` -> `case XEN_PM_PX:` (`platform_hypercall.c:565-581`)
- `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:561,659,675`)
- `cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:252`) -> `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:263,399`)
- `__cpufreq_set_policy()` (`xen/drivers/cpufreq/utility.c:235,246`) -> `acpi_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/acpi.c:330,340`)
- Also reached after a rejected `XEN_PX_PPC` update via `do_sysctl()` (`xen/common/sysctl.c:42`, `xsm_sysctl(XSM_PRIV, op)`) -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`) -> `set_cpufreq_gov()`/`:232` or `set_cpufreq_para()`/`:256,267` -> `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()`.

**Preconditions and Qubes OS defaults:**
- Caller must pass `XSM_PRIV` (dom0 only; `CONFIG_XSM` is disabled in Qubes `xen/.config`, so `xsm_default_action(XSM_PRIV)` requires `is_control_domain(current->domain)`).
- `acpi-cpufreq` driver must be registered (`X86_VENDOR_INTEL` with `CPUFREQ_xen`). Under Qubes r44 defaults, Qubes patch `1016-cpufreq-enable-HWP-by-default.patch` sets `cpufreq_xen_opts = { CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1` (`xen/drivers/cpufreq/cpufreq.c:68-70`), so Intel hosts default to `hwp` (and `acpi-cpufreq` runs only when `cpufreq=xen` is explicitly passed on the Xen command line, or in `r43` on non-HWP Intel systems).
- Requires dom0 (or a malformed host ACPI `_PPC` object forwarded by dom0 Linux) to pass `platform_limit >= state_count`.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `xen/arch/x86/acpi/cpufreq/acpi.c` is byte-identical to `r44`; bug is still present (`git log -L 330,344` shows last touch `887cccf03e`, Jan 2026).
- **`r43` tree:** Identical bug present at `xen/arch/x86/acpi/cpufreq/cpufreq.c:457`.
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `acpi_cpufreq_verify` or `platform_limit`.
- **Variant (`xenidx.py similar`):** `xen/arch/x86/acpi/cpufreq/powernow.c:196` (`powernow_cpufreq_verify`, in chunk `X44-0262`) has the exact same unchecked `perf->states[perf->platform_limit]` read.

**Ratings:**
- `defect: medium` — Clear out-of-bounds heap read by an unchecked 32-bit index in Xen hypervisor memory (can read arbitrary heap memory or trigger a host page-fault panic on invalid `_PPC` / `XENPF_set_processor_pminfo` input).
- `trigger under Qubes defaults: low` — Dom0/firmware only (outside the untrusted guest threat model), and on Qubes r44 Intel hosts default to HWP rather than `acpi-cpufreq` unless `cpufreq=xen` is configured.

---

## LEAD X44-0261-02 | xen/arch/x86/acpi/cpufreq/acpi.c:45 | code-note: extract_io indexes data->freq_table with raw _PSS index and reads uninitialized heap memory when states are skipped

**Classification:** `code-note` (not security; dom0 and host ACPI firmware only).

**Defect description:**
`acpi_cpufreq_cpu_init()` allocates `data->freq_table` with uninitialized `xmalloc_array(struct cpufreq_frequency_table, perf->state_count + 1)` (`acpi.c:408`) and populates only strictly decreasing `_PSS` frequencies (`valid_states <= perf->state_count`), skipping duplicate or non-decreasing entries (`acpi.c:425-433`) and writing `CPUFREQ_TABLE_END` at `data->freq_table[valid_states].frequency` (`acpi.c:435`). Slots `data->freq_table[valid_states + 1 .. perf->state_count]` remain uninitialized heap memory.

However, `extract_io()` iterates `i` from `0` to `perf->state_count - 1` over `perf->states[i]` and uses the raw `_PSS` index `i` directly to index `data->freq_table[i].frequency`, instead of walking `data->freq_table` up to `CPUFREQ_TABLE_END` and mapping through `data->freq_table[j].index` (as `extract_msr()` does at `acpi.c:58-61`):

```c
/* xen/arch/x86/acpi/cpufreq/acpi.c:36-48 */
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

Whenever `acpi_cpufreq_cpu_init()` skips entries so that `valid_states < perf->state_count` (for example, duplicate or non-monotonic `_PSS` frequencies):
- If `value == perf->states[i].status` for `i > valid_states` (requiring at least two skipped states), `extract_io()` reads and returns **uninitialized heap memory** from `data->freq_table[i].frequency`.
- If `i == valid_states`, it returns the sentinel `CPUFREQ_TABLE_END` (`0xfffffffe`).
- If an earlier state was skipped and `i < valid_states`, it returns the wrong P-state's frequency.

**Call path:**
- `do_platform_op()` (`XSM_PRIV`) / `do_sysctl()` (`XSM_PRIV`) or internal `ondemand` timer (`do_dbs_timer` -> `dbs_check_cpu`)
- `__cpufreq_driver_target()` (`xen/drivers/cpufreq/utility.c:203`) -> `acpi_cpufreq_target()` (`acpi.c:251,316`, when `acpi_pstate_strict` is true) -> `check_freqs()` (`acpi.c:236,243`) -> `extract_freq()` (`acpi.c:65,71`) -> `extract_io()` (`acpi.c:36,45`).
- Also reachable via `get_cur_freq_on_cpu()` (`acpi.c:202,218`, via `cpufreq_driver.get` in `get_cpufreq_para()` `pm-op.c:147`) if another CPU had initialized `FIXED_HARDWARE` and set the global `cpufreq_driver.get` pointer.

**Preconditions and Qubes OS defaults:**
- Dom0/firmware only (`XSM_PRIV` required to upload `_PCT`/`_PSS` via `XENPF_set_processor_pminfo` and to invoke `XEN_SYSCTL_pm_op`).
- Requires `acpi-cpufreq` driver (`X86_VENDOR_INTEL`, `cpufreq=xen` on r44; default on r44 is `CPUFREQ_hwp`).
- Requires `perf->control_register.space_id == ACPI_ADR_SPACE_SYSTEM_IO` (rare on modern Intel CPUs, which use `ACPI_ADR_SPACE_FIXED_HARDWARE`).
- Requires `acpi_pstate_strict=1` on the Xen boot command line (Qubes default: `false`, `acpi.c:33`), or mixed `FIXED_HARDWARE` + `SYSTEM_IO` CPUs setting `cpufreq_driver.get`.
- Requires `_PSS` with at least two skipped (duplicate or non-decreasing) frequency entries so `valid_states + 1 < perf->state_count`.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `xen/arch/x86/acpi/cpufreq/acpi.c` is byte-identical to `r44`; bug is still present (`git log -L 36,48` shows only file split `aed2b87eeb`).
- **`r43` tree:** Identical bug present at `xen/arch/x86/acpi/cpufreq/cpufreq.c:67`.
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `extract_io`.
- **Variant check (`xenidx.py similar`):** `extract_msr()` (`acpi.c:58-61`) correctly iterates `data->freq_table` until `CPUFREQ_TABLE_END` and uses `data->freq_table[i].index`, so it is not affected.

**Ratings:**
- `defect: medium` — Clear uninitialized heap memory read (`xmalloc_array` tail) and mismatched array indexing in `extract_io()`.
- `trigger under Qubes defaults: low` — Dom0/firmware only, requires non-default `cpufreq=xen` (on r44), non-default `acpi_pstate_strict=1`, legacy `SYSTEM_IO` `_PCT` registers, and >= 2 skipped `_PSS` entries.

---

## Non-lead dom0-only observations (not memory-safety)

These defects were observed during the full audit of `X44-0261` and confirmed not to meet the lead criteria (dom0/boot-only and not memory-safety bugs):

1. **`xen/arch/x86/acpi/cpufreq/amd-cppc.c:144-167` (`amd_get_cpc_freq`):** On the `cpc_mhz == 0` fallback path (when ACPI `_CPC` omits the optional `lowest_mhz` or `nominal_mhz`), `amd_get_cpc_freq()` computes `res = (mul * perf * 1000) / div` and checks `if (unlikely(!res)) return -EOPNOTSUPP;`, but omits `*freq = res;` before `return 0;`. All three callers (`amd_cppc_init_msrs:254,287,292` and `amd_get_max_freq:173,176`) pre-zero `*freq`, so no uninitialized memory is read; instead `min_freq`, `nominal_freq`, and `max_freq` remain `0` (breaking CPPC frequency scaling on platforms whose `_CPC` omits MHz values). Present identically in upstream `4.23-dev-636-g119f9b8f47`.
2. **`xen/arch/x86/acpi/cpufreq/amd-cppc.c:99,121` (`amd_cppc_khz_to_perf`):** In the `lowest_mhz != 0` branch, `div = cppc_data->cpc.nominal_mhz - cppc_data->cpc.lowest_mhz` is multiplied by `1000` in 32-bit `unsigned int` before dividing at line 121. If dom0 supplies `nominal_mhz - lowest_mhz` as a non-zero multiple of `2^29` (`0x20000000`), `div * 1000` overflows to `0` and causes `#DE` divide-by-zero. Dom0-only arithmetic crash, not memory safety.
3. **`xen/arch/x86/acpi/cpufreq/acpi.c:109,132` (`do_drv_read`, `do_drv_write`):** `control_register.bit_width` is not validated against `<= 32` in `set_px_pminfo()` or `acpi_cpufreq_cpu_init()`; if dom0/firmware supplies `bit_width > 32` with `ACPI_ADR_SPACE_SYSTEM_IO`, `acpi_os_read_port()` / `acpi_os_write_port()` (`xen/drivers/acpi/osl.c:121,136`) triggers `BUG()`. Dom0-only, not memory safety.
4. **Outside-chunk notes seen during caller tracing:** (a) Qubes patch `1016` leaves `cpufreq_xen_cnt = 1` in `xen/drivers/cpufreq/cpufreq.c:69` (already documented in `EXP-U71/notes/note-cpufreq-1016.md`); (b) `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c`) does not verify matching `state_count` across CPUs sharing a `_PSD` domain and `cpufreq_statistic_update()` (`xen/drivers/acpi/pmstat.c`) indexes `pt`/`trans_pt` by `from`/`to` without bounds checking against the target CPU's `state_count` (outside chunk `X44-0261`, dom0-only).
