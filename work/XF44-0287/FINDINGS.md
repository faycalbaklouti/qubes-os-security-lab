# Findings for chunk X44-0287 (`xen/arch/x86/psr.c:1-1479`, tree `r44`)

Class check summary: all 39 functions remain D0 (dom0, boot, or scheduler context-switch with zero attacker-controlled inputs). No security leads (0 guest-, stubdom-, or driver-domain-reachable defects). Two dom0-only clear memory-safety bugs are recorded below as `code-note` leads.

## LEAD X44-0287-01 | xen/arch/x86/psr.c:890 | code-note: unchecked NULL dereference on `d->arch.psr_cos_ids` in `psr_get_val()` and `psr_set_val()`

- Classification: `code-note` (dom0-only memory-safety bug, not a security issue under the Qubes threat model).
- Path:
  1. Allocation failure at domain creation: `do_domctl(XEN_DOMCTL_createdomain)` -> `domain_create()` (`xen/common/domain.c:1034`) -> `arch_domain_create()` (`xen/arch/x86/domain.c:902`) -> `psr_domain_init()` (`xen/arch/x86/psr.c:1519`) -> `psr_alloc_cos()` (`xen/arch/x86/psr.c:1512-1517`). `psr_alloc_cos()` calls `xzalloc_array(unsigned int, nr_sockets)`, logs a warning on allocation failure, and returns `void`, leaving `d->arch.psr_cos_ids == NULL` on a live domain.
  2. Subsequent dom0 query or update: `do_domctl(XEN_DOMCTL_psr_alloc)` (`xen/common/domctl.c:550`, `xsm_domctl(XSM_PRIV)` -> `is_control_domain(current->domain)`) -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:1312-1378`) -> `psr_get_val()` (`xen/arch/x86/psr.c:863-918`) or `psr_set_val()` (`xen/arch/x86/psr.c:1346-1479`).
- Defect in plain code terms:
  - Both `psr_ctxt_switch_to()` (`xen/arch/x86/psr.c:791-803`) and `psr_free_cos()` (`xen/arch/x86/psr.c:1485`) explicitly check `d->arch.psr_cos_ids != NULL` because `psr_alloc_cos()` ignores OOM.
  - Neither `psr_get_val()` nor `psr_set_val()` checks `d->arch.psr_cos_ids` before indexing `d->arch.psr_cos_ids[socket]`:
    - `psr_get_val()` (`xen/arch/x86/psr.c:888-894`):
      ```c
      domain_lock(d);
      if ( !test_and_set_bit(d->domain_id, socket_info[socket].dom_set) )
          d->arch.psr_cos_ids[socket] = 0;

      cos = d->arch.psr_cos_ids[socket];
      domain_unlock(d);
      ```
    - `psr_set_val()` (`xen/arch/x86/psr.c:1381-1387`, and again at `1463-1465`):
      ```c
      domain_lock(d);
      if ( !test_and_set_bit(d->domain_id, info->dom_set) )
          d->arch.psr_cos_ids[socket] = 0;

      old_cos = d->arch.psr_cos_ids[socket];
      domain_unlock(d);
      ```
  - When `d->arch.psr_cos_ids` is `NULL`, `psr_get_val()` and `psr_set_val()` perform an immediate NULL pointer dereference (write of `0` and read at `NULL + socket * sizeof(unsigned int)`) in Xen hypervisor context while holding `domain_lock(d)`.
- Preconditions and Qubes defaults:
  - Caller must be dom0 (`XSM_PRIV`; `CONFIG_XSM` is off in Qubes `xen/.config`, so `xsm_domctl` requires `is_control_domain(current->domain)`).
  - Xen must be booted with `psr=cat`, `psr=cdp`, or `psr=mba` on Intel RDT (`X86_FEATURE_PQE`, CPUID leaf `0x10`) hardware. Under Qubes defaults, no `psr=` boot parameter is set (`opt_psr == 0`, `socket_info == NULL`, `get_socket_info()` returns `-ENODEV`), and consumer/entry Intel systems typically lack Intel CAT/MBA.
  - `xzalloc_array(unsigned int, nr_sockets)` must fail in `psr_alloc_cos(d)` during `domain_create()` while the remaining domain creation allocations succeed.
- Duplicate search:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, last `psr.c` commit `511eb31bd0`): `xen/arch/x86/psr.c` is byte-identical to `r44`; defect still present (introduced when `1edd4fa197` changed `psr_domain_init()` to `void` and `3830976865` added `psr_cos_ids` indexing without a NULL guard).
  - `r43` tree (`xen/arch/x86/psr.c`): same defect at lines `871, 873` (`psr_get_val`) and `1361, 1363, 1447` (`psr_set_val`).
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/psr.c` or `xen/arch/x86/include/asm/psr.h`.
  - Tracker (`/srv/qubes-lab/tracker/`): no prior report of `psr_cos_ids` NULL dereference.
- Ratings:
  - `defect: medium` — unconditional hypervisor NULL pointer dereference in two domctl entry points directly contradicting `psr.c`'s own NULL-tolerance contract for `d->arch.psr_cos_ids`; dom0-only (`code-note`).
  - `trigger under Qubes defaults: low` — unreachable from untrusted domains, disabled by default (`psr=` not passed on Xen cmdline in Qubes), and requires OOM during `psr_alloc_cos()`.

## LEAD X44-0287-02 | xen/arch/x86/psr.c:238 | code-note: missing CPU hotplug synchronization in `free_socket_resources()` and PSR accessors causes heap UAF, `ERR_PTR` deref, and `socket_cpumask` NULL/UAF deref

- Classification: `code-note` (dom0-only memory-safety bug, not a security issue under the Qubes threat model).
- Path:
  1. Socket offline path: `do_sysctl(XEN_SYSCTL_cpu_hotplug, XEN_SYSCTL_CPU_HOTPLUG_OFFLINE)` (`xen/common/sysctl.c:45`, `xsm_sysctl(XSM_PRIV)`) -> `arch_do_sysctl()` (`xen/arch/x86/sysctl.c:130-161`) -> `continue_hypercall_on_cpu(0, cpu_down_helper, hcpu)`. Because `continue_hypercall_on_cpu()` queues a tasklet on CPU 0 and returns to `do_sysctl()`, `sysctl_lock` is released (`xen/common/sysctl.c:488`) before `cpu_down_helper()` -> `cpu_down()` (`xen/common/cpu.c:111-149`) runs. `cpu_down()` holds only `cpu_add_remove_lock` (write lock), runs `stop_machine_run(take_cpu_down, ...)` (which empties `socket_cpumask[socket]` in `remove_siblinginfo()`, then resumes all other CPUs), and then invokes `CPU_DEAD` notifiers:
     - `psr.c:cpu_nfb` (priority `-1`) -> `psr_cpu_fini()` (`psr.c:1658`) -> `free_socket_resources(socket)` (`psr.c:225-248`);
     - `smpboot.c:cpu_smpboot_nfb` (priority `0`) -> `cpu_smpboot_free()` (`xen/arch/x86/smpboot.c:988-992`), which executes `xfree(socket_cpumask[socket]); socket_cpumask[socket] = NULL;`.
  2. Concurrent dom0 PSR accessors: `do_sysctl(XEN_SYSCTL_psr_alloc)` -> `psr_get_info()` (`psr.c:830-860`), or `do_domctl(XEN_DOMCTL_psr_alloc)` -> `psr_get_val()` (`psr.c:863-918`) / `psr_set_val()` (`psr.c:1346-1479`) -> `write_psr_msrs()` (`psr.c:1317-1344`) -> `get_socket_cpu()` (`psr.c:1257-1263`). None of these acquire `get_cpu_maps()` (`read_trylock(&cpu_add_remove_lock)`), and `free_socket_resources()` holds neither `domctl_lock`, `sysctl_lock`, nor `info->ref_lock`.
- Defect in plain code terms:
  - In `free_socket_resources()` (`xen/arch/x86/psr.c:236-247`):
    ```c
    for ( i = 0; i < ARRAY_SIZE(info->features); i++ )
    {
        xfree(info->features[i]);
        info->features[i] = NULL;
    }

    info->feat_init = false;

    memset(info->cos_ref, 0, MAX_COS_REG_CNT * sizeof(unsigned int));

    bitmap_zero(info->dom_set, DOMID_IDLE + 1);
    ```
  - Because no CPU hotplug lock (`get_cpu_maps()`) or RCU/spinlock serializes `free_socket_resources()` and `cpu_smpboot_free()` against PSR sysctl/domctl paths, four memory-safety / crash failures occur when offlining the last CPU of a non-boot socket concurrently with PSR calls (or for item 4, even sequentially upon later domain destroy):
    1. **Heap UAF on `struct feat_node`**: `free_socket_resources()` calls `xfree(info->features[i])` (`psr.c:238`) before clearing `info->features[i]` and `info->feat_init`, while concurrent `psr_get_info()` (`:846,854`), `psr_get_val()` (`:880,903,911`), `psr_set_val()` (`:1365`), and helpers (`gather_val_array:947`, `insert_val_into_array:1022`, `find_cos:1114,1132`, `fits_cos_max:1179`, `pick_avail_cos:1224`) dereference `info->features[i]`.
    2. **Unchecked `ERR_PTR` / NULL dereference in `write_psr_msrs()` (`psr.c:1321,1329`)**:
       ```c
       struct psr_socket_info *info = get_socket_info(socket);
       ...
       if ( cos > info->features[feat_type]->cos_max )
           return -EINVAL;
       ```
       `write_psr_msrs()` never checks `IS_ERR(info)` or `info->features[feat_type] == NULL`. If `free_socket_resources(socket)` clears `info->feat_init` or `info->features[feat_type]` after `psr_set_val()`'s initial check at line 1353, line 1329 dereferences `ERR_PTR(-ENOENT)` or `NULL`.
    3. **Unchecked `socket_cpumask[socket]` NULL / UAF dereference in `get_socket_cpu()` (`psr.c:1257-1263`)**:
       ```c
       static unsigned int get_socket_cpu(unsigned int socket)
       {
           if ( likely(socket < nr_sockets) )
               return cpumask_any(socket_cpumask[socket]);

           return nr_cpu_ids;
       }
       ```
       `get_socket_cpu()` does not hold `get_cpu_maps()` and does not check `socket_cpumask[socket] != NULL` (unlike `psr_cpu_fini()` at line 1657), racing with `cpu_smpboot_free()` freeing and NULLing `socket_cpumask[socket]` (`xen/arch/x86/smpboot.c:990-991`). In addition, if a single target CPU goes offline between `get_socket_cpu()` (`:1336`) and `on_selected_cpus(cpumask_of(cpu), ..., 1)` (`:1340`), `on_selected_cpus()` (`xen/common/smp.c:54,69-70`) hits `ASSERT(cpumask_subset(selected, &cpu_online_map))` in debug builds or spins forever holding `call_lock`, `info->ref_lock`, and `domctl_lock` in release builds.
    4. **`cos_ref` underflow**: `free_socket_resources()` zeroes `info->cos_ref` and `info->dom_set` (`psr.c:245-247`) without `info->ref_lock` and without clearing `d->arch.psr_cos_ids[socket]`, causing `ref[old_cos]--` underflow in concurrent `psr_set_val()` (`:1458`) and deterministic `info->cos_ref[cos]--` underflow (or `ASSERT(info->cos_ref[cos])` panic) in `psr_free_cos()` (`:1503`, chunk `X44-0288`) when a domain assigned a non-zero COS on that socket is destroyed.
- Preconditions and Qubes defaults:
  - Caller must be dom0 (`XSM_PRIV` for both `XEN_SYSCTL_cpu_hotplug` and `XEN_DOMCTL_psr_alloc` / `XEN_SYSCTL_psr_alloc`).
  - Multi-socket Intel RDT (`X86_FEATURE_PQE`) hardware booted with `psr=cat`, `psr=cdp`, or `psr=mba`. Under Qubes defaults, `psr=` is not set (`opt_psr == 0`, `socket_info == NULL`) and typical Qubes workstations/laptops are single-socket without Intel RDT.
- Duplicate search:
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, last `psr.c` commit `511eb31bd0`): `xen/arch/x86/psr.c` is byte-identical to `r44`; defect still present (present since `5fc1c4badb`, `3830976865`, `200e8af4e5`, `b80050b38e`).
  - `r43` tree (`xen/arch/x86/psr.c`): same defect at `free_socket_resources()` (`:221-244`, `xfree` at `:235`), `psr_get_info()` (`:810`), `psr_get_val()` (`:842`), `get_socket_cpu()` (`:1236`), `write_psr_msrs()` (`:1296`), and `psr_set_val()` (`:1325`).
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/psr.c` or `xen/arch/x86/include/asm/psr.h`.
  - Tracker (`/srv/qubes-lab/tracker/`): no prior report of this CPU hotplug UAF / `ERR_PTR` / `socket_cpumask` race.
- Ratings:
  - `defect: high` — clear heap use-after-free, unchecked `ERR_PTR`/NULL dereference, and refcount underflow in hypervisor code; dom0-only (`code-note`).
  - `trigger under Qubes defaults: low` — unreachable from untrusted domains, disabled by default (`psr=` off in Qubes), and requires multi-socket Intel RDT hardware plus dom0 CPU hotplug offlining a non-boot socket concurrently with PSR hypercalls.
