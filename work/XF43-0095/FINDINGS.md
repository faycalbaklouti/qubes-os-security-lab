# Findings for Chunk X43-0095 (`xen/drivers/cpufreq/cpufreq.c`, `xen/drivers/cpufreq/utility.c`, tree `r43`)

All 30 functions in chunk `X43-0095` are confirmed `D0` / boot-only (0 class changes; no attacker-reachable paths from HVM/PVH qubes, PV64 stub domains, or PCI driver domains under Qubes OS defaults). Accordingly, all 6 leads below are dom0/firmware-only memory-safety defects marked `code-note` (not security under the Qubes OS threat model).

## LEAD X43-0095-01 | xen/drivers/cpufreq/cpufreq.c:561 | code-note: set_px_pminfo stores unvalidated platform_limit causing OOB heap read in driver verify

- **Classification:** `code-note` (dom0-only; not security under Qubes OS threat model)
- **Call path:**
  - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:217`) or `compat_platform_op()` (`xen/arch/x86/x86_64/platform_hypercall.c:48`) -> `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:229`) -> `XENPF_set_processor_pminfo` (`XEN_PM_PX`, `platform_hypercall.c:532`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:460`)
  - Initial path: `set_px_pminfo()` (`cpufreq.c:561,577`) -> `cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:682`) -> `cpufreq_add_cpu()` (`cpufreq.c:313`) -> `__cpufreq_set_policy()` (`utility.c:454`) -> `acpi_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:457`) or `powernow_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/powernow.c:196`)
  - Post-init path: `set_px_pminfo()` (`cpufreq.c:561,568`) -> `cpufreq_limit_change()` (`cpufreq.c:182`, returns `-EINVAL` without reverting `pxpt->platform_limit`), followed by any `do_sysctl(XEN_SYSCTL_pm_op)` -> `set_cpufreq_para()` / `set_cpufreq_gov()` -> `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()` / `powernow_cpufreq_verify()`.
- **Defect:** `set_px_pminfo()` unconditionally stores `perf->platform_limit` into `pxpt->platform_limit` without checking `perf->platform_limit < pxpt->state_count`, and does not roll back the field when `cpufreq_limit_change()` rejects an out-of-range value:
  ```c
  /* xen/drivers/cpufreq/cpufreq.c:559-571 */
  if ( perf->flags & XEN_PX_PPC )
  {
      pxpt->platform_limit = perf->platform_limit;

      if ( cpufreq_verbose )
          print_PPC(pxpt->platform_limit);

      if ( pxpt->init == XEN_PX_INIT )
      {
          ret = cpufreq_limit_change(cpu);
          goto out;
      }
  }
  ```
  Both `acpi_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:457`) and `powernow_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/powernow.c:196`) then index `perf->states[perf->platform_limit].core_frequency` without bounds checking, resulting in an arbitrary 32-bit out-of-bounds heap read (up to `0xffffffff * sizeof(struct xen_processor_px)` bytes past `perf->states`, triggering a hypervisor page fault). Separately, `cpufreq_statistic_init()` (`utility.c:133`) and `do_get_pm_info()` (`pmstat.c:102`) compute `state_count - platform_limit`, which underflows.
- **Preconditions under Qubes defaults:** Requires dom0 privilege (`XSM_PRIV` under `# CONFIG_XSM is not set` in `r43/xen/.config`). On Intel Qubes OS 4.3.2 hosts, Qubes patch 1016 (`1016-cpufreq-enable-HWP-by-default.patch`) selects HWP by default (`hwp_cpufreq_verify()` does not dereference `perf->states[platform_limit]`). Triggering the OOB read requires an AMD/Hygon host (`powernow`, default on AMD) or Intel booted with `cpufreq=xen`, plus an out-of-range `_PPC` value (`platform_limit >= state_count`) from ACPI firmware or a dom0 `XENPF_set_processor_pminfo` call.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`xen/drivers/cpufreq/cpufreq.c:661`, `xen/arch/x86/acpi/cpufreq/acpi.c:340`, `xen/arch/x86/acpi/cpufreq/powernow.c:196`).
  - `r44` (`/srv/lanes/xenwave/trees/r44`): still present (`cpufreq.c:661`).
  - `xsa-history.tsv`: no XSAs listed for `xen/drivers/cpufreq/cpufreq.c` or `utility.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no existing advisory or note for `set_px_pminfo` / `platform_limit`.
- **Ratings:**
  - `defect: high` — Unchecked 32-bit index into heap-allocated `perf->states[]` causes immediate hypervisor out-of-bounds read and crash, and a rejected post-init `_PPC` update leaves the corrupt value persisted in `processor_pminfo[cpu]`.
  - `trigger under Qubes defaults: low` — Dom0-only hypercall; default Intel Qubes hosts use HWP rather than `acpi-cpufreq`, and standard ACPI firmware reports `_PPC < state_count`.

## LEAD X43-0095-02 | xen/drivers/cpufreq/utility.c:116 | code-note: 32-bit count*count overflow in cpufreq_statistic_init leads to ZERO_BLOCK_PTR write or heap overflow

- **Classification:** `code-note` (dom0-only; not security under Qubes OS threat model)
- **Call path:**
  - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:229,532`) -> `set_px_pminfo()` (`cpufreq.c:513-534,577`) -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` (`cpufreq.c:302`) -> `cpufreq_statistic_init()` (`xen/drivers/cpufreq/utility.c:89-146`)
  - Subsequent writes: `do_sysctl(XEN_SYSCTL_get_pmstat)` (`xen/common/sysctl.c:45,171`) -> `do_get_pm_info(PMSTAT_reset_pxstat)` (`xen/drivers/acpi/pmstat.c:139`) -> `cpufreq_statistic_reset()` (`utility.c:191`), or `cpufreq_statistic_update()` (`utility.c:84`).
- **Defect:** `set_px_pminfo()` (`cpufreq.c:516`) only checks `perf->state_count <= 1` with no upper bound. In `cpufreq_statistic_init()`, `count` is a `uint32_t`, so `count * count` overflows 32-bit unsigned arithmetic before widening to `unsigned long` in `xzalloc_array()`:
  ```c
  /* xen/drivers/cpufreq/utility.c:91,108,116 */
  uint32_t i, count;
  ...
  count = pmpt->perf.state_count;
  ...
  pxpt->u.trans_pt = xzalloc_array(uint64_t, count * count);
  ```
  - For `count == 65536` (`0x10000`), `count * count` wraps to `0`. `_xmalloc(0, align)` (`xen/common/xmalloc_tlsf.c:613-614`) returns `ZERO_BLOCK_PTR` (`(void *)0x10`), which is non-NULL and passes `if (!pxpt->u.trans_pt)`. `cpufreq_statistic_reset()` (`utility.c:191`) or `cpufreq_statistic_update()` (`utility.c:84`) then writes through `0x10`, causing an immediate hypervisor page fault.
  - For `count == 65537` (`0x10001`), `count * count` wraps to `131073` (~1 MiB allocated), while `cpufreq_statistic_reset()` (`utility.c:191`: `*(pxpt->u.trans_pt + i*count + j) = 0`) writes zeroes up to index `UINT32_MAX` past the end of the `trans_pt` heap buffer (and `cpufreq_statistic_update()` at `utility.c:84` increments past the buffer for `from >= 2`).
- **Preconditions under Qubes defaults:** Requires dom0 privilege (`XSM_PRIV`). `set_px_pminfo()` must receive `perf->state_count >= 65536` (`65536 * 48 = 3 MiB` succeeds in `xmalloc_array()`). Triggering `cpufreq_statistic_reset()` via `do_get_pm_info(PMSTAT_reset_pxstat)` additionally requires `!hwp_active()` (AMD/Hygon default `powernow`, or Intel with `cpufreq=xen`), since `pmstat.c:69-70` returns `-EOPNOTSUPP` when HWP is active; `cpufreq_statistic_init()` itself still runs under HWP and allocates the overflowed `trans_pt`.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **fixed** in commit `09c316130b` ("xvmalloc: extend to cover 2-dimensional arrays", 2025-07-14), which moved the allocation to `xvzalloc_array(uint64_t, count, count)` in `xen/drivers/acpi/pmstat.c:133` using `__builtin_umull_overflow` and `UINT_MAX` capping (preventing both the allocation overflow and 32-bit `i * count + j` overflow in `cpufreq_statistic_reset`). Not backported to `r43` (Xen 4.19.6).
  - `r44` (`/srv/lanes/xenwave/trees/r44`): fixed (`xen/drivers/acpi/pmstat.c:133` has `xvzalloc_array(uint64_t, count, count)`).
  - `xsa-history.tsv`: no XSA entry (treated upstream as hwdom-only).
  - Tracker (`/srv/qubes-lab/tracker`): no existing record.
- **Ratings:**
  - `defect: high` — Clear 32-bit allocation integer overflow causing `ZERO_BLOCK_PTR` crash or multi-GB heap buffer overflow write in `r43` (already confirmed and fixed upstream in 4.22 by `09c316130b`).
  - `trigger under Qubes defaults: low` — Dom0-only; normal ACPI firmware exposes only a handful of `_PSS` P-states, nowhere near `65536`.

## LEAD X43-0095-03 | xen/drivers/cpufreq/utility.c:80 | code-note: cpufreq_statistic_update and cpufreq_residency_update index pt and trans_pt without state_count bounds checks

- **Classification:** `code-note` (dom0/firmware-only; not security under Qubes OS threat model)
- **Call path:**
  - `do_dbs_timer()` (`cpufreq_ondemand.c:176`) / `cpufreq_dbs_timer_resume()` / `do_sysctl(XEN_SYSCTL_pm_op)` -> `__cpufreq_driver_target()` (`utility.c:356`) -> `powernow_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/powernow.c:115,130`) or `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:437`) -> `cpufreq_statistic_update()` (`utility.c:63-87`) -> `cpufreq_residency_update()` (`utility.c:44-61`).
  - Also `do_sysctl(XEN_SYSCTL_get_pmstat)` -> `do_get_pm_info(PMSTAT_get_pxstat)` (`xen/drivers/acpi/pmstat.c:104`) -> `cpufreq_residency_update(op->cpuid, pxpt->u.cur)`.
- **Defect:** Neither `cpufreq_statistic_update()` nor `cpufreq_residency_update()` checks that `from`, `to`, or `state` is `< pmpt->perf.state_count` before writing to `pxpt->u.pt[]` (length `state_count`) and `pxpt->u.trans_pt[]` (length `state_count * state_count`):
  ```c
  /* xen/drivers/cpufreq/utility.c:55-56 (cpufreq_residency_update) */
  if ( likely(delta >= 0) )
      pxpt->u.pt[state].residency += delta;

  /* xen/drivers/cpufreq/utility.c:78-84 (cpufreq_statistic_update) */
  pxpt->u.last = from;
  pxpt->u.cur = to;
  pxpt->u.pt[to].count++;

  cpufreq_residency_update(cpu, from);

  (*(pxpt->u.trans_pt + from * pmpt->perf.state_count + to))++;
  ```
  Two distinct caller paths can pass `from` or `to` `>= pmpt->perf.state_count`:
  1. **AMD `powernow` hardware P-state index:** `powernow_cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/powernow.c:274`) stores `data->freq_table[valid_states].index = perf->states[i].control & HW_PSTATE_MASK` (`0..7`), which is the hardware P-state number rather than the `_PSS` array index. `powernow_cpufreq_target()` (`powernow.c:104,115,130,133`) passes that hardware P-state number directly as `to` (and stores it in `perf->state`, so it becomes `from` on the next transition). If ACPI `_PSS` has fewer entries than `(control & 7) + 1` (for example, `state_count == 2` with a state whose `control & 7` is `2..7`), `pxpt->u.pt[to]`, `pxpt->u.pt[from]`, and `pxpt->u.trans_pt[from * state_count + to]` all read-modify-write out of bounds on the Xen heap.
  2. **Mismatched `_PSS` `state_count` across CPUs in a shared `_PSD` domain:** `cpufreq_add_cpu()` (`cpufreq.c:248-252`) verifies that CPUs sharing a `_PSD` domain match in `coord_type` and `num_processors`, but never checks that `perf->state_count` matches. On `SW_ALL`/`SW_ANY`, `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:436-437`) and `powernow_cpufreq_target()` (`powernow.c:129-130`) pass `policy->cpu`'s `perf->state` and `next_perf_state` to `cpufreq_statistic_update(j, ...)` for every sibling CPU `j`, overflowing CPU `j`'s `pt` and `trans_pt` buffers whenever CPU `j` was registered with fewer P-states than `policy->cpu`.
- **Preconditions under Qubes defaults:** Dom0/ACPI-firmware controlled (no guest input). On AMD/Hygon Qubes OS 4.3.2 hosts, `powernow` and the `ondemand` governor (`cpufreq_gov_dbs`) are enabled by default (`cpufreq_driver_init` calls `powernow_register_driver()`), so sparse `_PSS` P-state numbering (`control & 7 >= state_count`) triggers heap OOB writes automatically during normal frequency transitions. On Intel hosts, requires `cpufreq=xen` (non-HWP) and mismatched `_PSS` counts across a `SW_ALL`/`SW_ANY` `_PSD` domain.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present after the move to `xen/drivers/acpi/pmstat.c:66,90,94` (`cpufreq_residency_update` and `cpufreq_statistic_update` still have no bounds check on `state`, `from`, or `to`, and `powernow.c:274` still assigns `control & HW_PSTATE_MASK`).
  - `r44` (`/srv/lanes/xenwave/trees/r44`): still present (`xen/drivers/acpi/pmstat.c:66,90,94`).
  - `xsa-history.tsv`: no XSA entry.
  - Tracker (`/srv/qubes-lab/tracker`): no existing record.
- **Ratings:**
  - `defect: high` — Unchecked heap array indexing causing out-of-bounds read-modify-writes (`++` and `+= delta`) to both `pt` and `trans_pt` buffers.
  - `trigger under Qubes defaults: medium` — Dom0/firmware-only (not attacker-reachable), but `powernow` + `ondemand` is the active default on AMD Qubes OS 4.3.2 hardware, so any AMD BIOS presenting sparse `_PSS` control indices (`control & 7 >= state_count`) hits this automatically without manual dom0 commands.

## LEAD X43-0095-04 | xen/drivers/cpufreq/cpufreq.c:309 | code-note: shared-policy err2 failure leaves policy->governor NULL causing NULL dereference in __cpufreq_set_policy

- **Classification:** `code-note` (dom0/firmware-only; not security under Qubes OS threat model)
- **Call path:**
  - Failure path: `set_px_pminfo()` (`cpufreq.c:577`) / `cpu_callback()` (`cpufreq.c:680`) -> `cpufreq_add_cpu()` (`cpufreq.c:308-343`) -> `__cpufreq_set_policy()` (`utility.c:439-487`, fails -> `goto err2`).
  - Crash path: subsequent `cpufreq_add_cpu()` (`cpufreq.c:308-313`) or `set_px_pminfo(XEN_PX_PPC)` -> `cpufreq_limit_change()` (`cpufreq.c:185-190`) -> `__cpufreq_set_policy()` (`utility.c:462,486`) -> `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` (`xen/include/acpi/cpufreq/cpufreq.h:154`).
- **Defect:** On a shared `_PSD` domain (`SW_ALL` or `SW_ANY`, `hw_all == 0`, `num_processors >= 2`), when the final CPU of the domain is added, `cpufreq_add_cpu()` unconditionally overwrites `policy->governor = NULL` before calling `__cpufreq_set_policy()`:
  ```c
  /* xen/drivers/cpufreq/cpufreq.c:308-343 */
  memcpy(&new_policy, policy, sizeof(struct cpufreq_policy));
  policy->governor = NULL;

  cpufreq_cmdline_common_para(&new_policy);

  ret = __cpufreq_set_policy(policy, &new_policy);
  if (ret) {
      if (new_policy.governor == CPUFREQ_DEFAULT_GOVERNOR)
          goto err2;
      ...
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
  If `__cpufreq_set_policy()` fails (for example, `cpufreq_governor_dbs` rejects `transition_latency > TRANSITION_LATENCY_LIMIT * 1000`, or `cpufreq_driver.verify` fails), `err1` clears only the newly added CPU from `policy->cpus`. Because earlier CPU(s) remain in `policy->cpus`, `policy` is not freed and remains live with `policy->governor == NULL`. On a subsequent `cpufreq_add_cpu()` retry (copying `policy->governor == NULL` into `new_policy.governor`) or `cpufreq_limit_change()` (`cpufreq.c:185-190`, copying `data->governor == NULL` into `policy.governor`), `__cpufreq_set_policy()` (`utility.c:462`) sees `policy->governor == data->governor` (`NULL == NULL`), skips the governor-change branch, and unconditionally invokes `__cpufreq_governor(data, CPUFREQ_GOV_LIMITS)` at `utility.c:486`, dereferencing `data->governor->governor` (`NULL` pointer dereference -> Xen crash). `__cpufreq_set_policy()` also lacks a `NULL` check on `policy->governor` before `__cpufreq_governor(data, CPUFREQ_GOV_START)` at `utility.c:471`.
- **Preconditions under Qubes defaults:** Dom0/firmware-only (`XSM_PRIV`). Requires `SW_ALL` or `SW_ANY` `_PSD` coordination with `num_processors >= 2` (so not Intel HWP default, which uses `HW_ALL`), a `__cpufreq_set_policy()` failure on the last CPU of the `_PSD` domain, and a subsequent retry of `cpufreq_add_cpu()` or a `_PPC` limit change on any CPU in that domain.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`xen/drivers/cpufreq/cpufreq.c:393-394,417-429`, `xen/drivers/cpufreq/utility.c:260-285`). Commit `7610180ff9` only guarded `policy->governor = NULL` with `if ( cpufreq_driver.setpolicy == NULL )`, which remains true for `acpi-cpufreq` and `powernow`.
  - `r44` (`/srv/lanes/xenwave/trees/r44`): still present (`cpufreq.c:393-394`, `utility.c:260-285`).
  - `xsa-history.tsv`: no XSA entry.
  - Tracker (`/srv/qubes-lab/tracker`): no existing record.
- **Ratings:**
  - `defect: medium` — Deterministic hypervisor NULL-pointer dereference triggered by a documented error-handling path (`err2`) on multi-CPU shared policies.
  - `trigger under Qubes defaults: low` — Dom0/firmware-only; requires `SW_ALL`/`SW_ANY` `_PSD` coordination, a governor start/verify failure, and a second add or `_PPC` event.

## LEAD X43-0095-05 | xen/drivers/cpufreq/cpufreq.c:404 | code-note: unsynchronized cpufreq_del_cpu teardown and cpufreq_add_cpu error path allow use-after-free on cpufreq_cpu_policy

- **Classification:** `code-note` (dom0-only; not security under Qubes OS threat model)
- **Call path:**
  - Teardown path: `do_platform_op(XENPF_cpu_offline)` (`platform_hypercall.c:712`, releases `xenpf_lock` and queues tasklet `cpu_down_helper` on CPU 0) or `do_platform_op(XENPF_core_parking)` or `do_sysctl(XEN_SYSCTL_smt)` -> `cpu_down()` (`xen/common/cpu.c:124`, `CPU_DOWN_PREPARE`, holding `cpu_hotplug_lock`) -> `cpu_callback()` (`cpufreq.c:683`) -> `cpufreq_del_cpu()` (`cpufreq.c:354-420`).
  - Concurrent reader paths: `do_sysctl(XEN_SYSCTL_pm_op)` (`xen/common/sysctl.c:175`, holding only `sysctl_lock`) -> `do_pm_op()` (`pmstat.c:209,318,336,417`, `utility.c:380,400,427`) or `do_platform_op(XENPF_set_processor_pminfo)` (`platform_hypercall.c:532`, holding `xenpf_lock`) -> `cpufreq_limit_change()` (`cpufreq.c:176`).
  - Init-failure stale-pointer window: `set_px_pminfo()` / `cpu_callback(CPU_ONLINE)` -> `cpufreq_add_cpu()` (`cpufreq.c:279-286`).
- **Defect:** No lock or RCU grace period synchronizes `per_cpu(cpufreq_cpu_policy, cpu)`, `struct cpufreq_policy`, driver data (`cpufreq_drv_data[cpu]` / `hwp_drv_data`), or `cpufreq_dom_list_head` across `cpufreq_del_cpu()`, `cpufreq_add_cpu()`, `do_pm_op()`, and `cpufreq_limit_change()`:
  ```c
  /* xen/drivers/cpufreq/cpufreq.c:398-407 (cpufreq_del_cpu) */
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
  `cpufreq_del_cpu()` executes during `CPU_DOWN_PREPARE`, while `cpu_online(cpu)` is still true. A concurrent `do_sysctl(XEN_SYSCTL_pm_op)` or `cpufreq_limit_change()` on another CPU passes `cpu_online(cpu)`, reads `policy = per_cpu(cpufreq_cpu_policy, cpu)`, and then dereferences `policy`, `policy->cpus`, and `cpufreq_drv_data[cpu]` / `hwp_drv_data` after `cpufreq_del_cpu()` has freed them (use-after-free). Independently, `cpufreq_add_cpu()` publishes `per_cpu(cpufreq_cpu_policy, cpu) = policy` at `cpufreq.c:279` before calling `cpufreq_driver.init(policy)` and, when `init` fails, frees `policy->cpus` and `policy` at lines 283-284 *before* clearing `per_cpu(cpufreq_cpu_policy, cpu) = NULL` at line 285, exposing a dangling pointer to concurrent readers; concurrent `set_px_pminfo` (`xenpf_lock`) and CPU hotplug (`cpu_hotplug_lock`) can also race on `cpufreq_dom_list_head`.
- **Preconditions under Qubes defaults:** Dom0-only (`XSM_PRIV`). Requires concurrent dom0 runtime CPU hotplug / core parking / SMT toggle racing against dom0 `xenpm` (`XEN_SYSCTL_pm_op`) or `_PPC` updates (`XENPF_set_processor_pminfo`). ACPI S3 suspend (`enter_state()`) freezes domains before calling `disable_nonboot_cpus()`, so normal suspend/resume does not trigger this race.
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`xen/drivers/cpufreq/cpufreq.c:356-364,487-501`).
  - `r44` (`/srv/lanes/xenwave/trees/r44`): still present (`cpufreq.c:356-364,487-501`).
  - `xsa-history.tsv`: no XSA entry.
  - Tracker (`/srv/qubes-lab/tracker`): no existing record.
- **Ratings:**
  - `defect: high` — Unsynchronized heap `xfree(policy)` / `cpufreq_driver.exit(policy)` during `CPU_DOWN_PREPARE` and free-before-NULL in `cpufreq_add_cpu()` produce textbook hypervisor use-after-free conditions.
  - `trigger under Qubes defaults: low` — Dom0-only; requires racing dom0 CPU hotplug/SMT toggling against `xenpm` or `_PPC` hypercalls, which does not happen during standard Qubes OS 4.3.2 operation.

## LEAD X43-0095-06 | xen/drivers/cpufreq/utility.c:96 | code-note: cpufreq_statistic_init re-initializes live per-CPU spinlock while CPU is online

- **Classification:** `code-note` (dom0-only; not security under Qubes OS threat model)
- **Call path:**
  - `cpu_up()` (`xen/common/cpu.c:169-173`, marks `cpu` online in `__cpu_up()`, then runs `CPU_ONLINE` notifier) or `cpu_down()` (`xen/common/cpu.c:144`, `CPU_DOWN_FAILED`) -> `cpu_callback()` (`cpufreq.c:680`) -> `cpufreq_add_cpu()` (`cpufreq.c:302`) -> `cpufreq_statistic_init()` (`xen/drivers/cpufreq/utility.c:96`).
  - Concurrent lock holder: `do_sysctl(XEN_SYSCTL_get_pmstat)` -> `do_get_pm_info()` (`pmstat.c:93,139`) -> `spin_lock(&per_cpu(cpufreq_statistic_lock, op->cpuid))` (either `PMSTAT_get_pxstat` or `PMSTAT_reset_pxstat` -> `cpufreq_statistic_reset()`).
- **Defect:** `cpufreq_statistic_init()` calls `spin_lock_init(cpufreq_statistic_lock)` (`*(l) = (spinlock_t)SPIN_LOCK_UNLOCKED`) unconditionally on every invocation:
  ```c
  /* xen/drivers/cpufreq/utility.c:94-101 */
  spinlock_t *cpufreq_statistic_lock = &per_cpu(cpufreq_statistic_lock, cpu);

  spin_lock_init(cpufreq_statistic_lock);

  if ( !pmpt )
      return -EINVAL;

  spin_lock(cpufreq_statistic_lock);
  ```
  During `cpu_up()`, `__cpu_up(cpu)` sets `cpu` online before `CPU_ONLINE` invokes `cpufreq_add_cpu(cpu)` -> `cpufreq_statistic_init(cpu)` (and during `CPU_DOWN_FAILED`, `cpu` never went offline). Because `do_get_pm_info()` checks only `cpu_online(op->cpuid)` and `pmpt->perf.init & XEN_PX_INIT` (which remains set across CPU offline/online), a concurrent dom0 `PMSTAT_get_pxstat` or `PMSTAT_reset_pxstat` call can acquire `cpufreq_statistic_lock` on `cpu` while `cpufreq_statistic_init(cpu)` resets the lock word to unlocked, breaking mutual exclusion around `per_cpu(cpufreq_statistic_data, cpu)` (allowing concurrent access/free with `cpufreq_statistic_exit` on `err2` or `cpufreq_del_cpu`).
- **Preconditions under Qubes defaults:** Dom0-only (`XSM_PRIV`). On Intel Qubes OS 4.3.2 hosts with default HWP, `do_get_pm_info(PMSTAT_PX)` returns `-EOPNOTSUPP` at `pmstat.c:69-70`. Triggering requires an AMD/Hygon host (`powernow`) or Intel with `cpufreq=xen`, plus concurrent dom0 CPU online/hotplug and `PMSTAT_get_pxstat` / `PMSTAT_reset_pxstat` (`xenpm`).
- **Duplicate search:**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): still present (`xen/drivers/acpi/pmstat.c:106` still calls `spin_lock_init(cpufreq_statistic_lock)` on every `cpufreq_statistic_init(cpu)`).
  - `r44` (`/srv/lanes/xenwave/trees/r44`): still present (`xen/drivers/acpi/pmstat.c:106`).
  - `xsa-history.tsv`: no XSA entry.
  - Tracker (`/srv/qubes-lab/tracker`): no existing record.
- **Ratings:**
  - `defect: medium` — Re-initializing a live spinlock breaks locking invariants on `cpufreq_statistic_data` and can cause lock corruption or concurrent access with teardown.
  - `trigger under Qubes defaults: low` — Dom0-only; requires non-HWP cpufreq plus a tight race between CPU hotplug (`CPU_ONLINE` / `CPU_DOWN_FAILED`) and dom0 `xenpm` P-state queries/resets.
