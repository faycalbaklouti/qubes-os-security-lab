# Findings - X44-0313

No guest-reachable security vulnerabilities were found in chunk `X44-0313` (`xen/include/acpi/cpufreq/cpufreq.h:1-429`, tree `r44`). All 4 functions remain unreachable from untrusted HVM/PVH qubes, PV stub domains, and PCI-passthrough driver domains under Qubes OS defaults.

One clear memory-safety defect in `__cpufreq_governor()` (reachable only via dom0 / host ACPI firmware input, outside the untrusted-guest threat model) is recorded below as a `code-note` lead.

---

## LEAD X44-0313-01 | xen/include/acpi/cpufreq/cpufreq.h:288 | code-note: NULL pointer dereference of policy->governor in __cpufreq_governor after failed shared-domain cpufreq_add_cpu

**Classification:** `code-note` (not security under the Qubes OS threat model; dom0 and host ACPI firmware paths only).

**Defect description:**
`__cpufreq_governor()` dereferences `policy->governor->governor` unconditionally without checking whether `policy->governor` is `NULL`:

```c
/* xen/include/acpi/cpufreq/cpufreq.h:285-289 */
static inline int
__cpufreq_governor(struct cpufreq_policy *policy, unsigned int event)
{
    return policy->governor->governor(policy, event);
}
```

When a target-based driver (`cpufreq_driver.setpolicy == NULL`) initializes a multi-CPU `_PSD` domain with software coordination (`CPUFREQ_SHARED_TYPE_ALL` or `CPUFREQ_SHARED_TYPE_ANY`, so `hw_all == 0` and `domain_info->num_processors >= 2`), `cpufreq_add_cpu()` creates the shared `policy` on the first CPU and attaches the remaining CPUs to it. When the final CPU joins the domain, `cpufreq_add_cpu()` clears `policy->governor = NULL` in place before calling `__cpufreq_set_policy()`:

```c
/* xen/drivers/cpufreq/cpufreq.c:383-431 */
    if ( hw_all || cpumask_weight(cpufreq_dom->map) ==
                   domain_info->num_processors )
    {
        memcpy(&new_policy, policy, sizeof(struct cpufreq_policy));

        if ( cpufreq_driver.setpolicy == NULL )
            policy->governor = NULL;

        cpufreq_cmdline_common_para(&new_policy);

        ret = __cpufreq_set_policy(policy, &new_policy);
        if (ret) {
            if (new_policy.governor == CPUFREQ_DEFAULT_GOVERNOR)
                goto err2;
            else {
                memcpy(&new_policy, policy, sizeof(struct cpufreq_policy));
                new_policy.governor = CPUFREQ_DEFAULT_GOVERNOR;
                ret = __cpufreq_set_policy(policy, &new_policy);
                if (ret)
                    goto err2;
            }
        }
    }
    ...
err2:
    cpufreq_statistic_exit(cpu);
err1:
    per_cpu(cpufreq_cpu_policy, cpu) = NULL;
    cpumask_clear_cpu(cpu, policy->cpus);
    cpumask_clear_cpu(cpu, cpufreq_dom->map);

    if (cpumask_empty(policy->cpus)) {
        alternative_call(cpufreq_driver.exit, policy);
        free_cpumask_var(policy->cpus);
        xfree(policy);
    }
```

If `__cpufreq_set_policy()` fails (for example, `cpufreq_governor_dbs` rejects `CPUFREQ_GOV_START` because `_PSS` transition latency exceeds `TRANSITION_LATENCY_LIMIT * 1000` at `xen/drivers/cpufreq/cpufreq_ondemand.c:236` or `!policy->cur` at `:232`, or `cpufreq_cmdline_common_para` sets `min > max` rejected at `xen/drivers/cpufreq/utility.c:242`), `__cpufreq_set_policy()` restores `data->governor = old_gov` (which is `NULL`) or returns early with `policy->governor == NULL`. On the `err2:` path, `cpufreq_add_cpu()` detaches only the failing CPU. Because earlier CPUs remain in `policy->cpus`, `policy` stays allocated and reachable via `per_cpu(cpufreq_cpu_policy, cpu0)` with `policy->governor == NULL`.

Once `policy->governor` is `NULL`, two callers copy `policy` into a local `struct cpufreq_policy` (so `new_policy.governor == NULL == data->governor`) and pass it to `__cpufreq_set_policy()`:

```c
/* xen/drivers/cpufreq/utility.c:257-284 */
    if (policy->governor != data->governor) {
        ...
    }

    return __cpufreq_governor(data, CPUFREQ_GOV_LIMITS);
```

Because `policy->governor != data->governor` evaluates to `NULL != NULL` (false), `__cpufreq_set_policy()` skips the governor-start branch and calls `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)`, which dereferences `NULL` at `cpufreq.h:288` and crashes the hypervisor.

**Call paths:**
1. **State setup (`policy->governor` left `NULL`):** `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`) -> `XENPF_set_processor_pminfo` (`XEN_PM_PX`, `:565-581`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:561,675`) -> `cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:252,257`) -> `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:263,395,399-430`).
2. **Trigger A (ACPI `_PPC` update on a surviving CPU):** `do_platform_op()` (`XENPF_set_processor_pminfo`, `XEN_PM_PX`, `XEN_PX_PPC`) -> `set_px_pminfo()` (`cpufreq.c:666`) -> `cpufreq_limit_change()` (`cpufreq.c:215,230-235`) -> `__cpufreq_set_policy()` (`xen/drivers/cpufreq/utility.c:235,257,283`) -> `__cpufreq_governor()` (`xen/include/acpi/cpufreq/cpufreq.h:286,288`).
3. **Trigger B (retry of `cpufreq_add_cpu()` on the failed CPU):** `do_platform_op()` (`XENPF_set_processor_pminfo` or `XENPF_cpu_online` -> `cpu_callback()` at `cpufreq.c:933`) -> `cpufreq_add_cpu()` (`cpufreq.c:372,387,395,399`) -> `__cpufreq_set_policy()` (`utility.c:235,257,283`) -> `__cpufreq_governor()` (`cpufreq.h:286,288`).

**Preconditions and Qubes OS defaults:**
- Caller must pass `xsm_platform_op(XSM_PRIV, ...)` (dom0 only; `CONFIG_XSM` is disabled in Qubes `xen/.config`, so `xsm_default_action(XSM_PRIV)` requires `is_control_domain(current->domain)`).
- `CONFIG_HAS_CPUFREQ=y` (enabled in Qubes `xen/.config`) and `CONFIG_INTEL=y` (default `y` in `xen/arch/x86/Kconfig.cpu:13`).
- A target-based driver (`cpufreq_driver.setpolicy == NULL`) that accepts multi-CPU `SW_ALL` or `SW_ANY` `_PSD` domains (`acpi-cpufreq` or `hwp`; `powernow` rejects `SW_ALL`/`SW_ANY` domains with more than one CPU at `powernow.c:221`, and `set_cppc_pminfo()` rejects non-`HW_ALL` at `cpufreq.c:769`). Under Qubes R4.4 (`r44`), Qubes patch `1016-cpufreq-enable-HWP-by-default.patch` defaults Intel systems to `hwp` (`acpi-cpufreq` requires `cpufreq=xen` or non-HWP hardware); under Qubes R4.3 (`r43`), `acpi-cpufreq` is used on non-HWP Intel hosts.
- Host ACPI `_PSD` specifies `SW_ALL` or `SW_ANY` with `num_processors >= 2`, `__cpufreq_set_policy()` fails when the last CPU of the `_PSD` domain is added, and a subsequent `_PPC` notification (`cpufreq_limit_change`) or CPU add (`cpufreq_add_cpu`) runs on that domain.

**Decisive observation (for lab verification, no exploit/PoC):**
- On a test host or dom0 call uploading a 2-CPU `SW_ALL`/`SW_ANY` `_PSD` domain whose `_PSS` causes `cpufreq_add_cpu()` to fail `__cpufreq_set_policy()` on the second CPU (for example, transition latency > 10 ms with default `ondemand`), observe that `per_cpu(cpufreq_cpu_policy, cpu0)->governor` remains `NULL`, and that a subsequent `XEN_PX_PPC` update for CPU 0 or retry of `cpufreq_add_cpu(cpu1)` faults in Xen at `NULL + offsetof(struct cpufreq_governor, governor)` inside `__cpufreq_governor()`.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `xen/include/acpi/cpufreq/cpufreq.h` is byte-identical to `r44`, and the `cpufreq_add_cpu()` / `__cpufreq_set_policy()` paths in `cpufreq.c` and `utility.c` are unchanged (only `processor_pminfo` became dynamically allocated in commit `05457c29c0`). `git log -L 285,290:xen/include/acpi/cpufreq/cpufreq.h` shows `__cpufreq_governor` was introduced in `ea9aa980364` (2008) and last touched by `f96e2f64576` (2023, MISRA `inline` keyword cleanup). Not fixed upstream.
- **`r43` tree:** Identical defect at `r43/xen/include/acpi/cpufreq/cpufreq.h:152-155`, `r43/xen/drivers/cpufreq/cpufreq.c:309-341`, and `r43/xen/drivers/cpufreq/utility.c:461-489`.
- **`xsa-history.tsv`:** No historical XSAs (`-`) for `xen/include/acpi/cpufreq/cpufreq.h`.
- **Tracker (`/srv/qubes-lab/tracker/` and `docs/submissions.md`):** No existing finding or submission for `__cpufreq_governor`, `cpufreq_add_cpu` governor `NULL` state, or `cpufreq_limit_change`.
- **Variants checked (`xenidx.py similar` and `query`):** `pm-op.c` (`get_cpufreq_para:111`, `set_cpufreq_para:242`, `set_cpufreq_cppc:323`) checks `!policy || !policy->governor`; `set_cpufreq_gov()` (`pm-op.c:217-218`) requires non-NULL `new_policy.governor` so `new != old` avoids the `NULL == NULL` fallthrough in `__cpufreq_set_policy()`; `utility.c:262,273` already checks `data->governor` / `old_gov` before calling `__cpufreq_governor()`, leaving `utility.c:267` (if `policy->governor == NULL`), `utility.c:283` (`CPUFREQ_GOV_LIMITS`), and `cpufreq.h:288` (`__cpufreq_governor`) unguarded. `cpufreq_del_cpu()` (`cpufreq.c:486`) does not trigger after `err2:` because `cpufreq_dom->map` weight drops below `num_processors`.

**Ratings:**
- `defect: medium` - deterministic NULL pointer dereference in Xen causing a hypervisor crash (host DoS), but confined to dom0 / ACPI power-management paths (`code-note`, not guest-reachable).
- `trigger under Qubes defaults: low` - requires dom0/host ACPI firmware using multi-CPU `SW_ALL`/`SW_ANY` `_PSD` coordination (most modern x86 Qubes platforms use `HW_ALL`, and Intel hosts default to HWP under Qubes patch `1016`), plus a `__cpufreq_set_policy()` failure on the last CPU of that domain followed by a `_PPC` update or CPU online retry.

---

## Other functions in chunk X44-0313

- `cpufreq_verify_within_limits` (`cpufreq.h:317-331`): dom0-only (`cpufreq_driver.verify` via `__cpufreq_set_policy`); pure unsigned integer bounds clamp with no memory-safety defect. (The out-of-bounds `perf->states[perf->platform_limit]` reads in callers `acpi_cpufreq_verify` and `powernow_cpufreq_verify` are outside this header and already recorded in `XF44-0261` and `XF44-0262`.)
- `hwp_active` (`cpufreq.h:404`): `#else` stub compiled out under Qubes `r44` (`CONFIG_INTEL=y` selects `xen/arch/x86/acpi/cpufreq/hwp.c:114`); trivial `return false;` with no defect.
- `cpufreq_is_governorless` (`cpufreq.h:423-427`): dom0-only (`get_cpufreq_para` / `set_cpufreq_para` via `do_pm_op` behind `xsm_sysctl(XSM_PRIV)`); `do_pm_op()` validates `op->cpuid < nr_cpu_ids`, `cpu_online(op->cpuid)`, and non-NULL `processor_pminfo[op->cpuid]` for `CPUFREQ_PARA` (`GET_CPUFREQ_PARA`/`SET_CPUFREQ_PARA`) before either call, and `processor_pminfo[]` entries are never cleared.
- Non-function declarations (`cpufreq.h:1-429`): `struct hwp_drv_data` and `struct amd_cppc_drv_data` bitfield unions pack cleanly to 64 bits (`hwp_request` is verified by `BUILD_BUG_ON` in `hwp.c:197`), `cpufreq_xen_opts[3]` matches the 3 non-none driver options with `ARRAY_SIZE` bounds checks in `setup_cpufreq_option()`, and `policy->drv_data` union fields are mutually exclusive because only one `cpufreq_driver` can register.
