# Findings for Chunk X44-0307

Chunk: `X44-0307` (`r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` queue `9b0525df4bcc`, class `D0`).
Files: `xen/drivers/cpufreq/cpufreq.c:1-969`, `xen/drivers/cpufreq/cpufreq_misc_governors.c:1-217`.

All 33 functions in this chunk are confirmed D0/boot-only: none is reachable from an HVM/PVH qube, a PV stub domain, or a driver domain under Qubes OS defaults (`# CONFIG_XSM is not set`, so `xsm_platform_op(XSM_PRIV)` and `xsm_sysctl(XSM_PRIV)` restrict every runtime entry point to `is_control_domain(current->domain)`, i.e. dom0). Therefore, **no security leads** were found.

Per METHOD step 3, five clear dom0-only memory-safety defects are recorded below as **`code-note`** leads (not security).

---

## LEAD X44-0307-01 | xen/drivers/cpufreq/cpufreq.c:484 | code-note: cpufreq_del_cpu() skips CPUFREQ_GOV_STOP on partially populated SW_ALL/SW_ANY domains, freeing policy while ondemand dbs_timer remains armed (heap UAF)

- **Classification:** `code-note` (not security; dom0-only).
- **Path:**
  - Start governor on a partially populated `SW_ALL`/`SW_ANY` `_PSD` domain (`cpumask_weight(cpufreq_dom->map) < domain_info->num_processors`):
    `do_sysctl()` (`xen/common/sysctl.c:32`, gated by `xsm_sysctl(XSM_PRIV, op)` at `:47`) -> `XEN_SYSCTL_pm_op` (`:177`) -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332,383`) -> `set_cpufreq_gov()` (`pm-op.c:207,232`, does not check `cpumask_weight == num_processors`) -> `__cpufreq_set_policy()` (`xen/drivers/cpufreq/utility.c:235,267`) -> `cpufreq_governor_dbs(policy, CPUFREQ_GOV_START)` (`xen/drivers/cpufreq/cpufreq_ondemand.c:225,274`) -> `dbs_timer_init()` (`:192-204`, sets `this_dbs_info->cur_policy = policy`, `enable = 1`, arms `per_cpu(dbs_timer, cpu)`).
  - Remove the last online CPU of that policy:
    `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV)` at `:253`) -> `XENPF_cpu_offline` / `XENPF_core_parking` / `XENPF_enter_acpi_sleep`, or `do_sysctl()` -> `XEN_SYSCTL_cpu_hotplug` -> `cpu_down()` (`xen/common/cpu.c:110,123`) -> `cpu_callback(CPU_DOWN_PREPARE)` (`cpufreq.c:924,936`) -> `cpufreq_del_cpu(cpu)` (`cpufreq.c:440,484-496`) [or S3 `enter_state()` -> `cpufreq_del_cpu(0)` (`xen/arch/x86/acpi/power.c:202`)].
- **What goes wrong:**
  In `cpufreq_del_cpu()` (`xen/drivers/cpufreq/cpufreq.c:484-496`):
  ```c
    /* for HW_ALL, stop gov for each core of the _PSD domain */
    /* for SW_ALL & SW_ANY, stop gov for the 1st core of the _PSD domain */
    if ( hw_all || cpumask_weight(cpufreq_dom->map) ==
                   domain_info->num_processors )
        __cpufreq_governor(policy, CPUFREQ_GOV_STOP);

    cpufreq_statistic_exit(cpu);
    per_cpu(cpufreq_cpu_policy, cpu) = NULL;
    cpumask_clear_cpu(cpu, policy->cpus);
    cpumask_clear_cpu(cpu, cpufreq_dom->map);

    if (cpumask_empty(policy->cpus)) {
        alternative_call(cpufreq_driver.exit, policy);
        free_cpumask_var(policy->cpus);
        xfree(policy);
    }
  ```
  `cpufreq_del_cpu()` assumes a governor can only be running on a `SW_ALL`/`SW_ANY` domain when `cpumask_weight(cpufreq_dom->map) == domain_info->num_processors`. However, `set_cpufreq_gov()` starts the governor (including `ondemand`) even when fewer than `domain_info->num_processors` CPUs are online in the domain (for instance, when SMT siblings are disabled via `smt=0` or after another CPU in the domain was offlined). When the last remaining online CPU in `policy->cpus` is removed, `hw_all` is 0 and `cpumask_weight(cpufreq_dom->map) < domain_info->num_processors`, so line 486 `__cpufreq_governor(policy, CPUFREQ_GOV_STOP)` (which calls `dbs_timer_exit()` / `kill_timer()`) is skipped. Lines 493-496 immediately call `cpufreq_driver.exit(policy)` (freeing `freq_table`), `free_cpumask_var(policy->cpus)`, and `xfree(policy)` while `per_cpu(dbs_timer, policy->cpu)` remains armed with `this_dbs_info->enable == 1` and `this_dbs_info->cur_policy == policy`. When the CPU goes offline, `timer.c:669` (`migrate_timers_from_cpu()`) migrates the armed timer to another online CPU, where `do_dbs_timer()` -> `dbs_check_cpu()` (`cpufreq_ondemand.c:110-185`) dereferences the freed `policy`, freed `policy->cpus`, and freed `freq_table`.
- **Preconditions (with Qubes defaults):**
  - Privileged dom0 caller (`is_control_domain(d)` via `XEN_SYSCTL_pm_op` and CPU offline / S3).
  - `CONFIG_HAS_CPUFREQ=y` and `CONFIG_PM_OP=y` (both enabled in Qubes `r44` and `r43`).
  - `smt=0` is enabled by default in Qubes OS, which naturally creates partially populated multi-thread `_PSD` domains (`cpumask_weight < num_processors`) on platforms whose ACPI `_PSD` uses `SW_ALL` or `SW_ANY` across SMT siblings.
  - Requires a non-HWP driver using `SW_ALL` or `SW_ANY` coordination (`acpi-cpufreq`; Intel HWP and AMD CPPC use `HW_ALL`). Note that Qubes patch `1016` sets HWP first on Intel and currently breaks default `cpufreq=xen` fallback on non-HWP/AMD systems (`EXP-U71/notes/note-cpufreq-1016.md`).
  - Requires dom0 to switch the governor (e.g., via `xenpm set-scaling-governor` to `performance` then `ondemand`) while the domain is partially populated, then offline the remaining CPU(s) or enter S3.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` `119f9b8f47a2`, `git log -L 445,510:xen/drivers/cpufreq/cpufreq.c`): **not fixed**; the `if ( hw_all || cpumask_weight(cpufreq_dom->map) == domain_info->num_processors )` guard is unchanged (only commit `05457c29c0` added `!processor_pminfo` null checks).
  - `xsa-history.tsv`: no XSAs touch `xen/drivers/cpufreq/cpufreq.c`.
  - Tracker (`/srv/qubes-lab/tracker`): not previously reported.
- **Other tree (`r43`):** Identical bug present at `xen/drivers/cpufreq/cpufreq.c:394-407`.
- **Variants checked (`xenidx.py`):** Checked `similar r44:xen/drivers/cpufreq/cpufreq.c:cpufreq_del_cpu` and `query "free policy or per-cpu cpufreq structure without locking against concurrent sysctl or timer"` (`powernow_cpufreq_cpu_exit`, `acpi_cpufreq_cpu_exit`, `amd_cppc_cpufreq_cpu_exit`, `hwp_cpufreq_cpu_exit`, `cpufreq_statistic_exit`). The `*_cpu_exit` driver hooks only free driver-private data (`freq_table`) when called by `cpufreq_del_cpu()`; the missing unconditional stop before freeing `policy` is localized to `cpufreq_del_cpu()`.
- **Ratings:**
  - `defect: high` — deterministic hypervisor heap use-after-free in timer softirq context (`policy`, `policy->cpus`, and `freq_table` freed while `dbs_timer` remains armed and migrated to an online CPU).
  - `trigger under Qubes defaults: low` — dom0-only and requires `SW_ALL`/`SW_ANY` `_PSD` coordination with `acpi-cpufreq` plus manual governor switching via `xenpm` before CPU offline/S3; modern Intel HWP and AMD CPPC hosts use `HW_ALL`.

---

## LEAD X44-0307-02 | xen/drivers/cpufreq/cpufreq.c:395 | code-note: cpufreq_add_cpu() err2 path leaves policy->governor == NULL on a live shared policy, causing a deterministic NULL dereference in cpufreq_limit_change() or retry of cpufreq_add_cpu()

- **Classification:** `code-note` (not security; dom0/firmware-only).
- **Path:**
  - Initial failure leaving `policy->governor == NULL`:
    `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, `xsm_platform_op(XSM_PRIV)` at `:253`) -> `XENPF_set_processor_pminfo` (`XEN_PM_PX`, `:581`) -> `set_px_pminfo()` (`cpufreq.c:561,675`) -> `cpufreq_cpu_init()` (`arch/x86/acpi/cpufreq/cpufreq.c:252,257`) -> `cpufreq_add_cpu()` (`cpufreq.c:263,385-428`).
  - Subsequent NULL pointer dereference:
    (a) `set_px_pminfo(..., XEN_PX_PPC)` (`cpufreq.c:666`) -> `cpufreq_limit_change()` (`cpufreq.c:215,235`, no `!data->governor` check) -> `__cpufreq_set_policy()` (`utility.c:235,258,283`) -> `__cpufreq_governor()` (`cpufreq.h:286`, `policy->governor->governor(...)`), OR
    (b) second `cpufreq_add_cpu()` for that CPU (`cpufreq.c:388,399`) -> `__cpufreq_set_policy()` (`utility.c:258,283`) -> `__cpufreq_governor()` (`cpufreq.h:286`).
- **What goes wrong:**
  In `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:385-428`):
  ```c
    if ( hw_all || cpumask_weight(cpufreq_dom->map) ==
                   domain_info->num_processors )
    {
        memcpy(&new_policy, policy, sizeof(struct cpufreq_policy));

        /*
         * Only when cpufreq_driver.setpolicy == NULL, we need to deliberately
         * set old gov as NULL to trigger the according gov starting.
         */
        if ( cpufreq_driver.setpolicy == NULL )
            policy->governor = NULL;

        cpufreq_cmdline_common_para(&new_policy);

        ret = __cpufreq_set_policy(policy, &new_policy);
        if (ret) {
            if (new_policy.governor == CPUFREQ_DEFAULT_GOVERNOR)
                /* if default governor fail, cpufreq really meet troubles */
                goto err2;
            else {
                ...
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
  On a multi-CPU `SW_ALL`/`SW_ANY` domain (`!hw_all`, `num_processors >= 2`), CPU 0 allocates `policy` (`policy->governor = cpufreq_opt_governor ?: CPUFREQ_DEFAULT_GOVERNOR`). When the final CPU joins the domain, line 395 overwrites `policy->governor = NULL` on the shared `policy` before calling `__cpufreq_set_policy()`. If `__cpufreq_set_policy()` fails (for example, `cpufreq_governor_dbs` returns `-EINVAL` at `cpufreq_ondemand.c:236` when `transition_latency > 10 ms` or `!policy->cur`), `__cpufreq_set_policy()` restores `data->governor = old_gov` (`NULL`, `utility.c:272`), and `cpufreq_add_cpu()` jumps to `err2:`. Because earlier CPUs are still set in `policy->cpus`, `cpumask_empty(policy->cpus)` is false, so `policy` stays live in `per_cpu(cpufreq_cpu_policy, other_cpu)` with `policy->governor == NULL`.
  Later, `cpufreq_limit_change(other_cpu)` (which omits a `!data->governor` guard, unlike `pm-op.c:110,241`) or a retry of `cpufreq_add_cpu(cpu)` copies `policy->governor == NULL` into the new policy struct and calls `__cpufreq_set_policy()`. At `utility.c:258`, `policy->governor != data->governor` evaluates to `NULL != NULL` (false), skipping governor startup and falling straight through to `utility.c:283`: `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` -> `data->governor->governor(...)` (`cpufreq.h:286`), causing an immediate NULL pointer dereference in Xen.
- **Preconditions (with Qubes defaults):**
  - Privileged dom0 / ACPI firmware (`XENPF_set_processor_pminfo` behind `xsm_platform_op(XSM_PRIV)`).
  - Multi-CPU `SW_ALL`/`SW_ANY` `_PSD` domain (`num_processors >= 2`) with a driver where `cpufreq_driver.setpolicy == NULL` (`acpi-cpufreq` or `powernow`).
  - Governor startup fails on the final CPU (e.g., `_PSS` `transition_latency > 10 ms` rejecting `ondemand`), followed by an ACPI `_PPC` notification (`XEN_PX_PPC` -> `cpufreq_limit_change()`) or CPU re-add (`cpufreq_add_cpu()`).
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` `119f9b8f47a2`, `git log -L 380,435:xen/drivers/cpufreq/cpufreq.c` and `215,240`): **not fixed**; `err2:` still does not restore `policy->governor` and `cpufreq_limit_change()` still lacks a `!data->governor` check.
  - `xsa-history.tsv`: no XSAs touch `xen/drivers/cpufreq/cpufreq.c`.
  - Tracker (`/srv/qubes-lab/tracker`): not previously reported.
- **Other tree (`r43`):** Identical bug present at `xen/drivers/cpufreq/cpufreq.c:309-343` and `:170-191`.
- **Variants checked (`xenidx.py`):** Checked `similar r44:xen/drivers/cpufreq/cpufreq.c:cpufreq_add_cpu` and callers of `__cpufreq_set_policy` (`pm-op.c:207,235`). `set_cpufreq_para()` (`pm-op.c:241`) and `get_cpufreq_para()` (`pm-op.c:110`) explicitly check `!policy->governor`, whereas `cpufreq_limit_change()` and `cpufreq_add_cpu()` do not.
- **Ratings:**
  - `defect: high` — deterministic hypervisor NULL pointer dereference crashing the host.
  - `trigger under Qubes defaults: low` — dom0/firmware-only and requires a multi-CPU `SW_ALL`/`SW_ANY` domain with failing governor init plus a subsequent `_PPC` update or CPU re-online.

---

## LEAD X44-0307-03 | xen/drivers/cpufreq/cpufreq.c:298 | code-note: Missing locking across cpufreq_dom_list_head and per_cpu(cpufreq_cpu_policy) permits concurrent heap UAF, list corruption, and OOB processor_pminfo[nr_cpu_ids] read

- **Classification:** `code-note` (not security; dom0-only).
- **Path:**
  Three entry paths mutate or dereference `cpufreq_dom_list_head` and `per_cpu(cpufreq_cpu_policy, cpu)` under three mutually disjoint locks (zero locks exist anywhere in `xen/drivers/cpufreq/` or `xen/drivers/acpi/pm-op.c`):
  1. `do_platform_op(XENPF_set_processor_pminfo)` (`xen/arch/x86/platform_hypercall.c:242,262,581,624`, holds `xenpf_lock` only; does **not** take `get_cpu_maps()`) -> `set_px_pminfo()` / `set_cppc_pminfo()` -> `cpufreq_add_cpu()` (`cpufreq.c:263`) and `cpufreq_limit_change()` (`cpufreq.c:215`).
  2. `XENPF_cpu_online` / `XENPF_cpu_offline` / `XENPF_core_parking` (`platform_hypercall.c:752,779,806`) and `XEN_SYSCTL_cpu_hotplug` (`arch/x86/sysctl.c:155`), which dispatch `continue_hypercall_on_cpu(0, ...)` and release `xenpf_lock` / `sysctl_lock` before `cpu_up()` / `cpu_down()` (`xen/common/cpu.c:110,150`, holds `cpu_add_remove_lock` only) runs `cpu_callback()` (`cpufreq.c:924`) -> `cpufreq_add_cpu()` and `cpufreq_del_cpu()` (`cpufreq.c:440`).
  3. `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:32,58,177`, holds `sysctl_lock` only; does **not** take `get_cpu_maps()`) -> `do_pm_op()` (`pm-op.c:332`) -> `set_cpufreq_para()` -> `write_userspace_scaling_setspeed()` (`cpufreq_misc_governors.c:68`), `set_cpufreq_gov()`, `get_cpufreq_para()`, etc.
- **What goes wrong:**
  1. **Heap use-after-free of `struct cpufreq_policy` and `freq_table`:** `cpufreq_del_cpu(cpu)` runs on `CPU_DOWN_PREPARE` (while `cpu_online(cpu)` is still true, before `stop_machine_run(take_cpu_down)` in `xen/common/cpu.c:123-131`) and frees `policy->drv_data.acpi.freq_table`, `policy->cpus`, and `policy` (`cpufreq.c:493-496`) without synchronizing against `xenpf_lock` or `sysctl_lock`. Concurrent callers `cpufreq_limit_change(cpu)` (`cpufreq.c:221-235`, under `xenpf_lock`) and `write_userspace_scaling_setspeed(cpu, freq)` (`cpufreq_misc_governors.c:72-82`, under `sysctl_lock`) check `cpu_online(cpu)` and load `policy = per_cpu(cpufreq_cpu_policy, cpu)`, then dereference and pass `policy` to `__cpufreq_set_policy()` / `__cpufreq_driver_target()` after `cpufreq_del_cpu()` has freed it. Likewise, `cpufreq_add_cpu()` publishes `per_cpu(cpufreq_cpu_policy, cpu) = policy` at line 358 before `cpufreq_driver.init(policy)` runs, and on driver init failure calls `xfree(policy)` at line 363 *before* clearing `per_cpu(cpufreq_cpu_policy, cpu) = NULL` at line 364:
     ```c
        policy->cpu = cpu;
        per_cpu(cpufreq_cpu_policy, cpu) = policy;

        ret = alternative_call(cpufreq_driver.init, policy);
        if (ret) {
            free_cpumask_var(policy->cpus);
            xfree(policy);
            per_cpu(cpufreq_cpu_policy, cpu) = NULL;
            goto err0;
        }
     ```
  2. **Unlocked `cpufreq_dom_list_head` mutation, out-of-bounds `processor_pminfo[nr_cpu_ids]` read, and NULL dereference:** Concurrent `cpufreq_add_cpu()` (from `set_px_pminfo`/`set_cppc_pminfo` under `xenpf_lock`) and `cpufreq_add_cpu()`/`cpufreq_del_cpu()` (from `cpu_callback` under `cpu_add_remove_lock`) walk, insert into (`cpufreq.c:298,317`), and delete/free entries from (`cpufreq.c:431-433,471,500-503`) `cpufreq_dom_list_head` with no lock. Because `cpufreq_add_cpu()` links the new `cpufreq_dom` at line 317 while `cpufreq_dom->map` is still empty (populated only at line 379), a concurrent `cpufreq_add_cpu()` matching that `dom` evaluates `firstcpu = cpumask_first(cpufreq_dom->map)` (`cpufreq.c:323`) -> `nr_cpu_ids`, then calls `get_psd_info(nr_cpu_ids, ...)` (`cpufreq.c:243`), indexing `processor_pminfo[nr_cpu_ids]` (out-of-bounds read past `processor_pminfo[NR_CPUS]` when `nr_cpu_ids == NR_CPUS`, or NULL dereference otherwise). Similarly, `cpufreq_del_cpu()` zeroes `per_cpu(cpufreq_cpu_policy, cpu)` at line 489 before clearing `cpufreq_dom->map` at line 491, allowing a concurrent `cpufreq_add_cpu()` at line 371 to load `policy = NULL` and dereference `policy->cpus` at line 378.
- **Preconditions (with Qubes defaults):**
  - Privileged dom0 caller only (`xsm_platform_op(XSM_PRIV)` and `xsm_sysctl(XSM_PRIV)`).
  - `CONFIG_HAS_CPUFREQ=y` and `CONFIG_PM_OP=y` (enabled in Qubes `r44` and `r43`).
  - Requires concurrent dom0 CPU hotplug/core-parking (`XENPF_cpu_offline`/`XEN_SYSCTL_cpu_hotplug`/`XENPF_core_parking`) racing with `XENPF_set_processor_pminfo` or `XEN_SYSCTL_pm_op` (e.g., `xenpm`).
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` `119f9b8f47a2`): **not fixed**; `xen/drivers/cpufreq/` still has no synchronization protecting `cpufreq_dom_list_head` or `per_cpu(cpufreq_cpu_policy)`.
  - `xsa-history.tsv`: no XSAs touch `xen/drivers/cpufreq/cpufreq.c` or `cpufreq_misc_governors.c`.
  - Tracker (`/srv/qubes-lab/tracker`): not previously reported.
- **Other tree (`r43`):** Same unlocked architecture in `r43` (`cpufreq.c:170-420`, `cpufreq_misc_governors.c:67-82`).
- **Variants checked (`xenidx.py`):** Checked all callers of `per_cpu(cpufreq_cpu_policy, ...)` across `xen/drivers/acpi/pm-op.c`, `xen/drivers/cpufreq/`, and `xen/arch/x86/acpi/cpufreq/`. Every `pm-op.c` handler (`get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `cpufreq_update_turbo`, `get_cpufreq_cppc`, `set_cpufreq_cppc`) shares the same missing `get_cpu_maps()` / cpufreq lock against `cpufreq_del_cpu()`.
- **Ratings:**
  - `defect: high` — concurrent heap UAF, linked-list corruption, OOB array read (`processor_pminfo[nr_cpu_ids]`), and NULL dereference in Xen.
  - `trigger under Qubes defaults: low` — dom0-only; normal Qubes operation does not run concurrent CPU hotplug/core-parking alongside `xenpm` or `XENPF_set_processor_pminfo`.

---

## LEAD X44-0307-04 | xen/drivers/cpufreq/cpufreq.c:659 | code-note: set_px_pminfo() persists unvalidated perf->platform_limit before bounds checking, enabling OOB heap reads of perf->states[] in acpi/powernow verify hooks

- **Classification:** `code-note` (not security; dom0/firmware-only; producer-side root cause of sibling consumer leads `X44-0261-01` and `X44-0262-02`).
- **Path:**
  - `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242,581`, gated by `xsm_platform_op(XSM_PRIV)` at `:253`) -> `set_px_pminfo()` (`cpufreq.c:561,657-677`):
    1. Initial upload (`flags == XEN_PX_PCT | XEN_PX_PSS | XEN_PX_PSD | XEN_PX_PPC`): stores `pxpt->platform_limit = perf->platform_limit` at line 659, skips `cpufreq_limit_change()`, sets `pmpt->init = XEN_PX_INIT`, calls `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` -> `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()` (`acpi.c:340`) / `powernow_cpufreq_verify()` (`powernow.c:196`).
    2. Subsequent `XEN_PX_PPC` update (`pmpt->init == XEN_PX_INIT`): overwrites `pxpt->platform_limit = perf->platform_limit` at line 659 *before* calling `cpufreq_limit_change(cpu)` at line 666; even though `cpufreq_limit_change()` returns `-EINVAL`, the out-of-bounds `platform_limit` stays persisted in `processor_pminfo[cpu]->perf.platform_limit` for all later policy verifications (`SET_CPUFREQ_GOV`, `SET_CPUFREQ_PARA`, CPU hotplug, S3 resume).
- **What goes wrong:**
  In `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:657-677`):
  ```c
    if ( perf->flags & XEN_PX_PPC )
    {
        pxpt->platform_limit = perf->platform_limit;

        if ( cpufreq_verbose )
            print_PPC(pxpt->platform_limit);

        if ( pmpt->init == XEN_PX_INIT )
        {
            ret = cpufreq_limit_change(cpu);
            goto out;
        }
    }

    if ( perf->flags == ( XEN_PX_PCT | XEN_PX_PSS | XEN_PX_PSD | XEN_PX_PPC ) )
    {
        pmpt->init = XEN_PX_INIT;

        ret = cpufreq_cpu_init(cpu);
        goto out;
    }
  ```
  `perf->platform_limit` is an arbitrary `uint32_t` that is stored into `pxpt->platform_limit` without checking `perf->platform_limit < pxpt->state_count`. Downstream consumers `acpi_cpufreq_verify()` and `powernow_cpufreq_verify()` trust `perf->platform_limit` as a valid index into the heap-allocated `perf->states[]` array (`sizeof(struct xen_processor_px) == 48` bytes), producing an out-of-bounds heap read (or page fault/crash).
- **Preconditions (with Qubes defaults):**
  - Privileged dom0 / ACPI firmware (`XENPF_set_processor_pminfo`, `XSM_PRIV`).
  - `acpi-cpufreq` or `powernow` driver active (`hwp_cpufreq_verify` and `amd_cppc_cpufreq_verify` do not index `perf->states[]`).
  - Malformed ACPI `_PPC` value (`>= state_count`) supplied by firmware or dom0.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` `119f9b8f47a2`): **not fixed**; `set_px_pminfo()` still assigns `pxpt->platform_limit` unconditionally.
  - `xsa-history.tsv`: no XSAs touch `xen/drivers/cpufreq/cpufreq.c`.
  - Tracker (`/srv/qubes-lab/tracker`): consumer sides already recorded in `work/XF44-0261/FINDINGS.md` (`LEAD X44-0261-01`, `acpi.c:340`) and `work/XF44-0262/FINDINGS.md` (`LEAD X44-0262-02`, `powernow.c:196`); this entry records the producer-side root cause in chunk `X44-0307`.
- **Other tree (`r43`):** Identical bug present in `r43` `xen/drivers/cpufreq/cpufreq.c` (`set_px_pminfo`).
- **Variants checked (`xenidx.py`):** Checked `set_cppc_pminfo()` (`cpufreq.c:724`); CPPC has no `states[]` array or `platform_limit` index.
- **Ratings:**
  - `defect: medium` — out-of-bounds heap read by arbitrary 32-bit index scaled by 48 bytes in Xen (`acpi_cpufreq_verify` / `powernow_cpufreq_verify`).
  - `trigger under Qubes defaults: low` — dom0/ACPI-firmware only, and only affects non-HWP `acpi-cpufreq` / `powernow` systems with an out-of-range `_PPC` value.

---

## LEAD X44-0307-05 | xen/drivers/cpufreq/cpufreq.c:328 | code-note: cpufreq_add_cpu() does not check state_count or shared_type consistency across CPUs sharing a _PSD domain, causing heap OOB writes in cpufreq_statistic_update()

- **Classification:** `code-note` (not security; dom0/firmware-only).
- **Path:**
  - `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242,581`, `xsm_platform_op(XSM_PRIV)` at `:253`) -> `set_px_pminfo()` (`cpufreq.c:561,675`) -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` (`cpufreq.c:263,322-382`) attaches a secondary CPU `cpu` to `firstcpu`'s shared `cpufreq_policy` and initializes `per_cpu(cpufreq_statistic_data, cpu)` via `cpufreq_statistic_init(cpu)` (`pmstat.c:99-145`) sized to `processor_pminfo[cpu]->perf.state_count`.
  - Any subsequent frequency transition via `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/acpi.c:251,320-321`) calls `cpufreq_statistic_update(j, perf->state, next_perf_state)` (`xen/drivers/acpi/pmstat.c:72,88-93`) for every `j` in `policy->cpus` using `firstcpu`'s `perf->state` and `next_perf_state` indices.
- **What goes wrong:**
  In `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:322-341`):
  ```c
        /* domain sanity check under whatever coordination type */
        firstcpu = cpumask_first(cpufreq_dom->map);
        ret = get_psd_info(firstcpu, &firstcpu_shared_type,
                           &firstcpu_domain_info);
        if ( ret )
            return ret;

        if ( domain_info->coord_type != firstcpu_domain_info->coord_type ||
             domain_info->num_processors !=
             firstcpu_domain_info->num_processors )
        {
            ...
            return -EINVAL;
        }
  ```
  When `domexist == 1` and `!hw_all` (`SW_ALL`/`SW_ANY`), `cpufreq_add_cpu()` checks only `coord_type` and `num_processors` before sharing `firstcpu`'s `cpufreq_policy` (line 371) and allocating `cpu`'s own statistics arrays sized to `processor_pminfo[cpu]->perf.state_count` (line 381 -> `pmstat.c:127-137`). It never verifies that `processor_pminfo[cpu]->perf.state_count == processor_pminfo[firstcpu]->perf.state_count` (nor that `shared_type == firstcpu_shared_type`). If `cpu` has fewer P-states than `firstcpu`, `acpi_cpufreq_target()` passes `next_perf_state` (derived from `firstcpu`'s `freq_table`, up to `firstcpu`'s `state_count - 1`) to `cpufreq_statistic_update(cpu, perf->state, next_perf_state)`, which writes `pxpt->u.pt[to].count++`, `pxpt->u.pt[from].residency += delta`, and `pxpt->u.trans_pt[from * pmpt->perf.state_count + to]++` (`pmstat.c:66,88,92`) past the end of `cpu`'s heap-allocated `pt` and `trans_pt` buffers.
- **Preconditions (with Qubes defaults):**
  - Privileged dom0 / ACPI firmware (`XENPF_set_processor_pminfo`, `XSM_PRIV`).
  - `acpi-cpufreq` driver active with a multi-CPU `SW_ALL` or `SW_ANY` `_PSD` domain (`!hw_all`).
  - Asymmetric `_PSS` `state_count` reported for sibling CPUs in the same `_PSD` domain.
- **Duplicate search:**
  - Newest upstream (`QubesOS/xen` `dev-qubes` `119f9b8f47a2`): **not fixed**; `cpufreq_add_cpu()` checks only `coord_type` and `num_processors`.
  - `xsa-history.tsv`: no XSAs touch `xen/drivers/cpufreq/cpufreq.c`.
  - Tracker (`/srv/qubes-lab/tracker`): briefly mentioned as an outside-chunk note in `work/XF44-0261/FINDINGS.md:125`; recorded in full here for chunk `X44-0307` where `cpufreq_add_cpu()` lives.
- **Other tree (`r43`):** Identical missing check in `r43` `xen/drivers/cpufreq/cpufreq.c` (`cpufreq_add_cpu`).
- **Variants checked (`xenidx.py`):** Checked `powernow_cpufreq_cpu_init()` (`powernow.c:218-226`, rejects multi-CPU `SW_ALL`/`SW_ANY`), `hwp_cpufreq_cpu_init()` (does not call `cpufreq_statistic_update`), and `amd_cppc_cpufreq_cpu_init()` (requires `HW_ALL`). Only `acpi-cpufreq` with `SW_ALL`/`SW_ANY` shares `policy` across CPUs with Px statistics.
- **Ratings:**
  - `defect: medium` — heap out-of-bounds read/write on `pt` and `trans_pt` in `cpufreq_statistic_update()` when sibling CPUs in one `_PSD` domain have mismatched `state_count`.
  - `trigger under Qubes defaults: low` — dom0/firmware-only and requires `acpi-cpufreq` with `SW_ALL`/`SW_ANY` plus asymmetric per-CPU `_PSS` tables.

---

## Non-memory-safety observations (not leads)

1. **Qubes patch `1016` (`cpufreq.c:68-69`):** `cpufreq_xen_opts[3] = { CPUFREQ_hwp, CPUFREQ_xen }` leaves `cpufreq_xen_cnt = 1`, breaking the default `cpufreq=xen` fallback on AMD and non-HWP Intel systems. Functional bug already documented in `EXP-U71/notes/note-cpufreq-1016.md`.
2. **Unbounded `perf->state_count` in `set_px_pminfo()` (`cpufreq.c:617`):** Checked only for `<= 1` (and `UINT_MAX / 48` inside `_xmalloc_array`). Values `>= 256` truncate `px_stat.{total,last,cur}` (`uint8_t`) and `>= 65536` overflow `ct * ct` in `pmstat.c:285` (copying fewer bytes, not OOB in Xen).
3. **Half-updated state in `set_cppc_pminfo()` (`cpufreq.c:759`):** `pm_info->cppc_data = *cppc_data` runs before `check_psd_pminfo()` and `shared_type != CPUFREQ_SHARED_TYPE_HW`, clobbering prior valid CPPC data on a failed update call.
4. **Stale `policy->cpu` in `cpufreq_del_cpu()` (`cpufreq.c:490`):** Removing the CPU recorded in `policy->cpu` from a multi-CPU shared policy leaves `policy->cpu` pointing to an offline CPU while sibling CPUs remain in `policy->cpus`.
5. **Per-CPU frequency target mismatch in `write_userspace_scaling_setspeed()` (`cpufreq_misc_governors.c:75`):** Writes `per_cpu(cpu_set_freq, cpu)` while `cpufreq_governor_userspace()` reads `per_cpu(cpu_set_freq, policy->cpu)`, which differ on non-leader CPUs of a shared `SW_ALL`/`SW_ANY` policy.
