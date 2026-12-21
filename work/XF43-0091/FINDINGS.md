# Findings for Chunk X43-0091 (`xen/drivers/acpi/pmstat.c:1-560`, tree `r43`)

All 8 functions in `xen/drivers/acpi/pmstat.c` remain in class `D0` (dom0 only; gated by `xsm_sysctl(XSM_PRIV)` or `xsm_platform_op(XSM_PRIV)`). No untrusted guest, PV stub domain, or PCI-passthrough driver domain can reach this file under Qubes OS defaults, so there are **0 security leads**.

Two clear dom0-only memory-safety defects were found and are reported below as `code-note` leads.

---

## LEAD X43-0091-01 | xen/drivers/acpi/pmstat.c:467 | code-note (dom0 only): missing CPU hotplug and cpufreq locking in do_pm_op allows policy UAF and NULL governor dereference

- **Classification:** `code-note` (not a security issue under the Qubes OS threat model; requires `XSM_PRIV` / dom0).
- **Affected functions in chunk:** `do_pm_op` (`428-529`), `get_cpufreq_para` (`196-312`), `set_cpufreq_gov` (`314-329`), `set_cpufreq_para` (`331-413`), `set_cpufreq_cppc` (`415-426`).

### Call Path
1. Dom0 vCPU A triggers `XEN_SYSCTL_pm_op` -> `do_sysctl()` (`xen/common/sysctl.c:32`, checks `xsm_sysctl(XSM_PRIV, op)` at line 45, takes `sysctl_lock` at line 54) -> `do_pm_op()` (`xen/drivers/acpi/pmstat.c:428`).
2. `do_pm_op()` checks `if ( op->cpuid >= nr_cpu_ids || !cpu_online(op->cpuid) )` (`pmstat.c:467`) without acquiring `get_cpu_maps()` (`cpu_add_remove_lock`) or any cpufreq lock, then dispatches to:
   - `get_cpufreq_para()` (`pmstat.c:484` -> `pmstat.c:209`),
   - `set_cpufreq_gov()` (`pmstat.c:490` -> `pmstat.c:318`),
   - `set_cpufreq_para()` (`pmstat.c:496` -> `pmstat.c:336`),
   - `set_cpufreq_cppc()` (`pmstat.c:501` -> `pmstat.c:417`),
   - `cpufreq_driver_getavg()` (`pmstat.c:506` -> `xen/drivers/cpufreq/utility.c:380`),
   - `cpufreq_update_turbo()` (`pmstat.c:512,518` -> `xen/drivers/cpufreq/utility.c:400`).
3. Concurrently, dom0 vCPU B triggers CPU offline/online or core parking via:
   - `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:116-160`),
   - `XENPF_cpu_offline` / `XENPF_cpu_online` (`xen/arch/x86/platform_hypercall.c:670-715`), or
   - `XENPF_core_parking` (`xen/arch/x86/platform_hypercall.c:729-744`).
   All of these call `continue_hypercall_on_cpu(0, cpu_down_helper / cpu_up_helper / smt_up_down_helper / core_parking_helper, ...)` (`xen/common/domain.c:2172-2213`), which schedules a tasklet on CPU 0 and returns immediately, releasing `sysctl_lock` (`xen/common/sysctl.c:483`) or `xenpf_lock`.
4. The CPU 0 tasklet runs `cpu_down(cpu)` (`xen/common/cpu.c:109-148`) or `cpu_up(cpu)` (`xen/common/cpu.c:150-185`) under `cpu_hotplug_begin()` (`write_lock(&cpu_add_remove_lock)`), without holding `sysctl_lock`.
   - On `cpu_down(cpu)`, `cpu_notifier_call_chain(cpu, CPU_DOWN_PREPARE, ...)` (`xen/common/cpu.c:124`) runs **before** `stop_machine_run(take_cpu_down, ...)` (line 130), while `cpu_online(cpu)` is still true, invoking `cpu_callback()` -> `cpufreq_del_cpu(cpu)` (`xen/drivers/cpufreq/cpufreq.c:354-420`).
   - Independently of CPU hotplug, dom0 `XENPF_set_processor_pminfo` (`xen/arch/x86/platform_hypercall.c:532`, holding `xenpf_lock`, not `sysctl_lock`) calls `set_px_pminfo()` -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu(cpu)` (`xen/drivers/cpufreq/cpufreq.c:193-352`).

### Code Defect
In `xen/drivers/acpi/pmstat.c:467-468`:
```c
    if ( op->cpuid >= nr_cpu_ids || !cpu_online(op->cpuid) )
        return -EINVAL;
    pmpt = processor_pminfo[op->cpuid];
```
And in each sub-handler (`pmstat.c:209, 318, 336, 417`):
```c
    policy = per_cpu(cpufreq_cpu_policy, op->cpuid);
```
No lock protects `per_cpu(cpufreq_cpu_policy, op->cpuid)`, `policy->cpus`, `policy->governor`, or per-CPU driver private data (`cpufreq_drv_data[cpu]`, `per_cpu(hwp_drv_data, cpu)`). Across all of `xen/drivers/cpufreq/`, `xen/arch/x86/acpi/cpufreq/`, and `xen/drivers/acpi/pmstat.c`, the only lock is `cpufreq_statistic_lock` (which protects only `cpufreq_statistic_data`).

In `xen/drivers/cpufreq/cpufreq.c:399-407` (`cpufreq_del_cpu`):
```c
    per_cpu(cpufreq_cpu_policy, cpu) = NULL;
    cpumask_clear_cpu(cpu, policy->cpus);
    cpumask_clear_cpu(cpu, cpufreq_dom->map);

    if (cpumask_empty(policy->cpus)) {
        alternative_call(cpufreq_driver.exit, policy);
        free_cpumask_var(policy->cpus);
        xfree(policy);
    }
```
Because `CONFIG_NR_CPUS=256` (`> 2 * BITS_PER_LONG`), `cpumask_var_t` is a heap pointer (`xen/include/xen/cpumask.h:312`) freed by `free_cpumask_var(policy->cpus)`. When `cpufreq_del_cpu()` runs on `op->cpuid` while `do_pm_op()`'s callees hold `policy` (which on `HW_ALL` / HWP systems has a single CPU in `policy->cpus`, so `cpumask_empty(policy->cpus)` is immediately true):
- `get_cpufreq_para()` continues dereferencing freed `policy`, freed `policy->cpus`, and freed `hwp_drv_data` / `cpufreq_drv_data[cpu]` across multiple `xzalloc_array()` and `copy_to_guest()` calls (`pmstat.c:218-308`).
- `set_cpufreq_gov()` calls `memcpy(&new_policy, old_policy, ...)` and `__cpufreq_set_policy(old_policy, &new_policy)` (`pmstat.c:322,328`), reading/writing freed `old_policy` and calling driver/governor callbacks on freed state.
- `set_cpufreq_para()` dereferences freed `policy` and passes it to `__cpufreq_set_policy()` (`pmstat.c:349-403`).
- `set_cpufreq_cppc()` passes freed `policy` to `set_hwp_para()` (`pmstat.c:425`), which dereferences freed `policy->cpu` and freed `hwp_drv_data` (`xen/arch/x86/acpi/cpufreq/hwp.c:552-644`).

Additionally, during `cpufreq_add_cpu()` (`xen/drivers/cpufreq/cpufreq.c:279-343`), `per_cpu(cpufreq_cpu_policy, cpu)` is published at line 279, `cpufreq_driver.init(policy)` initializes `policy->governor` at line 281, and line 309 temporarily clears `policy->governor = NULL;` before `__cpufreq_set_policy()` (line 313) — and on failure (`err1`/`err2`) lines 339-343 free `policy->cpus` and `policy`. A concurrent `get_cpufreq_para()` (`pmstat.c:290`: `policy->governor->name[0]`) or `set_cpufreq_para()` (`pmstat.c:372,385,398`: `policy->governor->name`) that passed `if ( !policy || !policy->governor )` can dereference a NULL `policy->governor` (or freed `policy` on `cpufreq_add_cpu` error).

### Preconditions (Qubes OS 4.3 Defaults)
- **Domain type:** dom0 only (`CONFIG_XSM` is not set in `r43` `xen/.config`; `xsm_sysctl(XSM_PRIV, op)` restricts `do_sysctl` to `is_control_domain(current->domain)`).
- **Config options (all enabled by default in Qubes 4.3 `r43` `xen/.config`):** `CONFIG_ACPI=y`, `CONFIG_HAS_CPUFREQ=y`, `CONFIG_NR_CPUS=256`, `cpufreq_controller = FREQCTL_xen` (default; Qubes also defaults to Intel HWP where available, which uses per-CPU `HW_ALL` policies).
- **Runtime condition:** Dom0 concurrently executes a `XEN_SYSCTL_pm_op` hypercall (e.g., `xenpm`) targeting a non-boot CPU (`cpuid > 0`) while offlining/onlining that CPU (`xen-hptool cpu-offline`, `XEN_SYSCTL_cpu_hotplug`, `XENPF_cpu_offline`, `XENPF_core_parking`) or uploading P-state info (`XENPF_set_processor_pminfo`).

### Duplicate Search and Upstream Status
- **`xsa-history.tsv`:** No XSAs listed for `xen/drivers/acpi/pmstat.c`, `xen/drivers/acpi/pm-op.c`, or `xen/drivers/cpufreq/*.c` (`-`).
- **`r44` (`xen/drivers/acpi/pm-op.c`):** Same code moved out of `pmstat.c` into `pm-op.c`; still lacks `get_cpu_maps()` and cpufreq locking in `do_pm_op` (`pm-op.c:332-426`) and all sub-handlers.
- **Newest upstream Xen (`119f9b8f47`, `xen/drivers/acpi/pm-op.c`):** Still unfixed. `git log -L 331,425:xen/drivers/acpi/pm-op.c` and `git grep get_cpu_maps xen/drivers/acpi/ xen/drivers/cpufreq/` confirm no hotplug or policy locking was added.
- **Tracker (`/srv/qubes-lab/tracker`):** No prior lead covers missing hotplug/cpufreq locking in `do_pm_op` / `pmstat.c` / `pm-op.c`.

### Variants Checked
- `xenidx.py similar r43:xen/drivers/acpi/pmstat.c:do_pm_op` and `get_cpufreq_para`: all sibling cpufreq sub-handlers in `pmstat.c` (`get_cpufreq_para`, `set_cpufreq_gov`, `set_cpufreq_para`, `set_cpufreq_cppc`) and `do_pm_op`'s direct callees (`cpufreq_driver_getavg`, `cpufreq_update_turbo` in `utility.c`) share the same unlocked `per_cpu(cpufreq_cpu_policy, cpu)` access.
- `xenidx.py query --tree r43 "sysctl or platform_op reads per_cpu pointer freed during CPU offline without get_cpu_maps"`: confirmed `platform_hypercall.c:574,607,643` uses `get_cpu_maps()` / `put_cpu_maps()`, whereas `pmstat.c` / `do_pm_op` does not. Also noted out-of-chunk `utility.c:96` (`cpufreq_statistic_init` calling `spin_lock_init(cpufreq_statistic_lock)` unlocked on `CPU_ONLINE`, which can race with `do_get_pm_info` acquiring `cpufreq_statistic_lock` without `get_cpu_maps()`).

### Ratings
- `defect: medium` — Clear hypervisor heap use-after-free and NULL pointer dereference in Xen, but strictly dom0-only (`XSM_PRIV`) and requires concurrent CPU hotplug/pminfo upload with `XEN_SYSCTL_pm_op`.
- `trigger under Qubes defaults: low` — Requires privileged dom0 to concurrently run `xenpm` (`XEN_SYSCTL_pm_op`) and CPU hotplug/core-parking on the same CPU; normal Qubes operation does not continuously hot-unplug CPUs alongside `xenpm`, and untrusted qubes cannot trigger either hypercall.

---

## LEAD X43-0091-02 | xen/drivers/acpi/pmstat.c:229 | code-note (dom0 only): unbounded affected_cpus write in get_cpufreq_para causes heap buffer overflow on concurrent CPU addition

- **Classification:** `code-note` (not a security issue under the Qubes OS threat model; requires `XSM_PRIV` / dom0).
- **Affected function in chunk:** `get_cpufreq_para` (`196-312`).

### Call Path
1. Dom0 vCPU A calls `XEN_SYSCTL_pm_op` with `cmd = GET_CPUFREQ_PARA` -> `do_sysctl()` (`xen/common/sysctl.c:32,45,175`, `xsm_sysctl(XSM_PRIV, op)`) -> `do_pm_op()` (`xen/drivers/acpi/pmstat.c:428,484`) -> `get_cpufreq_para()` (`xen/drivers/acpi/pmstat.c:196`).
2. Concurrently, dom0 vCPU B adds another CPU to the same `SW_ALL` / `SW_ANY` `_PSD` frequency-coordination domain via either:
   - `XENPF_set_processor_pminfo` (`xen/arch/x86/platform_hypercall.c:532`, holds `xenpf_lock`, not `sysctl_lock` or `cpu_add_remove_lock`) -> `set_px_pminfo()` -> `cpufreq_cpu_init()` -> `cpufreq_add_cpu(other_cpu)` (`xen/drivers/cpufreq/cpufreq.c:193`), or
   - CPU online (`XEN_SYSCTL_cpu_hotplug` / `XENPF_cpu_online` tasklet -> `cpu_up()` -> `CPU_ONLINE` -> `cpufreq_add_cpu(other_cpu)`).
3. In `cpufreq_add_cpu()`, for a non-`HW_ALL` domain that already exists (`!hw_all && domexist`), line 292 reuses the existing `policy` pointer and line 299 executes `cpumask_set_cpu(cpu, policy->cpus);`, growing the number of set bits in `policy->cpus` while `policy` remains alive.

### Code Defect
In `xen/drivers/acpi/pmstat.c:218-234`:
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
`get_cpufreq_para()` checks `op->u.get_para.cpu_num == cpumask_weight(policy->cpus)` at line 218, allocates `affected_cpus` for `op->u.get_para.cpu_num` `uint32_t` elements at line 227, and then copies every bit of `policy->cpus` into `affected_cpus[j++]` at lines 229-230 with **no `j < op->u.get_para.cpu_num` check** and **no lock preventing `cpufreq_add_cpu()` from setting additional bits in `policy->cpus`**.

Because `XENPF_set_processor_pminfo` does not even acquire `cpu_add_remove_lock`, adding only `get_cpu_maps()` to `do_pm_op()` would not close the `XENPF_set_processor_pminfo` path by itself. Whenever `policy->cpus` gains one or more CPUs between line 218 and line 229, `affected_cpus[j++] = cpu` writes 4-byte CPU IDs past the end of the `affected_cpus` heap buffer.

### Preconditions (Qubes OS 4.3 Defaults)
- **Domain type:** dom0 only (`CONFIG_XSM` off; `xsm_sysctl(XSM_PRIV, op)` restricts `do_sysctl` to dom0).
- **Config options (Qubes 4.3 `r43` `xen/.config`):** `CONFIG_ACPI=y`, `CONFIG_HAS_CPUFREQ=y`, `cpufreq_controller = FREQCTL_xen` (default).
- **Hardware/coordination precondition:** A system using `SW_ALL` or `SW_ANY` ACPI `_PSD` coordination (`perf->shared_type != CPUFREQ_SHARED_TYPE_HW`, i.e., non-HWP systems where multiple CPUs share one `struct cpufreq_policy`), with dom0 concurrently querying `GET_CPUFREQ_PARA` while adding another CPU to the same `_PSD` domain via `XENPF_set_processor_pminfo` or CPU online.

### Duplicate Search and Upstream Status
- **`xsa-history.tsv`:** No XSAs listed for `xen/drivers/acpi/pmstat.c` or `xen/drivers/acpi/pm-op.c` (`-`).
- **`r44` (`xen/drivers/acpi/pm-op.c:117-134`):** Same unbounded loop persists (`data = xzalloc_array(uint32_t, max(op->u.get_para.cpu_num, op->u.get_para.freq_num)); for_each_cpu(cpu, policy->cpus) data[i++] = cpu;`); overflows whenever `cpumask_weight(policy->cpus)` grows beyond `max(cpu_num, freq_num)`.
- **Newest upstream Xen (`119f9b8f47`, `xen/drivers/acpi/pm-op.c:126-133`):** Still unfixed (verified via `git log -L 93,144:xen/drivers/acpi/pm-op.c`).
- **Tracker (`/srv/qubes-lab/tracker`):** No prior lead covers this `affected_cpus` heap overflow.

### Variants Checked
- `xenidx.py similar r43:xen/drivers/acpi/pmstat.c:get_cpufreq_para`: checked `scaling_available_frequencies` loop (`pmstat.c:240-242`, safe because `pmpt->perf.state_count` is write-once under `XEN_PX_PSS && !pxpt->states` at `cpufreq.c:513`) and `read_scaling_available_governors` (`pmstat.c:175-194`, safe in `r43` because `cpufreq_governor_list` is populated only during `__initcall` and never modified at runtime).

### Ratings
- `defect: medium` — Clear Xen heap out-of-bounds write (TOCTOU buffer overflow), but strictly dom0-only (`XSM_PRIV`) and requires a race on a `SW_ALL`/`SW_ANY` shared-policy system.
- `trigger under Qubes defaults: low` — Requires dom0 to issue `GET_CPUFREQ_PARA` concurrently with CPU bring-up or `XENPF_set_processor_pminfo` on a non-`HW_ALL` (`SW_ALL`/`SW_ANY`) system; modern Intel systems default to HWP (`HW_ALL`), and untrusted guests cannot reach `do_sysctl` or `do_platform_op`.

---

## Other Bug-Class Review Notes (Non-Lead)

- **`read_scaling_available_governors()` (`pmstat.c:175-194`):** Uses `scnprintf(&scaling_available_governors[i], CPUFREQ_NAME_LEN, "%s ", t->name)` instead of passing remaining capacity `size - i`, checks `if ( i > size )` only after writing, and unconditionally executes `scaling_available_governors[i-1] = '\0'` (which would underflow unsigned `i - 1` to `0xffffffff` if `cpufreq_governor_list` were ever empty). Verified not triggerable in `r43`: the function is `static` with a single caller (`get_cpufreq_para` on the non-HWP path) passing `size = gov_num * CPUFREQ_NAME_LEN`, and the 4 standard governors (`ondemand`, `userspace`, `performance`, `powersave`, all `<= 11` chars) register unconditionally at `__initcall` and are never unregistered (`gov_num == 4`, `i == 41 <= 64`).
- **`do_get_pm_info()` (`pmstat.c:49-169`):** Already includes upstream fixes `aa70996a68` / `fb16c7411d` (`ct` clamped to `min(pmpt->perf.state_count, op->u.getpx.total)` where `op->u.getpx.total` is `uint8_t`, skipping 2D `trans_pt` copy when `state_count > op->u.getpx.total`) and `2f36bef3d8` (write-once `pxpt->states`/`state_count` in `set_px_pminfo`). Holds `cpufreq_statistic_lock` across `PMSTAT_get_pxstat`, matching `cpufreq_statistic_exit()`. Out-of-chunk note: `cpufreq_statistic_init()` (`xen/drivers/cpufreq/utility.c:96`) calls `spin_lock_init(cpufreq_statistic_lock)` without locking during `CPU_ONLINE`, which can reset the lock if `do_get_pm_info()` races on a newly onlined CPU because `do_get_pm_info()` does not hold `get_cpu_maps()`.
- **`acpi_set_pdc_bits()` (`pmstat.c:531-560`):** Calls `copy_from_guest(bits, pdc, 2)` and `copy_from_guest_offset(bits + 2, pdc, 2, 1)` (both enforcing `access_ok` on PV and full HVM translation on HVM) before writing back element 2 with `__copy_to_guest_offset(pdc, 2, bits + 2, 1)` on the exact already-validated address range. No memory-safety defect in this function.
- **Out-of-chunk callee note:** `set_cpufreq_gov()` and `set_cpufreq_para()` call `__cpufreq_set_policy()` -> `acpi_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/cpufreq.c:457`) / `powernow_cpufreq_verify()` (`xen/arch/x86/acpi/cpufreq/powernow.c:196`), which index `perf->states[perf->platform_limit]` without checking `platform_limit < state_count` (already tracked outside this chunk in `XF44-0261`).
