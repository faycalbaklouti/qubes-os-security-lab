# Findings — X44-0300

No guest-reachable security vulnerabilities were found in chunk `X44-0300`; all 23 functions remain class `D0` under Qubes OS defaults. Three dom0-only memory-safety / concurrency defects in `xen/drivers/acpi/pm-op.c` and `xen/drivers/acpi/pmstat.c` are recorded below as `code-note` leads (not security issues under the Qubes OS threat model).

## LEAD X44-0300-01 | xen/drivers/acpi/pm-op.c:370 | code-note: missing CPU hotplug and policy synchronization in do_pm_op causes cpufreq_policy UAF and get_cpufreq_para heap overflow

**Classification:** `code-note` (not security; dom0 only under Qubes OS defaults).

**Path:**
- `do_sysctl()` (`xen/common/sysctl.c:32`, enforces `xsm_sysctl(XSM_PRIV, op)` at `:45`, acquires `sysctl_lock` at `:54`, releases it at `:485`)
- `case XEN_SYSCTL_pm_op:` -> `do_pm_op(&op->u.pm_op)` (`xen/common/sysctl.c:176-177`)
- `do_pm_op()` (`xen/drivers/acpi/pm-op.c:332`, checks `op->cpuid >= nr_cpu_ids || !cpu_online(op->cpuid)` at `:370` with no `get_cpu_maps()` or cpufreq lock)
- Callees reading `per_cpu(cpufreq_cpu_policy, op->cpuid)`: `get_cpufreq_para()` (`pm-op.c:105`, loop at `:132`), `set_cpufreq_gov()` (`:211`), `set_cpufreq_para()` (`:240`), `get_cpufreq_cppc()` (`:84`), `set_cpufreq_cppc()` (`:321`), `cpufreq_update_turbo()` (`:29`), and `cpufreq_driver_getavg()` (`xen/drivers/cpufreq/utility.c:217`).
- Concurrent teardown/mutation paths (none acquire `sysctl_lock`):
  - `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:160`) or `XENPF_cpu_offline` / `XENPF_cpu_online` / `XENPF_core_parking` (`xen/arch/x86/platform_hypercall.c:751,778,806`) -> `continue_hypercall_on_cpu(0, cpu_down_helper|cpu_up_helper|core_parking_helper, ...)` (releases `sysctl_lock` / `xenpf_lock` before executing on CPU 0) -> `cpu_down()` (`xen/common/cpu.c:110`, holds `cpu_add_remove_lock`) -> `CPU_DOWN_PREPARE` (`cpu.c:125`, while `cpu_online(cpu)` is still true) -> `cpu_callback()` (`xen/drivers/cpufreq/cpufreq.c:936`) -> `cpufreq_del_cpu()` (`cpufreq.c:488-497`), which frees `policy->cpus` and `policy` (`free_cpumask_var(policy->cpus); xfree(policy);`).
  - `XENPF_set_processor_pminfo` (`xen/arch/x86/platform_hypercall.c:581,624`, holds `xenpf_lock`, not `sysctl_lock` or `cpu_add_remove_lock`) -> `set_px_pminfo()` / `set_cppc_pminfo()` -> `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:358-429`), which publishes `per_cpu(cpufreq_cpu_policy, cpu)` before `cpufreq_statistic_init()`/`__cpufreq_set_policy()` (freeing `policy` on `err1`/`err2` rollback) and sets bits in shared `policy->cpus` at `:378`.

**Defect description:**
`do_pm_op()` validates `cpu_online(op->cpuid)` without acquiring `get_cpu_maps()` (unlike `XENPF_get_cpuinfo`, `XENPF_get_cpu_version`, and `XENPF_get_ucode_revision` in `xen/arch/x86/platform_hypercall.c:640,673,709`) or any cpufreq policy lock:

```c
/* xen/drivers/acpi/pm-op.c:370-372 */
    if ( op->cpuid >= nr_cpu_ids || !cpu_online(op->cpuid) )
        return -EINVAL;
    pmpt = processor_pminfo[op->cpuid];
```

Two memory-safety bugs follow from this missing synchronization:

1. **Use-after-free of `struct cpufreq_policy` and `policy->cpus`:** While `do_pm_op()` and its callees hold a raw `policy = per_cpu(cpufreq_cpu_policy, op->cpuid)` pointer across heap allocations, `copy_to_guest()` calls, IPIs (`on_selected_cpus` in `hwp_cpufreq_update`, `powernow_cpufreq_update`, `get_measured_perf`), and `__cpufreq_set_policy()` mutations, a concurrent `cpu_down(op->cpuid)` runs `CPU_DOWN_PREPARE` -> `cpufreq_del_cpu(op->cpuid)` before `stop_machine_run()` clears `cpu_online_map` (`xen/common/cpu.c:125-131`). Under `HW_ALL` coordination (Intel HWP, AMD CPPC, and modern `acpi-cpufreq` where each CPU has a 1-CPU policy), `cpumask_empty(policy->cpus)` is always true, so `cpufreq_del_cpu()` calls `cpufreq_driver.exit(policy)`, `free_cpumask_var(policy->cpus)`, and `xfree(policy)` while `do_pm_op()` is still reading and writing `policy` and `policy->cpus`. Similarly, `cpufreq_add_cpu()` publishes `per_cpu(cpufreq_cpu_policy, cpu)` at `cpufreq.c:358` and frees it on `err1`/`err2` rollback (`cpufreq.c:421-429`) without holding `sysctl_lock`.
2. **Heap buffer overflow in `get_cpufreq_para()` (`pm-op.c:117-134`):**

```c
/* xen/drivers/acpi/pm-op.c:117-134 */
    if ( (op->u.get_para.cpu_num  != cpumask_weight(policy->cpus)) ||
         (op->u.get_para.freq_num != pmpt->perf.state_count)    ||
         (op->u.get_para.gov_num  != gov_num) )
    {
        ...
        return -EAGAIN;
    }

    if ( !(data = xzalloc_array(uint32_t,
                                max(op->u.get_para.cpu_num,
                                    op->u.get_para.freq_num))) )
        return -ENOMEM;

    for_each_cpu(cpu, policy->cpus)
        data[i++] = cpu;
```

`for_each_cpu(cpu, policy->cpus)` writes `data[i++] = cpu` with no `i < op->u.get_para.cpu_num` bound. On a shared `_PSD` policy (`SW_ALL`/`SW_ANY`), if a concurrent `cpufreq_add_cpu()` (via `CPU_ONLINE` or `set_px_pminfo()`) sets an additional CPU bit in `policy->cpus` (`cpufreq.c:378`) between `cpumask_weight(policy->cpus)` and the loop, and the new weight exceeds `max(cpu_num, freq_num)`, `data[i++] = cpu` writes past the end of the `data` heap allocation.

**Preconditions (with Qubes defaults):**
- Privileged dom0 caller (required because `CONFIG_XSM` is unset in Qubes `xen/.config` and `xsm_sysctl(XSM_PRIV)` allows only `is_control_domain`).
- `CONFIG_PM_OP=y` and `CONFIG_HAS_CPUFREQ=y` (both enabled in Qubes `r44` `xen/.config`; `cpufreq_controller` defaults to `FREQCTL_xen`, with Intel HWP enabled by default via Qubes patch `1016-cpufreq-enable-HWP-by-default.patch`).
- For the UAF: dom0 concurrently runs `XEN_SYSCTL_pm_op` (e.g., `xenpm`) targeting a non-boot CPU while offlining that CPU (`XEN_SYSCTL_cpu_hotplug` offline / SMT disable, `XENPF_cpu_offline`, or `XENPF_core_parking`).
- For the `data[i++]` heap overflow: `SW_ALL`/`SW_ANY` shared `_PSD` domain with `cpumask_weight(policy->cpus)` growing past `max(cpu_num, freq_num)` during concurrent `cpufreq_add_cpu()` (`CPU_ONLINE` or `set_px_pminfo`).

**Decisive observation for a lab test:**
On a debug/poisoned-allocator build (`CONFIG_SCRUB_DEBUG=y`, which is enabled in Qubes `xen/.config`), concurrent dom0 `XEN_SYSCTL_pm_op` (`GET_CPUFREQ_PARA` or `enable/disable_turbo`) and CPU offline (`XEN_SYSCTL_cpu_hotplug` offline) on the same non-boot CPU triggers a hypervisor page fault or poisoned-memory dereference (`0xaa...` / `0x55...`) inside `get_cpufreq_para()`, `cpufreq_update_turbo()`, or `hwp_set_misc_turbo()` / `get_hwp_para()` after `cpufreq_del_cpu()` calls `xfree(policy)`.

**Duplicate search:**
- Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable): `xen/drivers/acpi/pm-op.c` differs from `r44` only by commit `05457c29c0` (dynamic `processor_pminfo[]` allocation); `do_pm_op()` still takes neither `get_cpu_maps()` nor any cpufreq policy lock, and `get_cpufreq_para()` still has the unbounded `data[i++] = cpu` loop.
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pm-op.c`.
- Tracker (`/srv/qubes-lab/tracker`): no existing issue, advisory, or finding covers this defect (`XF44-0261` covers `acpi.c:36` and `acpi.c:340` only).

**Other tree (`r43`):**
Affected in `xen/drivers/acpi/pmstat.c` (`do_pm_op` at `:428`, `get_cpufreq_para` at `:196`, before `pm-op.c` was split out). In `r43`, `get_cpufreq_para` allocates `affected_cpus = xzalloc_array(uint32_t, op->u.get_para.cpu_num)` separately at `pmstat.c:228-231` (not `max(cpu_num, freq_num)`), so any single CPU added to a shared `policy->cpus` overflows `affected_cpus`.

**Variants checked (`xenidx.py`):**
- `similar r44:xen/drivers/acpi/pm-op.c:do_pm_op`: checked `do_get_pm_info` (`pmstat.c:223`, uses `cpufreq_statistic_lock` for `cpufreq_statistic_data` and `processor_pminfo`/`processor_powers` are never freed; spinlock re-init issue tracked as LEAD X44-0300-02), `set_cpufreq_para` (`:235`), `set_cpufreq_cppc` (`:319`), `set_cpufreq_gov` (`:207`) (all callers of `per_cpu(cpufreq_cpu_policy, op->cpuid)` included above), and `do_platform_op` (`platform_hypercall.c:640,673,709`, which properly call `get_cpu_maps()`).
- `query "use after free per-cpu pointer during cpu offline hotplug without get_cpu_maps"`: confirmed `get_cpu_maps()` / `put_cpu_maps()` (`xen/common/cpu.c:51-59`) is Xen's standard mechanism for serializing against `cpu_down()`. Note that `cpufreq_limit_change()` (`xen/drivers/cpufreq/cpufreq.c:221`, outside this chunk) also reads `per_cpu(cpufreq_cpu_policy, cpu)` under `xenpf_lock` without `get_cpu_maps()`.

**Ratings:**
- `defect: high` — Clear hypervisor use-after-free (both reads and writes to freed `struct cpufreq_policy` and `policy->cpus`) and heap buffer overflow in `get_cpufreq_para()`.
- `trigger under Qubes defaults: low` — Requires privileged dom0 to invoke `XEN_SYSCTL_pm_op` concurrently with physical CPU offline/online (`XEN_SYSCTL_cpu_hotplug` / `XENPF_cpu_offline`); untrusted qubes cannot reach it, and normal Qubes operation rarely combines `xenpm` with concurrent CPU hotplug.
- `confidence: high` — Verified every lock along `do_sysctl()`, `arch_do_sysctl(XEN_SYSCTL_cpu_hotplug)`, `do_platform_op()`, `cpu_down()` (`CPU_DOWN_PREPARE` before `stop_machine_run`), and `cpufreq_del_cpu()` directly in `r44`.

---

## LEAD X44-0300-02 | xen/drivers/acpi/pmstat.c:105 | code-note: unconditional spin_lock_init in cpufreq_statistic_init overwrites a live held ticket spinlock

**Classification:** `code-note` (not security; dom0 only under Qubes OS defaults).

**Path:**
- Writer/re-init path:
  - `XEN_SYSCTL_cpu_hotplug` (`ONLINE`) or `XENPF_cpu_online` -> `continue_hypercall_on_cpu(0, cpu_up_helper, ...)` -> `cpu_up()` (`xen/common/cpu.c:151`) -> `__cpu_up()` sets `cpu_online_map` (`xen/arch/x86/smpboot.c:410`) -> `cpu_notifier_call_chain(cpu, CPU_ONLINE, ...)` (`common/cpu.c:174`) -> `cpu_callback()` (`xen/drivers/cpufreq/cpufreq.c:933`) -> `cpufreq_add_cpu()` (`cpufreq.c:381`) -> `cpufreq_statistic_init()` (`xen/drivers/acpi/pmstat.c:99`, `spin_lock_init` at `:105`).
  - Also `cpu_down()` `fail:` -> `CPU_DOWN_FAILED` (`common/cpu.c:145`, while `cpu_online(cpu)` never cleared) -> `cpufreq_add_cpu()` -> `cpufreq_statistic_init()`.
  - Also `do_platform_op(XENPF_set_processor_pminfo)` (`xen/arch/x86/platform_hypercall.c:581`, holds `xenpf_lock`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:673-675`, sets `pmpt->init = XEN_PX_INIT` BEFORE calling `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` -> `cpufreq_statistic_init()`).
- Concurrent lock-holder paths (disjoint locks: `sysctl_lock` or timer softirq, neither holding `cpu_add_remove_lock` or `xenpf_lock`):
  - `do_sysctl(XEN_SYSCTL_get_pmstat)` (`xen/common/sysctl.c:171`) -> `do_get_pm_info()` (`xen/drivers/acpi/pmstat.c:223`): checks `cpu_online(op->cpuid)` (`:228`) and `pmpt->init & XEN_PX_INIT` (`:245`), then acquires `spin_lock(cpufreq_statistic_lock)` in `PMSTAT_get_pxstat` (`:267`) or `PMSTAT_reset_pxstat` -> `cpufreq_statistic_reset()` (`:194`).
  - On shared `_PSD` policies (`SW_ALL`/`SW_ANY`), `cpufreq_add_cpu()` adds `cpu` to `policy->cpus` at `cpufreq.c:378` before calling `cpufreq_statistic_init()` at `:381`, so a concurrent ondemand timer calling `acpi_cpufreq_target()` -> `cpufreq_statistic_update(cpu, ...)` (`pmstat.c:79`) also acquires `cpufreq_statistic_lock`.

**Defect description:**
`cpufreq_statistic_init()` unconditionally re-initializes the static per-CPU spinlock `cpufreq_statistic_lock` on every invocation:

```c
/* xen/drivers/acpi/pmstat.c:99-115 */
int cpufreq_statistic_init(unsigned int cpu)
{
    unsigned int i, count;
    struct pm_px *pxpt;
    const struct processor_pminfo *pmpt = processor_pminfo[cpu];
    spinlock_t *cpufreq_statistic_lock = &per_cpu(cpufreq_statistic_lock, cpu);

    spin_lock_init(cpufreq_statistic_lock);

    if ( !pmpt )
        return -EINVAL;

    /* Only need to initialize in Px mode */
    if ( !(pmpt->init & XEN_PX_INIT) )
        return 0;

    spin_lock(cpufreq_statistic_lock);
```

In Xen, `spin_lock_init(l)` performs a non-atomic struct assignment `*(l) = (spinlock_t)SPIN_LOCK_UNLOCKED` (`xen/include/xen/spinlock.h:225`), resetting `tickets.head = 0` and `tickets.tail = 0`, while `_spin_unlock()` unconditionally increments `tickets.head` via `add_sized(&t->head, 1)` (`xen/common/spinlock.c:370`).

Because `cpu_online(cpu)` and `pmpt->init & XEN_PX_INIT` are already true before `cpufreq_statistic_init()` runs in all three paths (`CPU_ONLINE`, `CPU_DOWN_FAILED`, and `set_px_pminfo()`), a concurrent `do_get_pm_info()` (`PMSTAT_get_pxstat` / `PMSTAT_reset_pxstat`) or `cpufreq_statistic_update()` can hold `cpufreq_statistic_lock` (`head=0, tail=1`) when line 105 resets it to `head=0, tail=0`. Two failures follow:

1. **Broken mutual exclusion / use-after-free:** `cpufreq_statistic_init()` acquires the reset lock (`head=0, tail=1`) while the other CPU is still inside its critical section, publishes `per_cpu(cpufreq_statistic_data, cpu) = pxpt`, and unlocks (`head=1, tail=1`). If `do_get_pm_info()` then reads the newly published `pxpt` and begins `copy_to_guest()`, and `cpufreq_add_cpu()` hits `err2:` -> `cpufreq_statistic_exit(cpu)` (`cpufreq.c:419`), `cpufreq_statistic_exit()` acquires the unlocked spinlock and frees `pxpt->u.trans_pt`, `pxpt->u.pt`, and `pxpt` while `do_get_pm_info()` is still copying from them (use-after-free).
2. **Permanent spinlock corruption / host CPU deadlock:** When the original holder finishes and calls `spin_unlock()`, `tickets.head` is incremented past `tickets.tail` (`head = tail + 1`), so `head != tail` permanently and every subsequent `spin_lock()` on that CPU's `cpufreq_statistic_lock` spins forever.

**Preconditions (with Qubes defaults):**
- Privileged dom0 caller (`xsm_sysctl(XSM_PRIV)` / `xsm_platform_op(XSM_PRIV)`).
- `CONFIG_PM_STATS=y` and `CONFIG_HAS_CPUFREQ=y` (enabled in Qubes `r44` `xen/.config`).
- Non-HWP Px cpufreq driver active (`!hwp_active()` and `XEN_PROCESSOR_PM_PX` set). Note: in Qubes `r44`, patch `1016-cpufreq-enable-HWP-by-default.patch` sets `cpufreq_xen_opts = { CPUFREQ_hwp, CPUFREQ_xen }` with `cpufreq_xen_cnt = 1`, so `hwp` is selected by default on HWP-capable Intel CPUs (where `do_get_pm_info(PMSTAT_PX)` returns `-EOPNOTSUPP`); triggering via `do_get_pm_info()` therefore requires `cpufreq=xen` on the Xen command line (or non-HWP systems booted with `cpufreq=xen`).
- Concurrent `XEN_SYSCTL_get_pmstat` (`PMSTAT_get_pxstat` or `PMSTAT_reset_pxstat`) during `XENPF_set_processor_pminfo` (`XEN_PM_PX`) or CPU hot-online (`CPU_ONLINE` / `CPU_DOWN_FAILED`).

**Decisive observation for a lab test:**
On a host booted with `cpufreq=xen`, racing dom0 `XEN_SYSCTL_get_pmstat` (`PMSTAT_get_pxstat`) against CPU online/offline cycles on the same CPU causes `cpufreq_statistic_lock->tickets.head` to overtake `tickets.tail`, hanging the next `do_get_pm_info()` / `cpufreq_statistic_update()` caller on that CPU (or triggering a watchdog NMI / lock-debug assertion on debug builds).

**Duplicate search:**
- Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `xen/drivers/acpi/pmstat.c:105` still calls `spin_lock_init(cpufreq_statistic_lock)` unconditionally (last touched by `bceab282bf` on 2025-08-28, which moved it before the `XEN_PX_INIT` check).
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pmstat.c`.
- Tracker (`/srv/qubes-lab/tracker`): no existing issue, advisory, or finding covers this defect.

**Other tree (`r43`):**
Affected identically at `xen/drivers/cpufreq/utility.c:96` (`cpufreq_statistic_init()` before it was consolidated into `pmstat.c`).

**Variants checked (`xenidx.py`):**
- Grepped all `DEFINE_PER_CPU(spinlock_t, ...)` across `r44/xen/`: `cpufreq_statistic_lock` is the only per-CPU `spinlock_t` in the tree.
- `similar r44:xen/drivers/acpi/pmstat.c:cpufreq_statistic_init` and `query "spin_lock_init called on live per-cpu spinlock during hotplug or reinit"`: checked `vmx_pi_per_cpu_init()` (`xen/arch/x86/hvm/vmx/vmx.c:95`, called only from `CPU_UP_PREPARE` before the CPU is online, unlike `cpufreq_statistic_init()` in `CPU_ONLINE`).

**Ratings:**
- `defect: medium` — Re-initializing a live ticket spinlock causes deterministic lock corruption/deadlock and breaks exclusion around `pxpt` teardown (UAF on rollback), though the race window is narrow.
- `trigger under Qubes defaults: low` — Requires dom0 privileges, `cpufreq=xen` (not default HWP on Skylake+ Intel), and tight concurrency between `XEN_SYSCTL_get_pmstat` and CPU hot-online or initial `set_px_pminfo`.
- `confidence: high` — Verified `spin_lock_init` (`xen/include/xen/spinlock.h:225`), `spin_unlock_common` (`xen/common/spinlock.c:370`), `smpboot.c:410` (`cpu_online_map` set before `CPU_ONLINE`), and `cpufreq.c:673-675`.

---

## LEAD X44-0300-03 | xen/drivers/acpi/pmstat.c:89 | code-note: cpufreq_statistic_update and cpufreq_residency_update index pt and trans_pt without state_count bounds checks

**Classification:** `code-note` (not security; dom0/firmware only under Qubes OS defaults).

**Path:**
- Allocation path:
  - `do_platform_op(XENPF_set_processor_pminfo, XEN_PM_PX)` (`xen/arch/x86/platform_hypercall.c:581`, gated by `xsm_platform_op(XSM_PRIV)`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:614-635`, copies `perf->state_count` entries of `struct xen_processor_px` without validating `states[i].control`) -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu()` (`cpufreq.c:381`) -> `cpufreq_statistic_init()` (`xen/drivers/acpi/pmstat.c:127-146`), which allocates `pxpt->u.trans_pt` (`count * count` `uint64_t`s) and `pxpt->u.pt` (`count` `struct pm_px_val`s) where `count = processor_pminfo[cpu]->perf.state_count`.
- OOB write paths:
  1. AMD `powernow` driver: `powernow_cpufreq_cpu_init()` (`xen/arch/x86/acpi/cpufreq/powernow.c:263`) stores `data->freq_table[valid_states].index = perf->states[i].control & HW_PSTATE_MASK` (0..7, hardware P-state ID rather than `_PSS` array index `i`). On any P-state transition, `powernow_cpufreq_target()` (`powernow.c:104,115,130`) calls `cpufreq_statistic_update(cpu, perf->state, next_perf_state)` with `to = next_perf_state` (and on the next transition `from = perf->state`).
  2. Shared `_PSD` (`SW_ALL`/`SW_ANY`) in `acpi-cpufreq`: `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:329-381`) attaches secondary CPU `j` to `firstcpu`'s `policy` checking only `_PSD` `coord_type` and `num_processors`, not `processor_pminfo[j]->perf.state_count == processor_pminfo[firstcpu]->perf.state_count`. `acpi_cpufreq_target()` (`xen/arch/x86/acpi/cpufreq/acpi.c:282,321-322`) computes `next_perf_state` in `0 .. processor_pminfo[firstcpu]->perf.state_count - 1` and passes it to `cpufreq_statistic_update(j, perf->state, next_perf_state)`.
- Secondary OOB write path: `cpufreq_statistic_update()` stores the unchecked `to` into `pxpt->u.cur` (`pmstat.c:88`), so subsequent `do_get_pm_info(PMSTAT_get_pxstat)` (`pmstat.c:276`) calls `cpufreq_residency_update(op->cpuid, pxpt->u.cur)` -> `pxpt->u.pt[state].residency += delta` (`pmstat.c:66`).

**Defect description:**
Neither `cpufreq_statistic_update()` nor `cpufreq_residency_update()` checks that `from` and `to` (or `state`) are less than `pmpt->perf.state_count` before indexing `pxpt->u.pt[]` and `pxpt->u.trans_pt[]`:

```c
/* xen/drivers/acpi/pmstat.c:65-67 */
    if ( likely(delta >= 0) )
        pxpt->u.pt[state].residency += delta;

/* xen/drivers/acpi/pmstat.c:87-94 */
    pxpt->u.last = from;
    pxpt->u.cur = to;
    pxpt->u.pt[to].count++;

    cpufreq_residency_update(cpu, from);

    pxpt->u.trans_pt[from * pmpt->perf.state_count + to]++;
```

1. Under the AMD `powernow` driver, `powernow_cpufreq_cpu_init()` populates `freq_table[].index` with `perf->states[i].control & 0x7` (`HW_PSTATE_MASK`). Whenever ACPI `_PSS` (or dom0) supplies fewer than 8 P-states with any non-contiguous hardware P-state control value `>= state_count` (for example `state_count = 2` or `3` with hardware P-state IDs `0, 2, 4` or `0, 7`), `to >= pmpt->perf.state_count`, causing `pxpt->u.pt[to].count++` and `pxpt->u.trans_pt[from * state_count + to]++` to increment memory past the end of the `xzalloc_array(struct pm_px_val, state_count)` and `xvzalloc_array(uint64_t, state_count, state_count)` heap allocations. On the next frequency change (`from >= state_count`) or on `PMSTAT_get_pxstat` (`pxpt->u.cur >= state_count`), `cpufreq_residency_update()` also adds `delta` out of bounds at `pxpt->u.pt[state].residency`.
2. Under `acpi-cpufreq` with `SW_ALL`/`SW_ANY` coordination, if CPU `j` in a shared `_PSD` domain has `processor_pminfo[j]->perf.state_count < processor_pminfo[firstcpu]->perf.state_count`, any transition to `next_perf_state >= processor_pminfo[j]->perf.state_count` performs the same heap out-of-bounds writes on CPU `j`'s `pt` and `trans_pt` buffers.

**Preconditions (with Qubes defaults):**
- `CONFIG_PM_STATS=y` and `CONFIG_HAS_CPUFREQ=y` (enabled in Qubes `r44` `xen/.config`).
- Legacy Px driver active (`powernow` on AMD or `acpi-cpufreq` on Intel), requiring `cpufreq=xen` on the Xen command line in Qubes `r44` (since patch `1016-cpufreq-enable-HWP-by-default.patch` sets `cpufreq_xen_cnt = 1` with `cpufreq_xen_opts[0] = CPUFREQ_hwp`).
- For trigger 1: AMD CPU running `powernow` with ACPI `_PSS` (supplied by dom0 via `XENPF_set_processor_pminfo`) containing a P-state whose `control & 0x7 >= state_count`.
- For trigger 2: `SW_ALL`/`SW_ANY` `_PSD` coordination where dom0 supplies mismatched `state_count` values across CPUs in the same `_PSD` domain.

**Decisive observation for a lab test:**
On an AMD system booted with `cpufreq=xen` (selecting `powernow`) where dom0 submits a 2-entry `_PSS` table with `states[1].control = 7`, transitioning to the second P-state invokes `cpufreq_statistic_update(cpu, 0, 7)`, writing 120 bytes past the 48-byte `pxpt->u.pt` heap buffer (`2 * 24` bytes) and 24 bytes past the 32-byte `pxpt->u.trans_pt` buffer (`4 * 8` bytes), corrupting adjacent TLSF/xvmalloc heap metadata or triggering a fault under sanitizer/heap checks.

**Duplicate search:**
- Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `xen/drivers/acpi/pmstat.c:66,89-94`, `xen/arch/x86/acpi/cpufreq/powernow.c:263`, and `xen/drivers/cpufreq/cpufreq.c:329-381` are unchanged; no bounds check exists.
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pmstat.c`.
- Tracker (`/srv/qubes-lab/tracker`): no existing issue, advisory, or finding covers `cpufreq_statistic_update` or `cpufreq_residency_update` (`XF44-0261` audited `acpi.c` and did not cover `pmstat.c` or `powernow.c:263`).

**Other tree (`r43`):**
Affected identically in `xen/drivers/cpufreq/utility.c` (`cpufreq_residency_update` at `:44-61`, `cpufreq_statistic_update` at `:63-87`) with `xen/arch/x86/acpi/cpufreq/powernow.c:263` and `xen/drivers/cpufreq/cpufreq.c`. (Additionally, `r43`'s `cpufreq_statistic_init()` at `utility.c:117` computed `xzalloc_array(uint64_t, count * count)` in 32-bit arithmetic, which `r44` fixed via `xvzalloc_array(uint64_t, count, count)`.)

**Variants checked (`xenidx.py`):**
- `similar r44:xen/drivers/acpi/pmstat.c:cpufreq_statistic_update`: checked `cpufreq_statistic_reset` (`pmstat.c:187`, bounds loop by `pmpt->perf.state_count`), `cpufreq_residency_update` (`pmstat.c:53`, shares the unchecked `pt[state]` write above), `update_idle_stats` / `update_last_cx_stat` (`arch/x86/acpi/cpu_idle.c`, use fixed `struct acpi_processor_cx *` pointers rather than integer indices).
- `query "array index out of bounds without checking state_count"`: no other `pmstat.c` / `pm-op.c` callers index `pt[]` or `trans_pt[]` with unchecked external indices (`do_get_pm_info` clamps `ct = min(pmpt->perf.state_count, op->u.getpx.total)`).

**Ratings:**
- `defect: high` — Unconditional out-of-bounds heap writes to `pxpt->u.pt[]` and `pxpt->u.trans_pt[]` in Xen hypervisor memory.
- `trigger under Qubes defaults: low` — Requires dom0/firmware `_PSS` input and `cpufreq=xen` (not default HWP on Intel; AMD systems in `r44` need explicit `cpufreq=xen` due to patch `1016` keeping `cpufreq_xen_cnt = 1`), and untrusted qubes cannot supply `_PSS` tables.
- `confidence: high` — Verified `powernow.c:263` (`control & HW_PSTATE_MASK`), `cpufreq.c:329-381` (no `state_count` equality check across shared `_PSD` CPUs), `pmstat.c:127-146` (allocation sizes), and `pmstat.c:66,89-94` (unchecked writes) directly in `r44`.
