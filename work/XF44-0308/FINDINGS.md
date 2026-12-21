# Findings — X44-0308

No guest-reachable security vulnerabilities were found in chunk `X44-0308` (`xen/drivers/cpufreq/cpufreq_ondemand.c` and `xen/drivers/cpufreq/utility.c`). Every entry point is restricted to dom0 (`xsm_sysctl(XSM_PRIV)` or `xsm_platform_op(XSM_PRIV)`), hypervisor boot initialization, or internal timer/idle callbacks operating on host counters with no guest-controlled inputs.

Four dom0-only memory-safety defects were identified and are documented below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0308-01 | xen/drivers/cpufreq/cpufreq_ondemand.c:303 | code-note: cpufreq_governor_dbs leaves cur_policy dangling on CPUFREQ_GOV_STOP, causing use-after-free in CPUFREQ_GOV_LIMITS

**Classification:** `code-note` (not security; dom0 and host ACPI configuration only).

**Defect description:**
`cpufreq_governor_dbs()` records `j_dbs_info->cur_policy = policy` for every CPU `j` in `policy->cpus` on `CPUFREQ_GOV_START` (`cpufreq_ondemand.c:247-254`), but never clears `cur_policy` on `CPUFREQ_GOV_STOP` (`cpufreq_ondemand.c:286-294`):

```c
/* xen/drivers/cpufreq/cpufreq_ondemand.c:286-309 */
    case CPUFREQ_GOV_STOP:
        if ( !this_dbs_info->enable )
            /* Already not enabled */
            break;

        dbs_timer_exit(this_dbs_info);
        dbs_enable--;

        break;

    case CPUFREQ_GOV_LIMITS:
        if ( this_dbs_info->cur_policy == NULL )
        {
            printk(KERN_WARNING "CPU%d ondemand governor not started yet,"
                    "unable to GOV_LIMIT\n", cpu);
            return -EINVAL;
        }
        if (policy->max < this_dbs_info->cur_policy->cur)
            __cpufreq_driver_target(this_dbs_info->cur_policy,
                policy->max, CPUFREQ_RELATION_H);
        else if (policy->min > this_dbs_info->cur_policy->cur)
            __cpufreq_driver_target(this_dbs_info->cur_policy,
                policy->min, CPUFREQ_RELATION_L);
        break;
```

When all CPUs belonging to a `policy` are removed by `cpufreq_del_cpu()` (`xen/drivers/cpufreq/cpufreq.c:485-496`), `__cpufreq_governor(policy, CPUFREQ_GOV_STOP)` stops the timer without nulling `cur_policy`, and `cpufreq_del_cpu()` then runs `cpufreq_driver.exit(policy)` (freeing `policy->drv_data.acpi.freq_table`), `free_cpumask_var(policy->cpus)`, and `xfree(policy)`. Every CPU that had used `ondemand` under that policy retains a dangling pointer in `per_cpu(cpu_dbs_info, cpu).cur_policy`.

On a multi-CPU `SW_ALL` or `SW_ANY` ACPI `_PSD` domain (`hw_all == 0`, `domain_info->num_processors > 1`), re-adding one CPU via `cpufreq_add_cpu()` (`cpufreq.c:343-384`) allocates a new `policy_2`, sets `per_cpu(cpufreq_cpu_policy, cpu) = policy_2`, and runs `cpufreq_driver.init(policy_2)` which sets `policy_2->governor = &cpufreq_gov_dbs` (`acpi.c:423`, `powernow.c:259`, `amd-cppc.c:379` when `ondemand` is the default or selected governor). Because `cpumask_weight(cpufreq_dom->map) < domain_info->num_processors`, `cpufreq_add_cpu()` does not invoke `__cpufreq_set_policy()` / `CPUFREQ_GOV_START`. Consequently `policy_2->governor` is `&cpufreq_gov_dbs` while `this_dbs_info->cur_policy` still points to the freed `policy_1`.

Any subsequent limit update or same-governor set (`SCALING_MAX_FREQ`, `SCALING_MIN_FREQ`, `SET_CPUFREQ_GOV` with `"ondemand"`, or ACPI `_PPC` via `cpufreq_limit_change()`) enters `__cpufreq_set_policy(policy_2, &new_policy)` (`utility.c:235`), sees `policy->governor == data->governor`, skips `CPUFREQ_GOV_START`, and calls `cpufreq_governor_dbs(policy_2, CPUFREQ_GOV_LIMITS)` (`utility.c:283`). The guard `if ( this_dbs_info->cur_policy == NULL )` (`cpufreq_ondemand.c:297`, added in commit `0e2f4c8cf08`) is bypassed because `cur_policy` is non-NULL and dangling. Lines 303 and 306 perform a use-after-free read of `policy_1->cur`, and lines 304 and 307 pass the freed `policy_1` to `__cpufreq_driver_target()`, causing further use-after-free reads/writes on freed `policy_1`, `policy_1->cpus`, and `policy_1->drv_data.acpi.freq_table`.

**Call path:**
- Teardown (dangling pointer creation): `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:254`, `xsm_platform_op(XSM_PRIV)`) -> `XENPF_cpu_offline` / `XENPF_enter_acpi_sleep` (or `do_sysctl(XEN_SYSCTL_cpu_hotplug)` after `xsm_sysctl(XSM_PRIV)`) -> `cpu_down()` -> `cpu_callback(CPU_DOWN_PREPARE)` (`xen/drivers/cpufreq/cpufreq.c:936`) -> `cpufreq_del_cpu()` (`cpufreq.c:440,485,493-496`) -> `cpufreq_governor_dbs(..., CPUFREQ_GOV_STOP)` (`cpufreq_ondemand.c:286-294`) and `xfree(policy)`.
- Partial re-add: `cpu_up()` -> `cpu_callback(CPU_ONLINE)` (`cpufreq.c:933`) -> `cpufreq_add_cpu()` (`cpufreq.c:263,344,361,383`).
- Trigger: `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:45,177`, `xsm_sysctl(XSM_PRIV)`) -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`) -> `set_cpufreq_para()` (`:256,267`) or `set_cpufreq_gov()` (`:232`) — OR `do_platform_op(XENPF_set_processor_pminfo)` -> `set_px_pminfo()` -> `cpufreq_limit_change()` (`cpufreq.c:235`) -> `__cpufreq_set_policy()` (`xen/drivers/cpufreq/utility.c:235,283`) -> `cpufreq_governor_dbs(..., CPUFREQ_GOV_LIMITS)` (`cpufreq_ondemand.c:296-309`).

**Preconditions and Qubes OS defaults:**
- Dom0 privilege (`XSM_PRIV`; `CONFIG_XSM` is disabled in Qubes `xen/.config`, so `xsm_default_action(XSM_PRIV)` allows only `is_control_domain(current->domain)`).
- A governor-driven cpufreq driver using `ondemand` (`CPUFREQ_DEFAULT_GOVERNOR`). Under Qubes `r44` defaults, Qubes patch `1016-cpufreq-enable-HWP-by-default.patch` sets `cpufreq_xen_opts = { CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1` (`xen/drivers/cpufreq/cpufreq.c:68-70`), so Intel hosts default to HWP (which sets `cpufreq_governor_internal` and does not use `ondemand`), whereas `ondemand` is used when `cpufreq=xen` or `cpufreq=amd-cppc` (passive) is configured (or on non-HWP systems in `r43`).
- Multi-CPU `SW_ALL` or `SW_ANY` ACPI `_PSD` frequency domain (`num_processors > 1`), all CPUs of the domain offlined and at least one (but fewer than `num_processors`) brought back online, followed by a `SET_CPUFREQ_PARA` (`SCALING_MIN_FREQ`/`SCALING_MAX_FREQ`), `SET_CPUFREQ_GOV`, or `_PPC` limit change. (A concurrent `do_pm_op` between `cpufreq.c:361` and `:394` during `cpufreq_add_cpu()` can also reach the dangling `cur_policy` on `HW_ALL`.)

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `xen/drivers/cpufreq/cpufreq_ondemand.c` is byte-identical to `r44`. `git log -L 286,310:xen/drivers/cpufreq/cpufreq_ondemand.c` shows last touches `e7ec6f5f32` (2017) and `0e2f4c8cf0` (2010); defect is still present.
- **`r43` tree:** Identical defect present at `xen/drivers/cpufreq/cpufreq_ondemand.c:296-308`.
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `cpufreq_governor_dbs` or `cur_policy`.
- **Variants (`xenidx.py similar`):** Checked `cpufreq_governor_userspace`, `cpufreq_governor_performance`, and `cpufreq_governor_powersave` in `xen/drivers/cpufreq/cpufreq_misc_governors.c`; none caches a `struct cpufreq_policy *` pointer across stop/start (they use the `policy` argument directly).

**Ratings:**
- `defect: high` — Deterministic, zero-race Xen hypervisor heap use-after-free read and write (including dereference of freed `policy->cpus` and `policy->drv_data.acpi.freq_table`) when `CPUFREQ_GOV_LIMITS` runs after `CPUFREQ_GOV_STOP` and `cpufreq_del_cpu()`.
- `trigger under Qubes defaults: low` — Dom0 only (outside the untrusted guest threat model), requires `ondemand` governor (`cpufreq=xen`, not the Qubes Intel HWP default), a multi-CPU `SW_ALL`/`SW_ANY` `_PSD` domain, and CPU offline/partial-online plus a frequency limit update.

---

## LEAD X44-0308-02 | xen/drivers/cpufreq/cpufreq_ondemand.c:403 | code-note: cpufreq_dbs_timer_resume calls set_timer without stoppable synchronization, racing with init_timer memset on governor toggle

**Classification:** `code-note` (not security; dom0 governor toggling racing with host CPU idle exit).

**Defect description:**
Commit `185413355f` ("cpufreq/ondemand: fix race while offlining CPU") added a `cmpxchg(stoppable, 1, -1)` / `cmpxchg(stoppable, -1, 1)` protocol between `cpufreq_dbs_timer_resume()` and `dbs_timer_exit()`, but only wrapped the `t->expires <= now` (`t->function(t->data)`) branch (`cpufreq_ondemand.c:395-401`), leaving the `else` branch (`set_timer(t, ...)` at `:403`) unguarded:

```c
/* xen/drivers/cpufreq/cpufreq_ondemand.c:385-405 */
void cpufreq_dbs_timer_resume(void)
{
    unsigned int cpu = smp_processor_id();
    int8_t *stoppable = &per_cpu(cpu_dbs_info, cpu).stoppable;

    if ( *stoppable )
    {
        s_time_t now = NOW();
        struct timer *t = &per_cpu(dbs_timer, cpu);

        if ( t->expires <= now )
        {
            if ( !cmpxchg(stoppable, 1, -1) )
                return;
            t->function(t->data);
            (void)cmpxchg(stoppable, -1, 1);
        }
        else
            set_timer(t, align_timer(now, dbs_tuners_ins.sampling_rate));
    }
}
```

Similarly, `cpufreq_dbs_timer_suspend()` (`cpufreq_ondemand.c:373-383`) calls `stop_timer(&per_cpu(dbs_timer, cpu))` after a bare `if ( per_cpu(cpu_dbs_info, cpu).stoppable )` check without `cmpxchg`.

In `xen/include/xen/timer.h:50-54`, `init_timer()` requires: *"It must \*never\* execute concurrently with any other operation on the same timer."* Inside `init_timer()` (`xen/common/timer.c:295-311`), line 302 executes `memset(timer, 0, sizeof(*timer))` without holding any timer lock — clearing `timer->cpu` from `TIMER_CPU_status_killed` (`0xffff`) to `0`, `timer->status` to `TIMER_STATUS_invalid` (`0`), and `timer->inactive` to `{NULL, NULL}` before eventually calling `list_add(&timer->inactive, ...)` at line 309.

If CPU B exits C-state idle in `cpufreq_dbs_timer_resume()`, observes `*stoppable == 1` and `t->expires > now`, and enters the `else` branch (`:403`) without setting `*stoppable = -1`, then CPU A can run `dbs_timer_exit()` (`cmpxchg(&dbs_info->stoppable, 1, 0)` succeeds immediately and calls `kill_timer(t)`) followed by `dbs_timer_init()` (`init_timer(t, ...)`) via `SET_CPUFREQ_GOV` toggling CPU B away from and back to `ondemand`. When CPU B's `set_timer(t, ...)` runs while CPU A is between `memset(t, 0, sizeof(*t))` (`timer.c:302`) and `list_add(&t->inactive, ...)` (`timer.c:309`):
- `timer_lock_irqsave(t, flags)` (`timer.c:242-265`) sees `t->cpu != TIMER_CPU_status_killed` (`0` or `cpu`) and acquires a timer spinlock;
- `active_timer(t)` (`timer.c:290`) trips `ASSERT(timer->status >= TIMER_STATUS_inactive)` in debug builds (and returns `false` in release builds since `0 < TIMER_STATUS_in_heap`);
- `activate_timer(t)` (`timer.c:225-232`) unconditionally executes `list_del(&t->inactive)` while `t->inactive.prev` and `t->inactive.next` are `NULL`, causing a NULL pointer dereference and Xen hypervisor panic.

(In `cpufreq_dbs_timer_suspend()` at `:381`, the analogous unguarded `stop_timer(t)` racing with `init_timer()` trips `ASSERT(timer->status >= TIMER_STATUS_inactive)` in `active_timer()` on debug builds, though in release builds `timer_is_active()` returns `false` and skips `deactivate_timer()`.)

**Call path:**
- Idle CPU (CPU B): `idle_loop()` -> `pm_idle()` -> `acpi_processor_idle()` (`xen/arch/x86/acpi/cpu_idle.c:757,882,890`) or `mwait_idle()` (`xen/arch/x86/cpu/mwait-idle.c:1093,1136`) -> `cpufreq_dbs_timer_resume()` (`cpufreq_ondemand.c:385,403`) -> `set_timer()` (`xen/common/timer.c:314,326`) -> `activate_timer()` (`timer.c:224,228`) -> `list_del(&t->inactive)`.
- Control CPU (CPU A): `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:45,177`, `xsm_sysctl(XSM_PRIV)`) -> `do_pm_op()` -> `set_cpufreq_gov()` (`xen/drivers/acpi/pm-op.c:207,232`) -> `__cpufreq_set_policy()` (`utility.c:235,263,267`) -> `cpufreq_governor_dbs()` (`CPUFREQ_GOV_STOP` -> `dbs_timer_exit()`, then `CPUFREQ_GOV_START` -> `dbs_timer_init()` -> `init_timer()` at `timer.c:295,302`).

**Preconditions and Qubes OS defaults:**
- Dom0 privilege (`XSM_PRIV`) actively toggling CPU B's governor off `ondemand` and immediately back onto `ondemand` (or offlining/onlining CPU B across idle exit). An unprivileged guest cannot call `dbs_timer_exit()` or `dbs_timer_init()`.
- `ondemand` governor active on a CPU with `processor_pminfo[cpu]->perf.shared_type == CPUFREQ_SHARED_TYPE_HW` (required to set `dbs_info->stoppable = 1` at `cpufreq_ondemand.c:200-204`). Under Qubes `r44` defaults, Intel hosts default to HWP (`patch 1016`) rather than `ondemand`, and `amd-cppc` passive mode leaves `perf.shared_type == 0`, so this applies only to `cpufreq=xen` (ACPI P-states or PowerNow) with `HW_ALL`.
- Narrow timing window overlapping `set_timer()` on CPU B with `init_timer()` lines 302–309 on CPU A.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `cpufreq_ondemand.c` is byte-identical to `r44`. `git log -L 385,405` shows `e301cd36de` (June 2026 revert of `align_timer` argument), `a0ed5bcfbe` (Feb 2026), and `185413355f` (2018); defect is still present.
- **`r43` tree:** Identical unguarded `else set_timer(...)` at `xen/drivers/cpufreq/cpufreq_ondemand.c:402` (and `cpufreq_dbs_timer_suspend` at `:380`).
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding (only an unrelated `xenidx.py` query hit in `work/XV-004/variants/raw.tsv:737`).
- **Variants (`xenidx.py similar` / `query`):** `cpufreq_dbs_timer_suspend()` (`cpufreq_ondemand.c:373-383`) is the sibling unguarded site; `resume_xen_timer` / `resume_platform_timer` in `xen/arch/x86/time.c` do not call `init_timer()` concurrently with idle callbacks.

**Ratings:**
- `defect: medium` — Genuine race violating `init_timer()`'s concurrency contract, resulting in a hypervisor NULL pointer dereference in `list_del(&t->inactive)` (or debug `ASSERT` panic), though with a very narrow timing window.
- `trigger under Qubes defaults: low` — Dom0 only (requires rapid dom0 governor stop/start cycling on a CPU running `cpufreq=xen` with `ondemand` and `HW_ALL`), and Qubes `r44` defaults Intel hosts to HWP where `ondemand` is inactive.

---

## LEAD X44-0308-03 | xen/drivers/cpufreq/utility.c:283 | code-note: __cpufreq_set_policy dereferences NULL data->governor after failed governor start on a shared SW_ALL/SW_ANY policy

**Classification:** `code-note` (not security; dom0 and host ACPI firmware only).

**Defect description:**
In `__cpufreq_set_policy()`, `data->governor` is checked for non-NULL before `CPUFREQ_GOV_STOP` (`utility.c:262`) and before restarting `old_gov` (`utility.c:273`), but is dereferenced unconditionally via `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` at line 283 (and at line 267 if `policy->governor == NULL`):

```c
/* xen/drivers/cpufreq/utility.c:257-284 */
    if (policy->governor != data->governor) {
        /* save old, working values */
        struct cpufreq_governor *old_gov = data->governor;

        /* end old governor */
        if (data->governor)
            __cpufreq_governor(data, CPUFREQ_GOV_STOP);

        /* start new governor */
        data->governor = policy->governor;
        if (__cpufreq_governor(data, CPUFREQ_GOV_START)) {
            printk(KERN_WARNING "Fail change to %s governor\n",
                                 data->governor->name);

            /* new governor failed, so re-start old one */
            data->governor = old_gov;
            if (old_gov) {
                __cpufreq_governor(data, CPUFREQ_GOV_START);
                printk(KERN_WARNING "Still stay at %s governor\n",
                                     data->governor->name);
            }
            return -EINVAL;
        }
        /* might be a policy change, too, so fall through */
    }

    return __cpufreq_governor(data, CPUFREQ_GOV_LIMITS);
```

Commit `52776ac43ce` added `data->governor = old_gov;` (`utility.c:272`) on the stated assumption that *"the only current code path leading to this situation frees the policy upon failure"*. That assumption does not hold for a multi-CPU `SW_ALL`/`SW_ANY` `_PSD` domain (`hw_all == 0`, `domain_info->num_processors > 1`) in `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:383-427`):

1. `cpufreq_add_cpu(cpu0)` allocates `policy`, attaches `cpu0` to `policy->cpus`, installs `per_cpu(cpufreq_cpu_policy, cpu0) = policy`, and returns without starting the governor (`cpumask_weight < num_processors`).
2. When the final CPU `cpuN` of the domain is added (`cpumask_weight == num_processors`), `cpufreq_add_cpu(cpuN)` copies `new_policy = *policy`, clears `policy->governor = NULL` (`cpufreq.c:394`), and calls `__cpufreq_set_policy(policy, &new_policy)` (`:399`).
3. If `CPUFREQ_GOV_START` fails (e.g. `cpufreq_governor_dbs()` returns `-EINVAL` at `cpufreq_ondemand.c:232,238` because `policy->cur == 0` or `policy->cpuinfo.transition_latency > TRANSITION_LATENCY_LIMIT * 1000`, or `cpufreq_driver.verify()` fails), `__cpufreq_set_policy()` leaves `policy->governor = NULL` (`utility.c:272`) and `cpufreq_add_cpu(cpuN)` jumps to `err2:`.
4. At `err1:` (`cpufreq.c:417-426`), `cpufreq_add_cpu(cpuN)` removes only `cpuN` from `policy->cpus`. Because `cpu0` is still in `policy->cpus`, `cpumask_empty(policy->cpus)` is false — **`policy` is not freed** and remains installed at `per_cpu(cpufreq_cpu_policy, cpu0)` with `policy->governor == NULL`.
5. Subsequently, either:
   - `cpufreq_limit_change(cpu0)` (`cpufreq.c:215-236`, triggered by ACPI `_PPC` via `set_px_pminfo()` — which does not check `data->governor != NULL`) copies `policy = *data` (`policy.governor == NULL`) and calls `__cpufreq_set_policy(data, &policy)`; or
   - a retry of `cpufreq_add_cpu(cpuN)` copies `new_policy = *policy` (`new_policy.governor == NULL`), sets `policy->governor = NULL`, and calls `__cpufreq_set_policy(policy, &new_policy)`.
6. Inside `__cpufreq_set_policy()`, `cpufreq_driver.verify()` succeeds without inspecting `policy->governor`, `policy->governor != data->governor` (`NULL != NULL`) is false, and line 283 executes `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` -> `data->governor->governor(...)` (`xen/include/acpi/cpufreq/cpufreq.h:287`), causing an immediate NULL pointer dereference and Xen hypervisor panic.

**Call path:**
- Setup: `do_platform_op(XENPF_set_processor_pminfo)` (`xen/arch/x86/platform_hypercall.c:254,581`, `xsm_platform_op(XSM_PRIV)`) -> `set_px_pminfo()` -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` (`cpufreq.c:263,394,399,421`) failing `CPUFREQ_GOV_START` on a multi-CPU `SW_ALL`/`SW_ANY` domain.
- Trigger A: `do_platform_op(XENPF_set_processor_pminfo)` (`XEN_PX_PPC`) -> `set_px_pminfo()` (`cpufreq.c:666`) -> `cpufreq_limit_change()` (`cpufreq.c:215,235`) -> `__cpufreq_set_policy()` (`utility.c:235,283`) -> `__cpufreq_governor()` (`cpufreq.h:287`).
- Trigger B: `do_platform_op(XENPF_cpu_online)` or second `XENPF_set_processor_pminfo` -> `cpufreq_add_cpu()` (`cpufreq.c:386,399`) -> `__cpufreq_set_policy()` (`utility.c:235,283`) -> `__cpufreq_governor()` (`cpufreq.h:287`).

**Preconditions and Qubes OS defaults:**
- Dom0 / host ACPI firmware only (`XSM_PRIV`).
- Governor-based driver (`cpufreq_driver.setpolicy == NULL`, i.e., `cpufreq=xen` or passive `amd-cppc`; Qubes `r44` defaults Intel hosts to HWP via `patch 1016`, where `cpufreq_driver.setpolicy` is non-NULL and returns at `utility.c:255`).
- Multi-CPU `SW_ALL`/`SW_ANY` `_PSD` domain where `CPUFREQ_GOV_START` (or `cpufreq_driver.verify`) fails when the last CPU of the domain is added (e.g., firmware `_PSS` transition latency > 10 ms or `policy->cur == 0`), followed by a `_PPC` event or retry of `cpufreq_add_cpu()`.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `__cpufreq_set_policy()` in `xen/drivers/cpufreq/utility.c` is byte-identical to `r44` (`git log -L 235,284` last touched in `94411808fb`, Sept 2025); defect is still present.
- **`r43` tree:** Identical defect at `xen/drivers/cpufreq/utility.c:439-487` (line 486).
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `__cpufreq_set_policy`.
- **Variants (`xenidx.py similar`):** `set_cpufreq_gov()` (`pm-op.c:218`) and `set_cpufreq_para()` (`pm-op.c:239`) guard against NULL `governor`, whereas `cpufreq_limit_change()` (`cpufreq.c:215-236`), `cpufreq_add_cpu()` (`cpufreq.c:386`), and `cpufreq_del_cpu()` (`cpufreq.c:485`, outside this chunk) do not.

**Ratings:**
- `defect: medium` — Deterministic, zero-race Xen hypervisor NULL pointer dereference (host crash) when `data->governor` is NULL at `utility.c:283`.
- `trigger under Qubes defaults: low` — Dom0/firmware only, requires non-HWP `cpufreq=xen` with a multi-CPU `SW_ALL`/`SW_ANY` `_PSD` domain whose initial governor start fails (malformed/high-latency firmware `_PSS` or zero initial frequency).

---

## LEAD X44-0308-04 | xen/drivers/cpufreq/utility.c:224 | code-note: cpufreq_driver_getavg and __cpufreq_set_policy dereference per_cpu(cpufreq_cpu_policy) without CPU-hotplug locking against cpufreq_del_cpu

**Classification:** `code-note` (not security; dom0 `XEN_SYSCTL_pm_op` racing with dom0 CPU offline).

**Defect description:**
Neither `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:54,177`), `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`), `cpufreq_driver_getavg()` (`xen/drivers/cpufreq/utility.c:212`), nor `__cpufreq_set_policy()` (`utility.c:235`) acquires `get_cpu_maps()` (`cpu_add_remove_lock`) or any cpufreq lock protecting the lifetime of `per_cpu(cpufreq_cpu_policy, cpu)`. Meanwhile, CPU hot-unplug (`cpu_down()` in `xen/common/cpu.c:110-132`) invokes `cpu_notifier_call_chain(cpu, CPU_DOWN_PREPARE, ...)` (`cpu.c:125`) — **before** `stop_machine_run()` (`cpu.c:131`), while `cpu_online(cpu)` is still `true` and other CPUs continue executing `do_sysctl()` under the unrelated `sysctl_lock`. `cpu_callback(CPU_DOWN_PREPARE)` calls `cpufreq_del_cpu(cpu)` (`xen/drivers/cpufreq/cpufreq.c:440,485-496`), which clears `per_cpu(cpufreq_cpu_policy, cpu) = NULL` and frees `policy->drv_data.acpi.freq_table`, `policy->cpus`, and `policy` (`xfree(policy)`).

This creates concurrent use-after-free paths in two functions of `utility.c`:

1. **`cpufreq_driver_getavg()` (`utility.c:212-225`):**
   ```c
   int cpufreq_driver_getavg(unsigned int cpu, unsigned int flag)
   {
       struct cpufreq_policy *policy;
       int freq_avg;

       if (!cpu_online(cpu) || !(policy = per_cpu(cpufreq_cpu_policy, cpu)))
           return 0;

       freq_avg = get_measured_perf(cpu, flag);
       if ( freq_avg > 0 )
           return freq_avg;

       return policy->cur;
   }
   ```
   When called from `do_pm_op(GET_CPUFREQ_AVGFREQ)` (`pm-op.c:408`), line 217 caches `policy`, line 220 executes `get_measured_perf(cpu, USR_GETAVG)` (which may perform a synchronous cross-CPU IPI via `on_selected_cpus()` and return `0` when `!cpu_has_hw_feedback_cap` or when the `APERF`/`MPERF` delta is zero), and line 224 then dereferences `policy->cur` after a concurrent `cpufreq_del_cpu(cpu)` has freed `policy` (use-after-free read).

2. **`__cpufreq_set_policy()` (`utility.c:235-284`):**
   Called from `set_cpufreq_gov()` (`pm-op.c:232`) and `set_cpufreq_para()` (`pm-op.c:256,267`) with a `data` pointer fetched from `per_cpu(cpufreq_cpu_policy, op->cpuid)` without `get_cpu_maps()`. Because `cpu_online(cpu)` remains `true` throughout `CPU_DOWN_PREPARE`, a concurrent `cpufreq_del_cpu(cpu)` can run `cpufreq_driver.exit(data)` (freeing `freq_table`), `free_cpumask_var(data->cpus)`, and `xfree(data)` while `__cpufreq_set_policy()` is mid-execution — causing use-after-free reads and writes on `data` (`utility.c:240,250-283`), `data->drv_data.acpi.freq_table` (inside `cpufreq_frequency_table_verify()`), and `data->governor`. Furthermore, if `SET_CPUFREQ_GOV` is switching to `ondemand`, `__cpufreq_governor(data, CPUFREQ_GOV_START)` (`utility.c:267`) can execute after `cpufreq_del_cpu()` already ran `CPUFREQ_GOV_STOP` and `xfree(data)`, arming `dbs_timer` with a freed `cur_policy` pointer.

**Call path:**
- Reader/writer vCPU: `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:45,54,177`, `xsm_sysctl(XSM_PRIV)`, holds `sysctl_lock` only) -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`) -> `cpufreq_driver_getavg()` (`pm-op.c:408` -> `utility.c:212,224`) or `set_cpufreq_gov()`/`:232` / `set_cpufreq_para()`/`:256,267` -> `__cpufreq_set_policy()` (`utility.c:235-284`).
- Freeing CPU (CPU 0): `do_platform_op(XENPF_cpu_offline)` (`xen/arch/x86/platform_hypercall.c:254,778`, `xsm_platform_op(XSM_PRIV)`) or `do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/arch/x86/sysctl.c:131,158`, which schedules a tasklet via `continue_hypercall_on_cpu(0, cpu_down_helper, ...)` and releases `sysctl_lock` at `xen/common/sysctl.c:485`) -> `cpu_down_helper()` -> `cpu_down()` (`xen/common/cpu.c:110,125`) -> `cpu_callback(CPU_DOWN_PREPARE)` (`cpufreq.c:936`) -> `cpufreq_del_cpu()` (`cpufreq.c:440,493-496`) -> `xfree(policy)`.

**Preconditions and Qubes OS defaults:**
- Dom0 privilege (`XSM_PRIV`) issuing concurrent `XEN_SYSCTL_pm_op` (e.g. `xenpm`) and physical CPU offline (`XENPF_cpu_offline` or `XEN_SYSCTL_cpu_hotplug`, e.g. `xen-hptool cpu-offline` or SMT disable) targeting the same physical CPU `cpu >= 1`.
- Applies under all Qubes `r44` cpufreq drivers (`hwp`, `acpi-cpufreq`, `powernow`, `amd-cppc`), including the Intel HWP default (`patch 1016`), because `cpufreq_del_cpu()` allocates/frees `struct cpufreq_policy` in `CPU_DOWN_PREPARE` for every driver and `GET_CPUFREQ_AVGFREQ` / `SET_CPUFREQ_GOV` / `SET_CPUFREQ_PARA` run without `get_cpu_maps()`.
- Requires concurrent timing overlap between `do_pm_op()` and `CPU_DOWN_PREPARE`.

**Duplicate search and variants:**
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** Both `cpufreq_driver_getavg()` and `__cpufreq_set_policy()` in `utility.c`, `do_pm_op()` in `pm-op.c`, and `cpufreq_del_cpu()` in `cpufreq.c` lack `get_cpu_maps()` / policy locking; defect is still present.
- **`r43` tree:** Identical unsynchronized paths at `xen/drivers/cpufreq/utility.c:375-388` (`cpufreq_driver_getavg`) and `:439-487` (`__cpufreq_set_policy`).
- **`xsa-history.tsv`:** No historical XSAs (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior finding for `cpufreq_driver_getavg` or `__cpufreq_set_policy` hotplug UAF.
- **Variants (`xenidx.py similar` / `query`):** Other `do_pm_op()` sub-ops in `xen/drivers/acpi/pm-op.c` (`get_cpufreq_para`, `cpufreq_update_turbo`, `get_cpufreq_cppc`, `set_cpufreq_cppc`, chunk `X44-0300`) and `get_measured_perf()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c`, chunk `X44-0261`) read `per_cpu(cpufreq_cpu_policy, cpu)` under the same missing `get_cpu_maps()` / cpufreq lock.

**Ratings:**
- `defect: medium` — Real hypervisor heap use-after-free (read in `cpufreq_driver_getavg`, read/write and lingering timer in `__cpufreq_set_policy`) due to complete absence of CPU-hotplug or policy locking between `do_pm_op()` and `CPU_DOWN_PREPARE` -> `cpufreq_del_cpu()`.
- `trigger under Qubes defaults: low` — Dom0 only (outside the untrusted guest threat model) and requires racing `xenpm` / `XEN_SYSCTL_pm_op` concurrently against physical CPU offline (`XENPF_cpu_offline` / `XEN_SYSCTL_cpu_hotplug`).

---

## Non-lead observations (non-memory-safety, dom0/boot only)

- **`get_cpufreq_ondemand_para()` (`cpufreq_ondemand.c:90`):** `*sampling_rate_max = MAX_SAMPLING_RATE / MICROSECS(1)` truncates modulo `2^32` into `uint32_t` if firmware reports `transition_latency` in `(8,589,934 .. 10,000,000]` ns (up to `500 * 10^10 / 1000 = 5 * 10^9 > UINT32_MAX`). Not a memory-safety issue.
- **`dbs_timer_init()` (`cpufreq_ondemand.c:200`):** Checks `processor_pminfo[dbs_info->cpu]->perf.shared_type == CPUFREQ_SHARED_TYPE_HW` instead of `policy->shared_type`; under passive `amd-cppc` (`XEN_CPPC_INIT`), `perf.shared_type` is zero so `stoppable` remains `0` and the timer is never suspended during C-state idle. Not a memory-safety issue.
- **`cpufreq_governor_dbs()` (`cpufreq_ondemand.c:245,292`):** Global `dbs_enable` counter is updated non-atomically without a lock shared between `do_pm_op()` (`sysctl_lock`) and `cpufreq_add_cpu()`/`cpufreq_del_cpu()` (`cpu_add_remove_lock`), and `__cpufreq_set_policy()` (`utility.c:250-253`) leaves `data->min/max/limits/policy` mutated if the subsequent `CPUFREQ_GOV_START` fails at `:267-278`.
