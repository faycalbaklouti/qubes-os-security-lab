# Findings for Chunk X43-0091 (Redo XF43-0091-R)

Chunk: `X43-0091` (`r43`, Xen 4.19.6-9 / `qubes-vmm-xen` `release4.3` commit `60777e871b5a`)
File: `xen/drivers/acpi/pmstat.c:1-560` (8 functions)
Class check: all 8 functions remain `D0` (dom0 only; see `CLASS.md`). No untrusted HVM/PVH qube, stub domain, or driver domain can reach any function in this chunk under Qubes OS defaults.

All four leads below are dom0-only memory-safety defects marked `code-note` (not security under the Qubes OS threat model).

---

## LEAD X43-0091R-01 | xen/drivers/acpi/pmstat.c:93 | code-note: do_get_pm_info races cpufreq_statistic_init spin_lock_init causing UAF of pxpt and ticket-lock deadlock

**Classification:** `code-note` (dom0 only, not a Qubes security issue)

**Path:**
1. Dom0 vCPU A calls `HYPERVISOR_sysctl(XEN_SYSCTL_get_pmstat)` -> `do_sysctl()` (`xen/common/sysctl.c:32`), passes `xsm_sysctl(XSM_PRIV, op)` (`sysctl.c:44`), acquires `sysctl_lock` (`sysctl.c:55`), calls `do_get_pm_info(&op->u.get_pmstat)` (`sysctl.c:171`) with `op->type = PMSTAT_get_pxstat` (or `PMSTAT_reset_pxstat`).
2. `do_get_pm_info()` checks `cpu_online(op->cpuid)` (`pmstat.c:54`) and `pmpt->perf.init & XEN_PX_INIT` (`pmstat.c:71`) without acquiring `get_cpu_maps()` (`cpu_add_remove_lock`) or synchronizing with `xenpf_lock`, then acquires `spin_lock(&per_cpu(cpufreq_statistic_lock, op->cpuid))` (`pmstat.c:93`).
3. Concurrently, Dom0 vCPU B runs either:
   - `HYPERVISOR_platform_op(XENPF_set_processor_pminfo)` (`XEN_PM_PX`) -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:217`, acquires `xenpf_lock`, not `sysctl_lock`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:460`), which sets `pxpt->init = XEN_PX_INIT` at `cpufreq.c:573` **before** calling `cpufreq_cpu_init(cpu)` (`cpufreq.c:575`) -> `cpufreq_add_cpu(cpu)` (`cpufreq.c:302`) -> `cpufreq_statistic_init(cpu)` (`xen/drivers/cpufreq/utility.c:89`); or
   - CPU hotplug online (`XENPF_cpu_online` at `platform_hypercall.c:685` or `XEN_SYSCTL_cpu_hotplug` at `xen/arch/x86/sysctl.c:155`, which drops `sysctl_lock` before CPU 0 runs `cpu_up_helper`) -> `cpu_up(cpu)` (`xen/common/cpu.c:150`), which marks `cpu` online via `__cpu_up(cpu)` (`cpu.c:169`) **before** `CPU_ONLINE` (`cpu.c:173`) invokes `cpufreq_add_cpu(cpu)` -> `cpufreq_statistic_init(cpu)`.

**Code and what goes wrong:**
In `xen/drivers/acpi/pmstat.c:90-133`:
```c
        spinlock_t *cpufreq_statistic_lock =
                   &per_cpu(cpufreq_statistic_lock, op->cpuid);

        spin_lock(cpufreq_statistic_lock);

        pxpt = per_cpu(cpufreq_statistic_data, op->cpuid);
        if ( !pxpt || !pxpt->u.pt || !pxpt->u.trans_pt )
        {
            spin_unlock(cpufreq_statistic_lock);
            return -ENODATA;
        }
        ...
        cpufreq_residency_update(op->cpuid, pxpt->u.cur);
        ...
        if ( ct > op->u.getpx.total )
            ct = op->u.getpx.total;
        else if ( copy_to_guest(op->u.getpx.trans_pt, pxpt->u.trans_pt, ct * ct) )
        ...
        if ( copy_to_guest(op->u.getpx.pt, pxpt->u.pt, ct) )
        ...
        spin_unlock(cpufreq_statistic_lock);
```
In `xen/drivers/cpufreq/utility.c:89-99`:
```c
int cpufreq_statistic_init(unsigned int cpu)
{
    ...
    spinlock_t *cpufreq_statistic_lock = &per_cpu(cpufreq_statistic_lock, cpu);

    spin_lock_init(cpufreq_statistic_lock);

    if ( !pmpt )
        return -EINVAL;

    spin_lock(cpufreq_statistic_lock);
```
Because `cpufreq_statistic_init()` unconditionally executes `spin_lock_init(cpufreq_statistic_lock)` while `do_get_pm_info()` (or `cpufreq_statistic_reset()` via `PMSTAT_reset_pxstat` at `pmstat.c:139`) can already hold that per-CPU lock:
1. `spin_lock_init()` overwrites `tickets.head_tail` with `0` while vCPU A holds the lock.
2. vCPU B acquires the reset lock (`head=0, tail=1`), allocates and publishes `per_cpu(cpufreq_statistic_data, cpu) = pxpt` (`utility.c:141`), and unlocks (`head=1, tail=1`).
3. If `cpufreq_add_cpu()` then hits its `err2:` teardown path (`cpufreq.c:333`) or a concurrent `cpu_down()` runs `cpufreq_del_cpu()` (`cpufreq.c:398`), `cpufreq_statistic_exit()` (`utility.c:153-167`) sees an unlocked spinlock (`head=1, tail=1`), acquires it immediately, and executes `xfree(pxpt->u.trans_pt); xfree(pxpt->u.pt); xfree(pxpt);` while vCPU A in `do_get_pm_info()` is still dereferencing and copying `pxpt`, `pxpt->u.trans_pt`, and `pxpt->u.pt` (`pmstat.c:102-130`) -> **use-after-free**.
4. Independently of UAF, when vCPU A later executes `spin_unlock(cpufreq_statistic_lock)` (`pmstat.c:98`, `115`, `122`, or `132`), `add_sized(&t->head, 1)` (`xen/common/spinlock.c:369`) advances `tickets.head` past `tickets.tail` (`head > tail`), permanently deadlocking every subsequent `spin_lock(cpufreq_statistic_lock)` on that CPU (including `cpufreq_statistic_update()` in `do_dbs_timer`).

**Preconditions (Qubes OS 4.3 defaults):**
- Caller must be dom0 (`is_control_domain(current->domain)`; `CONFIG_XSM` is not set in Qubes `xen/.config`).
- Requires non-HWP P-state cpufreq active (`CONFIG_ACPI=y`, `CONFIG_HAS_CPUFREQ=y` are default; Intel systems with HWP active return `-EOPNOTSUPP` at `pmstat.c:69`, whereas AMD systems using `powernow` and older Intel systems using `acpi-cpufreq` satisfy `!hwp_active()`).
- Requires concurrent `XEN_SYSCTL_get_pmstat` (`PMSTAT_get_pxstat` / `PMSTAT_reset_pxstat`) racing with `XENPF_set_processor_pminfo` (`XEN_PM_PX`) or CPU online/offline (`XENPF_cpu_online`/`XENPF_cpu_offline` or `XEN_SYSCTL_cpu_hotplug`).

**Duplicate search:**
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L` on `xen/drivers/acpi/pmstat.c`): **not fixed**. `cpufreq_statistic_init()` was consolidated into `xen/drivers/acpi/pmstat.c` by `bf0cd071db`, still calls `spin_lock_init(cpufreq_statistic_lock)` at `pmstat.c:98`, and `do_get_pm_info()` still lacks `get_cpu_maps()`.
- `r44` (`/srv/lanes/xenwave/trees/r44/xen/drivers/acpi/pmstat.c`): **same code, still present** (`pmstat.c:98` and `:225-341`).
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pmstat.c`.
- Tracker (`/srv/qubes-lab/tracker`): no matches for `do_get_pm_info` or `cpufreq_statistic_lock`.

**Variants checked:**
- `xenidx.py similar r43:xen/drivers/acpi/pmstat.c:do_get_pm_info` and `xenidx.py query` for per-CPU `spin_lock_init` / missing `get_cpu_maps`:
  - `cpufreq_statistic_reset()` (`utility.c:175`, called from `pmstat.c:139`) shares the same `cpufreq_statistic_lock` race.
  - `do_get_pm_info(PMSTAT_get_cxstat)` (`pmstat.c:54,152`) also omits `get_cpu_maps()` before `pmstat_get_cx_stat()` -> `get_hw_residencies()` -> `on_selected_cpus()` (causes IPI deadlock / debug `ASSERT` on concurrent `cpu_down`, noted below).
  - `do_pm_op()` (`pmstat.c:466`) has the sibling missing `get_cpu_maps()` UAF documented in `X43-0091R-04`.

**Ratings:**
- `defect: medium` - confirmed race breaking spinlock mutual exclusion with use-after-free of `pxpt` buffers and permanent ticket-lock deadlock, but restricted to privileged dom0 callers.
- `trigger under Qubes defaults: low` - dom0 only (trusted under Qubes threat model), requires concurrent `xenpm` P-state queries during ACPI P-state setup or CPU hotplug on a non-HWP (`acpi-cpufreq` / `powernow`) host.

---

## LEAD X43-0091R-02 | xen/drivers/acpi/pmstat.c:139 | code-note: do_get_pm_info PMSTAT_reset_pxstat triggers ZERO_BLOCK_PTR dereference or heap OOB write via 32-bit count*count overflow

**Classification:** `code-note` (dom0 only, not a Qubes security issue; `r43`-specific, fixed in `r44`)

**Path:**
1. Dom0 calls `HYPERVISOR_platform_op(XENPF_set_processor_pminfo)` (`XEN_PM_PX`, flags `XEN_PX_PCT | XEN_PX_PSS | XEN_PX_PSD | XEN_PX_PPC`) -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:532`) -> `set_px_pminfo()` (`xen/drivers/cpufreq/cpufreq.c:516-575`) with `perf->state_count >= 65536` (e.g. `65536` or `65537`; only `state_count <= 1` is rejected, and `xmalloc_array(struct xen_processor_px, 65536)` allocates ~3 MiB and succeeds).
2. `set_px_pminfo()` calls `cpufreq_cpu_init(cpu)` -> `cpufreq_add_cpu(cpu)` (`cpufreq.c:302`) -> `cpufreq_statistic_init(cpu)` (`xen/drivers/cpufreq/utility.c:109-121`).
3. Dom0 later calls `HYPERVISOR_sysctl(XEN_SYSCTL_get_pmstat)` with `op->type = PMSTAT_reset_pxstat` -> `do_sysctl()` (`xen/common/sysctl.c:171`) -> `do_get_pm_info()` (`pmstat.c:137-141`) -> `cpufreq_statistic_reset(op->cpuid)` (`utility.c:169-198`).

**Code and what goes wrong:**
In `xen/drivers/acpi/pmstat.c:137-141`:
```c
    case PMSTAT_reset_pxstat:
    {
        cpufreq_statistic_reset(op->cpuid);
        break;
    }
```
In `xen/drivers/cpufreq/utility.c:109-123` (`r43`):
```c
    count = pmpt->perf.state_count;
    ...
    pxpt->u.trans_pt = xzalloc_array(uint64_t, count * count);
    if (!pxpt->u.trans_pt) {
        xfree(pxpt);
        spin_unlock(cpufreq_statistic_lock);
        return -ENOMEM;
    }
```
And in `xen/drivers/cpufreq/utility.c:178-193` (`r43`):
```c
    pxpt = per_cpu(cpufreq_statistic_data, cpu);
    if ( !pmpt || !pxpt || !pxpt->u.pt || !pxpt->u.trans_pt ) {
        spin_unlock(cpufreq_statistic_lock);
        return;
    }

    count = pmpt->perf.state_count;

    for (i=0; i < count; i++) {
        pxpt->u.pt[i].residency = 0;
        pxpt->u.pt[i].count = 0;

        for (j=0; j < count; j++)
            *(pxpt->u.trans_pt + i*count + j) = 0;
    }
```
Because `count` is `uint32_t`, `count * count` overflows 32-bit unsigned arithmetic when `state_count >= 65536`:
- For `count = 65536` (`0x10000`), `count * count == 0`, so `xzalloc_array(uint64_t, 0)` returns `ZERO_BLOCK_PTR` (`0x10`, non-NULL). `cpufreq_statistic_reset()` passes `!pxpt->u.trans_pt` and writes zeroes starting at address `0x10` (hypervisor page fault crash).
- For `count = 65537` (`0x10001`), `count * count` wraps to `131073` (~1 MiB allocated), and `cpufreq_statistic_reset()` writes `count * count` (`4,295,098,369` `uint64_t`s, ~32 GiB) past the 1 MiB heap allocation -> massive heap buffer overflow.
(Note: in `do_get_pm_info(PMSTAT_get_pxstat)` at `pmstat.c:110-125`, `op->u.getpx.total` is `uint8_t`, so `ct > op->u.getpx.total` is always true when `state_count >= 256`, which skips copying `trans_pt` and prevents an OOB read in `PMSTAT_get_pxstat` itself.)

**Preconditions (Qubes OS 4.3 defaults):**
- Caller must be dom0 (`is_control_domain(current->domain)`).
- Requires non-HWP P-state cpufreq (`!hwp_active()`) and dom0 supplying `perf->state_count >= 65536` via `XENPF_set_processor_pminfo` (real ACPI `_PSS` tables have far fewer P-states, so only a malformed or deliberately crafted dom0 platform_op supplies `state_count >= 65536`).

**Duplicate search:**
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **already fixed** by commit `09c316130b` ("xvmalloc: extend to cover 2-dimensional arrays", Jul 2025), which switched `cpufreq_statistic_init()` to `xvzalloc_array(uint64_t, count, count)` with overflow-saturating `DIM_MUL2`. Not backported to `r43` (Xen 4.19.6-9).
- `r44` (`/srv/lanes/xenwave/trees/r44/xen/drivers/acpi/pmstat.c:118`): **fixed** (`xvzalloc_array(uint64_t, count, count)`).
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pmstat.c`.
- Tracker (`/srv/qubes-lab/tracker`): no matches.

**Variants checked:**
- Commit `09c316130b` audited and fixed the three sibling 2D allocations in `mctelem.c`, `domctl.c`, and `memory.c`.
- In `r43`, `cpufreq_statistic_update()` (`utility.c:84`) also writes `*(pxpt->u.trans_pt + from * pmpt->perf.state_count + to)` on the same under-allocated `trans_pt` buffer.

**Ratings:**
- `defect: medium` - deterministic wild write to `ZERO_BLOCK_PTR` or heap buffer overflow in `r43` (already fixed upstream in `09c316130b`), but dom0 only.
- `trigger under Qubes defaults: low` - dom0 only, and requires dom0 to pass an unrealistic `state_count >= 65536` via `XENPF_set_processor_pminfo` on a non-HWP host.

---

## LEAD X43-0091R-03 | xen/drivers/acpi/pmstat.c:230 | code-note: get_cpufreq_para overflows affected_cpus heap buffer when a sibling CPU joins policy->cpus concurrently

**Classification:** `code-note` (dom0 only, not a Qubes security issue)

**Path:**
1. Dom0 vCPU A calls `HYPERVISOR_sysctl(XEN_SYSCTL_pm_op)` with `op->cmd = GET_CPUFREQ_PARA` -> `do_sysctl()` (`xen/common/sysctl.c:175`, holds `sysctl_lock`) -> `do_pm_op()` (`pmstat.c:428`, checks `cpu_online(op->cpuid)` at `:466` without `get_cpu_maps()`) -> `get_cpufreq_para()` (`pmstat.c:196`).
2. Concurrently, Dom0 vCPU B brings a sibling CPU in the same `SW_ALL` / `SW_ANY` frequency domain online via `XENPF_cpu_online` (`xen/arch/x86/platform_hypercall.c:685`, under `xenpf_lock`) or `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:155`, drops `sysctl_lock` before CPU 0 runs `cpu_up_helper`) -> `cpu_up()` -> `CPU_ONLINE` -> `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:289-299`), which shares the existing `struct cpufreq_policy` and executes `cpumask_set_cpu(cpu, policy->cpus);` (`cpufreq.c:299`) without holding `sysctl_lock`.

**Code and what goes wrong:**
In `xen/drivers/acpi/pmstat.c:218-236`:
```c
    if ( (op->u.get_para.cpu_num  != cpumask_weight(policy->cpus)) ||
         (op->u.get_para.freq_num != pmpt->perf.state_count)    ||
         (op->u.get_para.gov_num  != gov_num) )
    {
        op->u.get_para.cpu_num =  cpumask_weight(policy->cpus);
        op->u.get_para.freq_num = pmpt->perf.state_count;
        op->u.get_para.gov_num  = gov_num;
        return -EAGAIN;
    }

    if ( !(affected_cpus = xzalloc_array(uint32_t, op->u.get_para.cpu_num)) )
        return -ENOMEM;
    for_each_cpu(cpu, policy->cpus)
        affected_cpus[j++] = cpu;
    ret = copy_to_guest(op->u.get_para.affected_cpus,
                       affected_cpus, op->u.get_para.cpu_num);
```
`get_cpufreq_para()` validates `op->u.get_para.cpu_num == cpumask_weight(policy->cpus)` at line 218 and allocates `affected_cpus` with exactly `op->u.get_para.cpu_num` elements at line 228. Because neither `get_cpu_maps()` nor any policy lock is held, `cpufreq_add_cpu()` can concurrently set additional CPU bits in `policy->cpus` (`cpufreq.c:299`) between lines 218 and 230. The loop at lines 230-231 has no `j < op->u.get_para.cpu_num` bound check and writes past the end of `affected_cpus` -> **heap buffer overflow**.

**Preconditions (Qubes OS 4.3 defaults):**
- Caller must be dom0 (`is_control_domain(current->domain)`).
- Requires a frequency domain sharing a `cpufreq_policy` across multiple CPUs (`shared_type` `CPUFREQ_SHARED_TYPE_ALL` or `CPUFREQ_SHARED_TYPE_ANY`, i.e., `!hw_all` in `cpufreq_add_cpu()`), and concurrent CPU hotplug online (`cpu_up()`) during `GET_CPUFREQ_PARA`.

**Duplicate search:**
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L` on `xen/drivers/acpi/pm-op.c:90-145`): **not fixed**. Commit `a6bb5f1456` merged `affected_cpus` and `scaling_available_frequencies` into `data = xzalloc_array(uint32_t, max(cpu_num, freq_num))`, so whenever `cpu_num >= freq_num` (e.g. `XEN_CPPC_INIT` where `freq_num == 0`, or large shared domains), `for_each_cpu(cpu, policy->cpus) data[i++] = cpu;` (`pm-op.c:127-128`) still overflows `data` without any bound check or `get_cpu_maps()`.
- `r44` (`/srv/lanes/xenwave/trees/r44/xen/drivers/acpi/pm-op.c:112-128`): **still present** under the same condition (`cpu_num >= freq_num`).
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pmstat.c`.
- Tracker (`/srv/qubes-lab/tracker`): no matches for `get_cpufreq_para`.

**Variants checked:**
- `xenidx.py similar r43:xen/drivers/acpi/pmstat.c:get_cpufreq_para`: checked `set_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_cppc`, `get_hwp_para`, `get_cur_freq_on_cpu`. None of those allocate based on `cpumask_weight(policy->cpus)`, but all share the `policy` UAF documented in `X43-0091R-04`.

**Ratings:**
- `defect: medium` - clear unchecked heap buffer write in `get_cpufreq_para()` (still unfixed upstream), but dom0 only.
- `trigger under Qubes defaults: low` - dom0 only, and requires concurrent `xenpm get-cpufreq-para` during CPU online on a `SW_ALL`/`SW_ANY` frequency-sharing system.

---

## LEAD X43-0091R-04 | xen/drivers/acpi/pmstat.c:466 | code-note: do_pm_op and its cpufreq helpers lack get_cpu_maps causing UAF of policy and driver data on concurrent cpu_down

**Classification:** `code-note` (dom0 only, not a Qubes security issue)

**Path:**
1. Dom0 vCPU A calls `HYPERVISOR_sysctl(XEN_SYSCTL_pm_op)` -> `do_sysctl()` (`xen/common/sysctl.c:175`, holds `sysctl_lock`) -> `do_pm_op()` (`pmstat.c:428`), which checks `op->cpuid >= nr_cpu_ids || !cpu_online(op->cpuid)` (`pmstat.c:466`) without calling `get_cpu_maps()`, and dispatches to:
   - `get_cpufreq_para()` (`pmstat.c:209, 484`),
   - `set_cpufreq_gov()` (`pmstat.c:318, 490`),
   - `set_cpufreq_para()` (`pmstat.c:336, 496`),
   - `set_cpufreq_cppc()` (`pmstat.c:417, 501`),
   - `cpufreq_driver_getavg()` (`pmstat.c:506` -> `utility.c:379`), or
   - `cpufreq_update_turbo()` (`pmstat.c:512, 518` -> `utility.c:390`).
2. Concurrently, Dom0 vCPU B offlines `op->cpuid` via `XENPF_cpu_offline` (`xen/arch/x86/platform_hypercall.c:712`, under `xenpf_lock`) or `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:155`, releases `sysctl_lock` immediately before CPU 0 runs `cpu_down_helper`) -> `cpu_down(cpu)` (`xen/common/cpu.c:109`) -> `CPU_DOWN_PREPARE` (`cpu.c:124`) -> `cpufreq_del_cpu(cpu)` (`xen/drivers/cpufreq/cpufreq.c:354-415`).

**Code and what goes wrong:**
In `xen/drivers/acpi/pmstat.c:466-468`:
```c
    if ( op->cpuid >= nr_cpu_ids || !cpu_online(op->cpuid) )
        return -EINVAL;
    pmpt = processor_pminfo[op->cpuid];
```
And in `xen/drivers/cpufreq/cpufreq.c:398-407`:
```c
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
Where `cpufreq_driver.exit(policy)` also frees driver private data:
- `hwp_cpufreq_cpu_exit()` (`xen/arch/x86/acpi/cpufreq/hwp.c:468`): `per_cpu(hwp_drv_data, policy->cpu) = NULL; xfree(data);`
- `acpi_cpufreq_cpu_exit()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:609-611`): `xfree(data->freq_table); xfree(data);`
- `powernow_cpufreq_cpu_exit()` (`xen/arch/x86/acpi/cpufreq/powernow.c:314-315`): `xfree(data->freq_table); xfree(data);`

Because `do_pm_op()` does not acquire `get_cpu_maps()` (unlike `XENPF_get_cpuinfo`, `XENPF_get_cpu_version`, and `XENPF_get_ucode_revision` in `platform_hypercall.c:572,604,636`), and no lock protects `per_cpu(cpufreq_cpu_policy, cpu)` or driver data against `cpufreq_del_cpu()`, vCPU A holds a raw `struct cpufreq_policy *` pointer across `cpufreq_del_cpu()`'s `xfree(policy)`, `free_cpumask_var(policy->cpus)`, and `cpufreq_driver.exit(policy)`. This causes **use-after-free** reads, writes, and indirect function calls (`policy->governor->governor()` via `__cpufreq_set_policy()` in `set_cpufreq_gov`/`set_cpufreq_para`; `policy->cpus`/`policy->cur`/`hwp_drv_data` in `get_cpufreq_para`; `policy` and `hwp_drv_data` writes in `set_cpufreq_cppc` -> `set_hwp_para()`; `policy->turbo` and `per_cpu(hwp_drv_data, cpu)->ret` in `cpufreq_update_turbo()`). For `HW_ALL` / HWP CPUs, each CPU has its own single-CPU `policy`, so offlining `op->cpuid` always empties `policy->cpus` and frees `policy` and driver data immediately.

**Preconditions (Qubes OS 4.3 defaults):**
- Caller must be dom0 (`is_control_domain(current->domain)`).
- Applies on both default Intel HWP systems (`set_cpufreq_cppc`, `get_cpufreq_para`, `cpufreq_update_turbo`, `cpufreq_driver_getavg`) and non-HWP Intel/AMD systems (`acpi-cpufreq` / `powernow`).
- Requires concurrent CPU offline (`XENPF_cpu_offline` / `XEN_SYSCTL_cpu_hotplug`) with `XEN_SYSCTL_pm_op`.

**Duplicate search:**
- Newest upstream (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, `git log -L` on `xen/drivers/acpi/pm-op.c:310-425`): **not fixed**. `do_pm_op()` and its helpers in `xen/drivers/acpi/pm-op.c` still omit `get_cpu_maps()` and any lock around `cpufreq_cpu_policy`.
- `r44` (`/srv/lanes/xenwave/trees/r44/xen/drivers/acpi/pm-op.c:369-425`): **still present**.
- `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/pmstat.c`.
- Tracker (`/srv/qubes-lab/tracker`): no matches for `do_pm_op`, `set_cpufreq_gov`, `set_cpufreq_para`, or `set_cpufreq_cppc`.

**Variants checked:**
- `xenidx.py similar` / `query` checked all callers of `per_cpu(cpufreq_cpu_policy, ...)` in `pmstat.c`, `utility.c`, and `hwp.c`: `get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `set_cpufreq_cppc`, `cpufreq_driver_getavg`, `cpufreq_update_turbo`, `get_cur_freq_on_cpu`, and `get_hwp_para` are all exposed via `do_pm_op()`'s missing `get_cpu_maps()`.

**Ratings:**
- `defect: medium` - straightforward use-after-free of `struct cpufreq_policy`, `policy->cpus`, and driver private data (including writes and indirect calls through `policy->governor`), still unfixed upstream, but dom0 only.
- `trigger under Qubes defaults: low` - dom0 only (trusted under Qubes threat model), requires racing `xenpm` against physical CPU offline (`xenpm` / `xl vcpu` does not offline pCPUs in normal operation; requires `xen-hptool cpu-offline` or equivalent).

---

## Additional non-memory-safety / out-of-chunk notes (not leads)

- **IPI deadlock on concurrent `cpu_down()` (missing `get_cpu_maps()`):** Both `do_get_pm_info()` (`pmstat.c:54,152` -> `pmstat_get_cx_stat` -> `get_hw_residencies` -> `on_selected_cpus(cpumask_of(cpu), ..., wait=1)`) and `do_pm_op()` (`pmstat.c:466` -> `get_cur_freq_on_cpu`, `hwp_cpufreq_target`, `hwp_cpufreq_update`, `get_measured_perf`, `acpi_cpufreq_target`, `powernow_cpufreq_target`) call `on_selected_cpus()` without holding `get_cpu_maps()`. If `op->cpuid` goes offline in the window, `on_selected_cpus()` (`xen/common/smp.c:54,69-70`) hits `ASSERT(cpumask_subset(selected, &cpu_online_map))` in debug builds or spins forever holding global `call_lock` and `sysctl_lock` in release builds. The same pattern appears in `arch_acpi_set_pdc_bits()` (`xen/arch/x86/acpi/lib.c:117,140`, called from `acpi_set_pdc_bits()` at `pmstat.c:554`).
- **Latent underflow in `read_scaling_available_governors()` (`pmstat.c:191`):** `scaling_available_governors[i - 1] = '\0'` would write at offset `0xffffffffU` if `cpufreq_governor_list` were ever empty (`i == 0`), and line 186 passes hardcoded `CPUFREQ_NAME_LEN` instead of `size - i` with a post-write `if (i > size)` check. Unreachable in `r43` because `get_cpufreq_para()` only calls it on non-HWP drivers where 4 boot-time governors are always registered and allocates `gov_num * CPUFREQ_NAME_LEN` bytes.
- **Out-of-chunk AMD PowerNow OOB index (`xen/arch/x86/acpi/cpufreq/powernow.c:274`):** `powernow_cpufreq_cpu_init()` stores `perf->states[i].control & HW_PSTATE_MASK` (0..7) into `freq_table[...].index` without checking `< perf->state_count`. On an AMD system where dom0 supplies `state_count < 8` with a higher P-state control value, `cpufreq_statistic_update()` (`utility.c:78,84`) and subsequently `do_get_pm_info(PMSTAT_get_pxstat)` -> `cpufreq_residency_update(op->cpuid, pxpt->u.cur)` (`pmstat.c:104` -> `utility.c:57`) index `pxpt->u.pt[]` / `pxpt->u.trans_pt[]` out of bounds. Root cause is outside this chunk (`powernow.c:274`).
- **Silent truncation / unsigned wrap in `do_get_pm_info()` (`pmstat.c:82,102`):** `op->u.getpx.total = pmpt->perf.state_count` truncates `uint32_t` to `uint8_t`, and `pxpt->u.usable = pmpt->perf.state_count - pmpt->perf.platform_limit` wraps unsigned if `set_px_pminfo()` stored `platform_limit > state_count` (`cpufreq.c:560` stores before `cpufreq_limit_change()` validates). Neither causes memory unsafety.
