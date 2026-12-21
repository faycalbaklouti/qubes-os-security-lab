# Class Check for Chunk X44-0295 (`xen/common/sched/null.c`)

**Result:** **0 class changes.** All 28 functions in `xen/common/sched/null.c` remain in class **D0** (27 compiled functions unreachable by any untrusted guest under Qubes OS defaults; 1 function `null_unit_check` not built under `NDEBUG`).

## Reachability Verification under Qubes OS Defaults

1. **All 28 functions are `static`.** No symbol in `xen/common/sched/null.c` is exported directly. The sole external reference is `sched_null_def` registered into `.data.schedulers` via `REGISTER_SCHEDULER(sched_null_def)` (`null.c:1040-1071`).
2. **Qubes kernel/hypervisor configuration (`xen/.config` in both `r44` and `r43`):**
   - `CONFIG_SCHED_NULL=y` (compiled in).
   - `CONFIG_SCHED_DEFAULT="credit2"` (`# CONFIG_SCHED_NULL_DEFAULT is not set`).
   - `# CONFIG_XSM is not set` (dummy policy in `xen/include/xsm/dummy.h` applies).
   - `# CONFIG_DEBUG is not set` (`NDEBUG` defined, so `null_unit_check()` at `null.c:789-802` is not compiled).
3. **Boot path (`scheduler_init()` in `xen/common/sched/core.c:3015-3063`):**
   - `sched_test_func()` inspects function pointers in `sched_null_def` without calling any function.
   - `sched_null_def.global_init` is `NULL`, so no function in `null.c` executes during `scheduler_init()`.
   - `opt_sched` defaults to `"credit2"` (`core.c:50`). `sched_null_def` is selected at boot only if dom0/bootloader explicitly passes `sched=null` on the Xen command line. (`xen/common/sched/boot-cpupool.c` is not built on x86.)
4. **Runtime instantiation (`scheduler_alloc()` in `xen/common/sched/core.c:3405`):**
   - On x86, the only runtime caller of `scheduler_alloc(XEN_SCHEDULER_NULL)` is `cpupool_create()` (`xen/common/sched/cpupool.c:327`) from `cpupool_do_sysctl()` (`cpupool.c:836`, `XEN_SYSCTL_CPUPOOL_OP_CREATE`).
   - `do_sysctl()` (`xen/common/sysctl.c:45`) enforces `xsm_sysctl(XSM_PRIV, op)` before dispatching to `cpupool_do_sysctl()` (`sysctl.c:241`). Under Qubes's dummy XSM policy (`xen/include/xsm/dummy.h:177-182`), `XSM_PRIV` allows only dom0 (`is_control_domain(current->domain)`). Neither HVM/PVH AppVMs, nor PV stub domains (`XSM_DM_PRIV`), nor PCI driver domains (`sys-net`, `sys-usb`) can create a `null` cpupool or move any domain into one (`XEN_SYSCTL_CPUPOOL_OP_MOVEDOMAIN`, also `XSM_PRIV`).
5. **No guest-controlled data passes into `null.c` via dom0 toolstack or domctl:**
   - Qubes OS (`qubes-vmm-xen`, `qubes-core-admin`, `qubes-installer-qubes-os`) never configures `sched=null` and never creates a `null` cpupool; all domains stay in `cpupool0` (`credit2`).
   - `sched_null_def` leaves `.adjust` and `.adjust_global` as `NULL`, so `XEN_DOMCTL_scheduler_op` and `XEN_SYSCTL_scheduler_op` do not invoke any code in `null.c` either.
   - Debug key `'r'` (`dump_runq()` -> `schedule_dump()`) is dom0/serial-only (`XEN_SYSCTL_debug_keys`, `XSM_PRIV`) and iterates only active cpupools (`cpupool0` uses `credit2`).
6. **Non-default note:** If dom0 explicitly boots `sched=null` or creates a `null` cpupool and places an untrusted guest in it, guest hypercalls/traps (`VCPUOP_up`/`down`, `SCHEDOP_block`/`poll`/`yield`, event channels) would then reach `null_unit_wake()`, `null_unit_sleep()`, `unit_deassign()`, and `null_schedule()`. Because Qubes defaults never instantiate `null`, all functions stay in class **D0** (matching `xen/common/sched/rt.c` and the xenwave rule for inactive features in `README.md` / `CHANGES.md`).

## Bug-Class Review Summary (Items a-l of `XEN-FINDER.template.md`)

Even though all 28 functions remain D0, the full file (`xen/common/sched/null.c:1-1071`) was checked against bug classes (a)-(l) to catch any clear dom0-triggerable memory-safety defects (`code-note` leads):

- **(a) Sizes, counts, indices:** No guest-controlled counts or array indexing. Trace payloads (`pick_res`, `unit_assign`, `unit_deassign`, `null_unit_migrate`, `null_schedule`) truncate `cpu`/`unit_id`/`domain_id` to `uint16_t`/`int16_t` for tracing only (harmless within `NR_CPUS`). Fallback in `pick_res()` (`null.c:322-341`) calls `get_sched_res(cpumask_any(...))`, relying on `core.c:1244`/`1413` to keep `cpupool_domain_master_cpumask(d) & cpu_hard_affinity` non-empty (shared with `credit2`/`rt`).
- **(b) Speculation / `array_index_nospec`:** No guest-controlled array index in `null.c`.
- **(c) Guest memory access / double fetch:** No `copy_from_guest` / `copy_to_guest` calls in `null.c`.
- **(d) Locking, RCU, teardown races, UAF:** **4 clear memory-safety bugs found (`code-note`):**
  - `X44-0295-01`: `unit_deassign()` (`null.c:421-422`) reassigns `wvc->unit` off `prv->waitq` without locking `wvc->unit`'s current schedule lock -> UAF with `null_unit_remove()` (`null.c:547-553`).
  - `X44-0295-02`: `null_schedule()` (`null.c:902`) calls `pcpu_schedule_trylock(sched_unit_master(wvc->unit))` without rechecking `unit->res`, racing `null_unit_migrate()` (`null.c:785`) -> UAF with `null_unit_remove()`.
  - `X44-0295-03`: `null_unit_insert()` (`null.c:479-514`) uses stale cached `cpu`/`npc` across `spin_unlock`/`unit_schedule_lock`, racing `vcpu_set_affinity()` -> unlocked `npc`/`cpumask_scratch` writes, dual-pCPU assignment UAF, and `prv->waitq` list corruption.
  - `X44-0295-04`: `null_dump()` (`null.c:1006-1017`) iterates `for_each_sched_unit(ndom->dom, unit)` without synchronization against `sched_init_vcpu()` / `sched_destroy_vcpu()` -> NULL dereference and UAF.
  - Non-memory-safety concurrency note: `null_unit_wake()` (`null.c:610-640`) + `null_schedule()` (`null.c:902-930`) has a deterministic self-trylock infinite `SCHEDULE_SOFTIRQ` livelock when an offlined unit wakes on a free pCPU matching its hard affinity but not its soft affinity.
- **(e) Reference counts:** No domain/page/grant refcount manipulation in `null.c`.
- **(f) Error paths:** Allocation failure returns (`null_init`, `null_alloc_pdata`, `null_alloc_udata`, `null_alloc_domdata`) match caller contracts (`-ENOMEM`, `ERR_PTR(-ENOMEM)`, `NULL`, `ERR_PTR(-ENOMEM)`).
- **(g) Hypercall continuations / preemption:** None in `null.c`.
- **(h) `ASSERT()` / `BUG_ON()` / NULL deref:**
  - `X44-0295-05`: `null_dump_pcpu()` (`null.c:969`) unconditionally dereferences `npc->unit` when `npc == NULL` on `cpupool_free_cpus` via `schedule_dump(NULL)` (`sched=null`); duplicate of `XV-020` `V-020-04`, fixed upstream in `core.c` commit `f38e8cb85a`.
  - `null_unit_check()` (`null.c:789-802`) is compiled out in release builds (`#ifndef NDEBUG`).
  - `ASSERT(is_unit_online(unit))` in `unit_assign()` (`null.c:349`) and `ASSERT(lock == get_sched_res(cpu)->schedule_lock)` in `unit_schedule_unlock_irq()` are debug-only checks violated by the races in `X44-0295-01`/`02`/`03`.
- **(i) Uninitialized data copied to guest:** No copy to guest; trace structs (`pick_res`, `unit_assign`, `unit_deassign`, `null_unit_migrate`, `null_schedule`) are 8-byte packed (`uint16_t`/`int16_t`/`uint32_t`) with all fields initialized.
- **(j) 32-bit compat / PV vs HVM vs PVH:** Scheduler callbacks are domain-type agnostic.
- **(k) XSM checks:** Gated upstream by `xsm_sysctl(XSM_PRIV)` (`sysctl.c:45`) and `xsm_domctl(XSM_PRIV)`.
- **(l) XSA history:** `xsa-history.tsv` lists no XSAs for `xen/common/sched/null.c`. Prior upstream crash fixes `c2eae2614c` and `54fe207f29` in `null_unit_remove()` are present in both `r44` and `r43`.
