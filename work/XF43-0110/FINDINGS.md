# Findings — X43-0110

No guest-reachable security vulnerabilities were found in chunk `X43-0110` (`r43`, `xen/arch/x86/percpu.c:1-112`, 6 functions).

Class verification confirmed that no function in `xen/arch/x86/percpu.c` is reachable by an HVM/PVH qube, a PV64 stub domain, or a driver domain under Qubes OS defaults (`CONFIG_XSM` unset so `xen/include/xsm/dummy.h` enforces `XSM_PRIV` -> `is_control_domain(current->domain)` on `do_platform_op()` and `do_sysctl()`; `CONFIG_PV_SHIM` unset so `VCPUOP_up`/`VCPUOP_down` never invoke `pv_shim_cpu_up()`/`pv_shim_cpu_down()`). Four runtime CPU hotplug / S3 functions (`init_percpu_area`, `_free_percpu_area`, `free_percpu_area`, `cpu_percpu_callback`) move from `BOOT` to `D0` (see `CLASS.md`); two `__init` functions (`percpu_init_areas`, `percpu_presmp_init`) stay in `BOOT`.

One clear dom0-only memory-safety defect was found in `cpu_percpu_callback()` / `free_percpu_area()` during failed ACPI S3 CPU resume and is recorded below as a `code-note` lead (not a security issue under the Qubes OS threat model).

---

## LEAD X43-0110-01 | xen/arch/x86/percpu.c:77 | code-note: premature and duplicate free_percpu_area() on failed S3 CPU resume causes #GP, RCU list corruption, and UAF

**Classification:** `code-note` (not security; only dom0 can initiate ACPI S3 suspend/resume via `XENPF_enter_acpi_sleep`).

**Path:**
1. Dom0 calls `HYPERVISOR_platform_op(XENPF_enter_acpi_sleep)` -> `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:218,460`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:229`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:348,399`) -> `continue_hypercall_on_cpu(0, enter_state_helper, &acpi_sinfo)` -> `enter_state()` (`power.c:193`).
2. During suspend, `enter_state()` sets `system_state = SYS_STATE_suspend` (`power.c:211`) and calls `disable_nonboot_cpus()` (`power.c:216` -> `xen/common/cpu.c:194`). Each online AP `cpu != 0` is brought down via `cpu_down(cpu)` (`common/cpu.c:209`), firing `CPU_DEAD` (`common/cpu.c:137`), and added to `frozen_cpus` (`common/cpu.c:216`). In `cpu_percpu_callback()` (`xen/arch/x86/percpu.c:78-81`), `system_state != SYS_STATE_suspend` is false, so the per-CPU area is retained (`__per_cpu_offset[cpu]` stays valid).
3. On resume (or suspend abort at `power.c:218,240`), `enter_state()` sets `system_state = SYS_STATE_resume` (`power.c:268`) and calls `enable_nonboot_cpus()` (`power.c:327` -> `xen/common/cpu.c:223`).
4. For each `cpu` in `frozen_cpus`, `enable_nonboot_cpus()` calls `cpu_up(cpu)` (`common/cpu.c:234` -> `common/cpu.c:150`). `cpu_percpu_nfb` has `.priority = 100` (the highest CPU notifier priority in Xen, so it is at the head of `cpu_chain`) and runs first on `CPU_UP_PREPARE`, where `init_percpu_area(cpu)` (`percpu.c:30-31`) sees `__per_cpu_offset[cpu] != INVALID_PERCPU_AREA` and returns `0`.
5. If `cpu_up(cpu)` then fails — either because a later `CPU_UP_PREPARE` notifier returns an error (e.g. `-ENOMEM`) or because `__cpu_up(cpu)` (`common/cpu.c:169` -> `xen/arch/x86/smpboot.c:1393`) returns an error (e.g. `-EIO` on AP boot timeout in `do_boot_cpu()` at `smpboot.c:627,641`, or `recheck_cpu_features()` failure at `smpboot.c:96-97`) — `cpu_up(cpu)` jumps to `fail:` (`common/cpu.c:180-181`) and invokes `cpu_notifier_call_chain(cpu, CPU_UP_CANCELED, &nb, true)`.
6. Reverse traversal reaches `cpu_percpu_callback()` (`percpu.c:77-82`) while `system_state == SYS_STATE_resume` (`!= SYS_STATE_suspend`). When `!park_offline_cpus`, `cpu_percpu_callback()` calls `free_percpu_area(cpu)` (`percpu.c:81`), which calls `call_rcu(&per_cpu(free_info, cpu).rcu, _free_percpu_area)` (`percpu.c:60-63`).
7. Back in `enable_nonboot_cpus()` (`common/cpu.c:234-242`), because `cpu_up(cpu)` returned a non-zero error (`!= -EBUSY`), `__cpumask_test_and_clear_cpu(cpu, &frozen_cpus)` is skipped and `cpu` remains set in `frozen_cpus`.
8. After the `for_each_present_cpu` loop finishes, `enable_nonboot_cpus()` runs `for_each_cpu ( cpu, &frozen_cpus ) cpu_notifier_call_chain(cpu, CPU_RESUME_FAILED, NULL, true);` (`common/cpu.c:244-245`), invoking `cpu_percpu_callback()` again with `action == CPU_RESUME_FAILED` while `system_state == SYS_STATE_resume`.

**Defect description:**
`cpu_percpu_callback()` groups `CPU_UP_CANCELED`, `CPU_DEAD`, and `CPU_RESUME_FAILED` under a single `system_state != SYS_STATE_suspend` check, and `free_percpu_area()` stores its `struct rcu_head` inside the per-CPU area itself without checking `__per_cpu_offset[cpu] != INVALID_PERCPU_AREA` or guarding against duplicate queueing:

```c
/* xen/arch/x86/percpu.c:48-87 */
static void cf_check _free_percpu_area(struct rcu_head *head)
{
    struct free_info *info = container_of(head, struct free_info, rcu);
    unsigned int cpu = info->cpu;
    char *p = __per_cpu_start + __per_cpu_offset[cpu];

    free_xenheap_pages(p, PERCPU_ORDER);
    __per_cpu_offset[cpu] = INVALID_PERCPU_AREA;
}

static void free_percpu_area(unsigned int cpu)
{
    struct free_info *info = &per_cpu(free_info, cpu);

    info->cpu = cpu;
    call_rcu(&info->rcu, _free_percpu_area);
}

static int cf_check cpu_percpu_callback(
    struct notifier_block *nfb, unsigned long action, void *hcpu)
{
    unsigned int cpu = (unsigned long)hcpu;
    int rc = 0;

    switch ( action )
    {
    case CPU_UP_PREPARE:
        rc = init_percpu_area(cpu);
        break;
    case CPU_UP_CANCELED:
    case CPU_DEAD:
    case CPU_RESUME_FAILED:
        if ( !park_offline_cpus && system_state != SYS_STATE_suspend )
            free_percpu_area(cpu);
        break;
    case CPU_REMOVE:
        if ( park_offline_cpus )
            free_percpu_area(cpu);
        break;
    }
```

Because `xen/include/xen/cpu.h:36` defines the resume-failure sequence as `CPU_UP_PREPARE -> CPU_UP_CANCELED -> CPU_RESUME_FAILED` and `system_state` is `SYS_STATE_resume` (`!= SYS_STATE_suspend`, `xen/include/xen/kernel.h:122-123`) during `enable_nonboot_cpus()`, `free_percpu_area(cpu)` runs prematurely on `CPU_UP_CANCELED` and a second time on `CPU_RESUME_FAILED`. This produces two concrete memory-safety failures depending on whether `_free_percpu_area()` executes before `CPU_RESUME_FAILED`:

- **Case A (another CPU in `frozen_cpus` follows `cpu`, or an RCU grace period completes before `common/cpu.c:245`):** The next `cpu_up()` calls `cpu_hotplug_begin()` (`xen/common/cpu.c:62`) -> `rcu_barrier()`, executing `_free_percpu_area()` for `cpu`. That frees `cpu`'s per-CPU xenheap pages and sets `__per_cpu_offset[cpu] = INVALID_PERCPU_AREA` (`0x8000000000000000UL - (unsigned long)__per_cpu_start`). When `CPU_RESUME_FAILED` then runs for `cpu` (`common/cpu.c:245`), every `CPU_RESUME_FAILED` handler accesses `cpu`'s poisoned per-CPU area via non-canonical addresses, triggering an immediate fatal hypervisor `#GP`:
  - `cpupool.c:cpu_callback` (priority 0) -> `cpupool_cpu_remove_forced(cpu)` (`xen/common/sched/cpupool.c:791`) -> `sched_get_resource_cpu(cpu)` -> `per_cpu(sched_res, cpu)`;
  - `timer.c:cpu_callback` (priority 99) -> `migrate_timers_from_cpu(cpu)` (`xen/common/timer.c:589,594-600`) -> `per_cpu(timers, cpu)`;
  - `percpu.c:cpu_percpu_callback` (priority 100) -> `free_percpu_area(cpu)` (`percpu.c:60-62`) -> `info = &per_cpu(free_info, cpu); info->cpu = cpu;`.

- **Case B (`cpu` is the last CPU in `frozen_cpus` and `_free_percpu_area()` has not yet executed when `CPU_RESUME_FAILED` runs):** `&per_cpu(free_info, cpu).rcu` is still queued on CPU 0's RCU callback list when `CPU_RESUME_FAILED` invokes `free_percpu_area(cpu)` a second time, re-submitting the same `struct rcu_head` to `call_rcu()` (`xen/common/rcupdate.c:281-286`):
  - If `info->rcu` is still in `nxtlist`: during the same `CPU_RESUME_FAILED` chain, `cpupool.c:cpu_callback` (priority 0) ran earlier and called `cpupool_cpu_remove_forced(cpu)` -> `sched_rm_cpu(cpu)` -> `cpu_schedule_down(cpu)` (`xen/common/sched/core.c:2768`), queueing `&sr->rcu` (`sched_res_free`) after `info->rcu`. The second `call_rcu(&info->rcu, _free_percpu_area)` overwrites `info->rcu.next = NULL`, detaching and leaking `&sr->rcu` from `nxtlist` and permanently inflating `rdp->qlen` (and if `info->rcu` were at the tail of `nxtlist`, `*rdp->nxttail = head` creates a self-loop `head->next = head`).
  - If `info->rcu` has already moved to `curlist` or `donelist`: the second `call_rcu()` overwrites `info->rcu.next = NULL` (truncating `curlist`/`donelist`) and re-links `info->rcu` onto `nxtlist`. When the first grace period invokes `_free_percpu_area(head)`, `free_xenheap_pages(p, PERCPU_ORDER)` frees the pages containing `head` itself (immediately scrubbed under Qubes's `CONFIG_SCRUB_DEBUG=y`) and sets `__per_cpu_offset[cpu] = INVALID_PERCPU_AREA`; on the subsequent RCU batch, `rcu_do_batch()` (`xen/common/rcupdate.c:304-311`) dereferences the freed `struct rcu_head` (use-after-free on `list->next` and `list->func(list)`).

Separating `CPU_UP_CANCELED`/`CPU_DEAD` to require `system_state <= SYS_STATE_active` (matching `xen/common/sched/core.c:2854` and `xen/common/sched/cpupool.c:1032-1070`) while keeping `CPU_RESUME_FAILED` under `if ( !park_offline_cpus )` avoids both the premature free on `CPU_UP_CANCELED` and the duplicate `call_rcu()` on `CPU_RESUME_FAILED`.

**Preconditions (Qubes defaults):**
- `CONFIG_ACPI=y` (enabled in Qubes `r43` and `r44` `xen/.config`).
- `CONFIG_XSM` is unset in Qubes `xen/.config`; `xsm_platform_op(XSM_PRIV, XENPF_enter_acpi_sleep)` restricts S3 suspend/resume to dom0.
- `park_offline_cpus == false`: **default on all AMD and Hygon x86-64 CPUs** (`xen/arch/x86/cpu/common.c:413-414` only assigns `park_offline_cpus = opt_mce` when `!(c->x86_vendor & (X86_VENDOR_AMD | X86_VENDOR_HYGON))`); on Intel CPUs `opt_mce` defaults to `true` (`xen/arch/x86/cpu/mcheck/mce.c:33`), so `park_offline_cpus == false` requires `mce=0`.
- `CONFIG_SCRUB_DEBUG=y` (enabled in Qubes `r43`/`r44` `xen/.config`).
- Requires dom0 to trigger ACPI S3 suspend/resume (or suspend failure aborting into `enable_nonboot_cpus()`) AND an AP in `frozen_cpus` to fail `cpu_up()` during `SYS_STATE_resume` (a later `CPU_UP_PREPARE` notifier error or `__cpu_up()` failure).

**Duplicate search:**
- **Newest upstream Xen (`aws:/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`, `4.23-unstable`):** `xen/arch/x86/percpu.c` was moved to `xen/common/percpu.c` by commit `f75780d26b` ("xen: move per-cpu area management into common code"). `xen/common/percpu.c:84-89` still has the identical defect introduced by commit `aca2a985a5` (2019-04-02, "xen: don't free percpu areas during suspend"). Unfixed upstream.
- **`r44` tree (`/srv/lanes/xenwave/trees/r44/xen/common/percpu.c:84-89`):** Identical defect present (not reported by `XF44-0357`).
- **`xsa-history.tsv`:** No XSAs listed for `xen/arch/x86/percpu.c` or `xen/common/percpu.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** Grepping for `CPU_RESUME_FAILED` and `free_percpu_area` found no prior report of this defect.
- **Variants (`xenidx.py` and grep):** Ran `xenidx.py similar r43:xen/arch/x86/percpu.c:cpu_percpu_callback -k 15`, `xenidx.py similar r43:xen/arch/x86/percpu.c:free_percpu_area -k 10`, `xenidx.py query --tree r43 "CPU notifier frees per-CPU resources on both CPU_UP_CANCELED and CPU_RESUME_FAILED during suspend resume" -k 15`, and grepped all `case CPU_UP_CANCELED:` and `CPU_RESUME_FAILED` handlers in `r43`. Findings:
  - `xen/common/timer.c:665-672` (`cpu_callback`) shares the same `CPU_UP_CANCELED`/`CPU_DEAD`/`CPU_RESUME_FAILED` + `!park_offline_cpus && system_state != SYS_STATE_suspend` guard; `free_percpu_timers()` resets `ts->heap = dummy_heap` so a second call on valid memory is idempotent, though it still faults with `#GP` in Case A once `percpu.c` frees the per-CPU area on `CPU_UP_CANCELED`.
  - `xen/common/sched/core.c:2854` and `xen/common/sched/cpupool.c:1032-1074` correctly gate non-resume paths with `system_state <= SYS_STATE_active`.
  - `xen/arch/x86/genapic/x2apic.c:228-238` checks `system_state == SYS_STATE_suspend` on `CPU_UP_CANCELED`/`CPU_DEAD`/`CPU_REMOVE` but does not handle `CPU_RESUME_FAILED` (no duplicate free).
  - No other CPU notifier re-queues a per-CPU `rcu_head` on both `CPU_UP_CANCELED` and `CPU_RESUME_FAILED`.

**Ratings:**
- `defect: high` — deterministic memory-safety violation on the failed S3 AP-resume error path: fatal non-canonical `#GP` crash in `CPU_RESUME_FAILED` handlers when a subsequent `cpu_up()` runs `rcu_barrier()`, or RCU callback list corruption (`sched_resource` callback orphan/leak, `qlen` corruption, or double-queued `rcu_head` UAF in `rcu_do_batch()` on freed per-CPU xenheap pages).
- `trigger under Qubes defaults: low` — non-security (`code-note`); only dom0 can invoke `XENPF_enter_acpi_sleep` (`XSM_PRIV`), and triggering requires an AP bring-up failure during S3 resume under `!park_offline_cpus` (default on AMD/Hygon hosts; requires `mce=0` on Intel hosts).
