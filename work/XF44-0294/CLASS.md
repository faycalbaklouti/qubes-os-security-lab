# Class Check: X44-0294 (`xen/common/sched/cpupool.c:1-1348`)

Original chunk class: `D0` (49 functions).
Class changes: **1** (`cpupool_get_id`: `D0 -> G`).

## Functions Moved to Another Class

### `cpupool_get_id` (`xen/common/sched/cpupool.c:986-989`) — `D0 -> G`

- **Reachability path under Qubes OS defaults:**
  1. Compromised PV64 Linux stub domain (running QEMU for an HVM qube such as `sys-net`, `sys-usb`, or any HVM AppVM; `current->domain->target == d` configured by dom0 via `XEN_DOMCTL_set_target`) invokes `__HYPERVISOR_domctl` with `op->cmd = XEN_DOMCTL_getdomaininfo` and `op->domain = target_domid`.
  2. `do_domctl()` (`xen/common/domctl.c:309,369`) looks up `d = rcu_lock_domain_by_id(op->domain)` and dispatches to `case XEN_DOMCTL_getdomaininfo:` (`xen/common/domctl.c:379-388`) in the lock-free sub-op block (no `domctl_lock`).
  3. `xen/common/domctl.c:380` calls `xsm_getdomaininfo(XSM_XS_PRIV, d)`. Because `# CONFIG_XSM is not set` in Qubes `xen/.config`, `xsm_getdomaininfo()` in `xen/include/xsm/dummy.h:137-141` invokes `xsm_default_action(XSM_XS_PRIV, current->domain, d)`.
  4. In `xsm_default_action()` (`xen/include/xsm/dummy.h:83-102`), `case XSM_XS_PRIV:` checks `is_xenstore_domain(src)` and **falls through** to `case XSM_DM_PRIV:` (`dummy.h:91-94`), where `if ( target && evaluate_nospec(src->target == target) ) return 0;` permits the stub domain to query its target HVM domain `d`.
  5. `xen/common/domctl.c:383` calls `getdomaininfo(d, &op->u.getdomaininfo)`, which calls `cpupool_get_id(d)` at `xen/common/domctl.c:109` and copies the resulting `op->u.getdomaininfo.cpupool` back to the stub domain (`copyback = true`).
- **Effect on file/chunk class:** Because a compromised stub domain directly reaches `cpupool_get_id(d)`, controls call timing and target `op->domain`, and receives the returned `uint32_t` value, `cpupool_get_id` is `G`-class under the Qubes threat model (see `LEAD X44-0294-01` in `FINDINGS.md`).

## Verification of Remaining Functions (Confirmed Non-G)

All other 48 functions in `xen/common/sched/cpupool.c` were traced across `r44/xen` and `r44/tools` and confirmed unreachable by untrusted HVM/PVH qubes, stub domains, or driver domains under Qubes OS defaults:

- **Not compiled (`NB` / `not-built`, 2 functions):**
  - `sched_gran_get` (`103-107`): `#elif defined(CONFIG_HYPFS)` branch excluded because `CONFIG_HAS_SCHED_GRANULARITY=y`.
  - `cpupool_hypfs_init` (`1286-1288`): `#else /* CONFIG_HYPFS */` stub excluded because `CONFIG_HYPFS=y`.
- **Boot only (`__init` / `__initcall`, 7 functions):** `sched_select_granularity` (`custom_param`), `cpupool_gran_init`, `cpupool_valid_cpus` (sole x86 caller `dom0_max_vcpus` in `xen/arch/x86/dom0_build.c:241,243`), `cpupool_hypfs_init` (`1276-1282`), `cpupool_create_pool` (sole x86 caller `btcpupools_allocate_pools` -> `cpupool_init`), `cpupool_init` (`__initcall`), and boot paths of shared helpers.
- **Dom0 `do_sysctl` only (`xsm_sysctl(XSM_PRIV)` at `xen/common/sysctl.c:45`, dummy policy requires `is_control_domain(src)`):** `cpupool_do_sysctl`, `cpupool_get_by_id` (also called from `sched_adjust_global` via `XEN_SYSCTL_scheduler_op`), `cpupool_get_next_by_id`, `__cpupool_get_by_id`, `cpupool_create`, `cpupool_destroy`, `cpupool_unassign_cpu`, `cpupool_unassign_cpu_helper`, `cpupool_unassign_cpu_start`, `cpupool_unassign_cpu_finish`, `cpupool_assign_cpu_locked`, `cpupool_update_node_affinity`, `cpupool_put`, `alloc_cpupool_struct`, `free_cpupool_struct`, `__cpupool_find_by_id`, `cpupool_find_by_id`, `cpupool_move_domain_locked`. Checked `tools/libs/light/libxl_cpupool.c` and `tools/xl/`: no guest-writable xenstore values feed cpupool sysctl parameters.
- **Dom0 `do_domctl` only (`xsm_domctl(XSM_PRIV)` at `xen/include/xsm/dummy.h:151`):**
  - `cpupool_add_domain`: called only via `sched_init_domain` -> `domain_create` (`XEN_DOMCTL_createdomain` or boot).
  - `cpupool_move_domain`: called only via `domain_kill` (`xen/common/domain.c:1336`, `XEN_DOMCTL_destroydomain`). The `xen/arch/x86/mm/mem_sharing.c:1619` caller is not compiled (`# CONFIG_MEM_SHARING is not set` in Qubes `xen/.config`).
  - `cpupool_rm_domain`: called only via `sched_destroy_domain` from `domain_create` error cleanup or `complete_domain_destroy` (`call_rcu` callback after dom0 `domain_kill` marks the domain `DOMDYING_dead`, moves it to `cpupool0`, and removes it from `domain_list`). Even if a stub domain or peer releases the final page/target reference to trigger `domain_destroy()`, `cpupool_rm_domain()` operates on zero guest-controlled inputs or state.
  - `cpupool_get_granularity`: called from `sched_alloc_unit` (`vcpu_create` <- `XEN_DOMCTL_max_vcpus` / boot), `sched_move_domain`, `schedule_cpu_add`, `cpupool_cpu_add`, and `dump_runq` (all dom0/boot/hotplug/console).
- **Dom0 `do_hypfs_op` only (`xsm_hypfs_op(XSM_PRIV)` at `xen/common/hypfs.c:687`):** `cpupool_dir_read`, `cpupool_dir_getsize`, `cpupool_dir_enter`, `cpupool_dir_exit`, `cpupool_dir_findentry`, `cpupool_gran_read`, `hypfs_gran_getsize`, `cpupool_gran_write`, plus `sched_gran_get_name`, `sched_gran_get`, `cpupool_check_granularity`.
- **Dom0 CPU hotplug / host S3 suspend-resume only (`xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254`):** `cpu_callback`, `cpupool_cpu_add`, `cpupool_cpu_remove`, `cpupool_cpu_remove_prologue`, `cpupool_cpu_remove_forced`.
- **Debug keyhandler `'r'` only (`XEN_SYSCTL_debug_keys`, physical serial console, or `crash_debug`):** `dump_runq`, `sched_gran_print`.
