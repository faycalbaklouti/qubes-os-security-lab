# Findings for Chunk X44-0288 (`xen/arch/x86/psr.c:1480-1724`)

All 11 functions in this chunk remain non-guest-reachable (8 dom0-only, 3 boot-only; 0 class changes to G). No guest-reachable security vulnerabilities were found. Three dom0-only memory-safety / refcount-and-lock-corruption defects are recorded below as `code-note` leads.

---

## LEAD X44-0288-01 | xen/arch/x86/psr.c:1514 | psr_alloc_cos ignores allocation failure, leaving d->arch.psr_cos_ids NULL for psr_get_val/psr_set_val dereference (code-note)

- Kind: `code-note` (dom0-only; not a guest-reachable security issue under the Qubes OS threat model).
- Function: `psr_alloc_cos` (`xen/arch/x86/psr.c:1512-1517`) and `psr_domain_init` (`xen/arch/x86/psr.c:1519-1523`).
- Path:
  - Creation path: dom0 `do_domctl` (`xen/common/domctl.c:550`, `xsm_domctl(XSM_PRIV, d, op)`) -> `XEN_DOMCTL_createdomain` (`xen/common/domctl.c:684`) -> `domain_create` (`xen/common/domain.c:1034`) -> `arch_domain_create` (`xen/arch/x86/domain.c:902`) -> `psr_domain_init` (`xen/arch/x86/psr.c:1522`) -> `psr_alloc_cos` (`xen/arch/x86/psr.c:1514`).
  - Trigger path: dom0 `do_domctl` (`xen/common/domctl.c:550`, `XSM_PRIV`) -> `arch_do_domctl` -> `XEN_DOMCTL_psr_alloc` (`xen/arch/x86/domctl.c:1312-1378`) -> `psr_get_val` (`xen/arch/x86/psr.c:892,894`) or `psr_set_val` (`xen/arch/x86/psr.c:1382,1384,1468`).
- Defect:
  `psr_alloc_cos()` allocates `d->arch.psr_cos_ids = xzalloc_array(unsigned int, nr_sockets)` and only prints a warning on failure, returning `void`. `psr_domain_init()` also returns `void`, so `arch_domain_create()` continues and creates a live domain with `d->arch.psr_cos_ids == NULL`.

  ```c
  static void psr_alloc_cos(struct domain *d)
  {
      d->arch.psr_cos_ids = xzalloc_array(unsigned int, nr_sockets);
      if ( !d->arch.psr_cos_ids )
          printk(XENLOG_WARNING "Failed to alloc psr_cos_ids!\n");
  }
  ```

  Other PSR paths acknowledge that `d->arch.psr_cos_ids` may be `NULL` for a live domain (`psr_ctxt_switch_to` at `psr.c:791-793,802` and `psr_free_cos` at `psr.c:1485` both check `d->arch.psr_cos_ids`). However, neither `psr_get_val()` nor `psr_set_val()` checks for `NULL` before indexing `d->arch.psr_cos_ids[socket]`:

  ```c
  /* psr_get_val, xen/arch/x86/psr.c:890-895 */
  domain_lock(d);
  if ( !test_and_set_bit(d->domain_id, socket_info[socket].dom_set) )
      d->arch.psr_cos_ids[socket] = 0;

  cos = d->arch.psr_cos_ids[socket];
  domain_unlock(d);
  ```

  `psr_set_val()` has the same unchecked dereference at lines 1382, 1384, and 1468. If `xzalloc_array()` fails under Xen heap pressure, any later `XEN_DOMCTL_psr_alloc` GET or SET on that domain dereferences `NULL + socket * sizeof(unsigned int)` in hypervisor context, crashing the host. Returning `-ENOMEM` from `psr_domain_init()` to `arch_domain_create()` (or guarding `d->arch.psr_cos_ids` with `-ENOMEM` in `psr_get_val`/`psr_set_val`) prevents the NULL dereference.
- Preconditions and Qubes defaults:
  - `CONFIG_X86_PSR=y` (compiled in on Qubes r44 and r43; default `INTEL`).
  - `CONFIG_XSM` is unset (Qubes default: dummy XSM policy, so `XEN_DOMCTL_createdomain` and `XEN_DOMCTL_psr_alloc` require `XSM_PRIV`, i.e., dom0 only).
  - Xen boot parameter `psr=cat`, `psr=cdp`, or `psr=mba` must be passed so `socket_info != NULL` (`psr_alloc_feat_enabled()` is true). Qubes default: `opt_psr == 0` (no `psr=` boot parameter; Qubes does not enable PSR or invoke `libxl_psr_*`).
  - Host CPU must support Intel RDT/PQE (`cpu_has_pqe` and CPUID leaf `0x10`) so `socket_info[socket].feat_init` becomes true and `get_socket_info()` succeeds.
  - Xen heap allocation failure specifically during `psr_alloc_cos()` at domain creation, followed by a dom0 `XEN_DOMCTL_psr_alloc` call for that domain.
- Duplicate search:
  - Newest upstream tree (`QubesOS/xen` `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): `xen/arch/x86/psr.c` is byte-identical to r44; unfixed.
  - `r43` (`RELEASE-4.19.6` + Qubes patches): identical code at `xen/arch/x86/psr.c:1491-1502`, `873-878`, `1361-1366,1447`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/psr.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no hits for `psr_alloc_cos` or `psr_domain_init`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/psr.c:psr_alloc_cos` and query): `init_psr` (`psr.c:1539-1545`) handles `!socket_info` safely because `psr_alloc_feat_enabled()` checks `!!socket_info`; `pv_domain_initialise` and `alloc_domain_struct` propagate allocation errors properly.
- Ratings:
  - `defect: medium` - deterministic hypervisor NULL-pointer dereference and host crash when `psr_alloc_cos` OOM is followed by any PSR alloc domctl on that domain.
  - `trigger under Qubes defaults: low` - dom0-only (`XSM_PRIV`), requires non-default Xen boot option `psr=cat|cdp|mba`, Intel RDT/PQE server hardware, and Xen heap OOM during domain creation.
  - Confidence: high (directly verified by inspecting every dereference of `d->arch.psr_cos_ids` across `xen/`).

---

## LEAD X44-0288-02 | xen/arch/x86/psr.c:1657 | psr_cpu_fini frees socket feat_node structs without synchronizing against concurrent PSR domctl/sysctl callers and omits socket bounds check (code-note)

- Kind: `code-note` (dom0-only; not a guest-reachable security issue under the Qubes OS threat model).
- Function: `psr_cpu_fini` (`xen/arch/x86/psr.c:1646-1659`), called via `cpu_callback` (`xen/arch/x86/psr.c:1675-1677`) and calling `free_socket_resources` (`xen/arch/x86/psr.c:225-248`).
- Path:
  - Offline path: dom0 `do_sysctl(XEN_SYSCTL_cpu_hotplug)` (`xen/common/sysctl.c:45`, `XSM_PRIV`; `xen/arch/x86/sysctl.c:131,160`) or dom0 `do_platform_op(XENPF_cpu_offline)` (`xen/arch/x86/platform_hypercall.c:254`, `XSM_PRIV`; line `779`) -> `continue_hypercall_on_cpu(0, cpu_down_helper, ...)` (executes on CPU 0 after `sysctl_lock` / platform lock has been released, and without holding `domctl_lock`) -> `cpu_down(cpu)` (`xen/common/cpu.c:110-138`) -> after `stop_machine_run` returns and all other CPUs resume, `cpu_notifier_call_chain(cpu, CPU_DEAD, NULL, true)` -> `cpu_callback` (`psr.c:1677`) -> `psr_cpu_fini` (`psr.c:1658`) -> `free_socket_resources(socket)` (`psr.c:225-248`).
  - Concurrent reader/writer paths: dom0 `do_domctl(XEN_DOMCTL_psr_alloc)` (`xen/arch/x86/domctl.c:1312-1378`, holds only `domctl_lock`) -> `psr_get_val` / `psr_set_val`, or dom0 `do_sysctl(XEN_SYSCTL_psr_alloc)` (`xen/arch/x86/sysctl.c:218-274`, holds only `sysctl_lock`) -> `psr_get_info`.
- Defect:
  1. Live use-after-free and `ERR_PTR` dereference race on `CPU_DEAD`:
     When the last online CPU on a socket goes offline, `psr_cpu_fini()` calls `free_socket_resources(socket)`:

     ```c
     /* psr_cpu_fini, xen/arch/x86/psr.c:1646-1659 */
     static void psr_cpu_fini(unsigned int cpu)
     {
         unsigned int socket = cpu_to_socket(cpu);

         if ( !psr_alloc_feat_enabled() )
             return;

         if ( socket_cpumask[socket] && cpumask_empty(socket_cpumask[socket]) )
             free_socket_resources(socket);
     }
     ```

     `free_socket_resources()` (`psr.c:236-246`) frees each `info->features[i]` with `xfree()` and clears the pointer BEFORE setting `info->feat_init = false`, and then zeroes `info->cos_ref` and `info->dom_set` with no lock and no RCU grace period:

     ```c
     /* free_socket_resources, xen/arch/x86/psr.c:236-246 */
     for ( i = 0; i < ARRAY_SIZE(info->features); i++ )
     {
         xfree(info->features[i]);
         info->features[i] = NULL;
     }

     info->feat_init = false;

     memset(info->cos_ref, 0, MAX_COS_REG_CNT * sizeof(unsigned int));

     bitmap_zero(info->dom_set, DOMID_IDLE + 1);
     ```

     Because `cpu_down_helper` runs from `continue_hypercall_on_cpu()` (`xen/common/domain.c:2470-2510`), `sysctl_lock` is already unlocked (`xen/common/sysctl.c:485`), `domctl_lock` is not held, and `CPU_DEAD` runs after `stop_machine_run()` has returned. Meanwhile, none of `psr_get_info()`, `psr_get_val()`, or `psr_set_val()` acquires `get_cpu_maps()` (`cpu_add_remove_lock`) or any lock held by `free_socket_resources()`. Consequently:
     - A concurrent `psr_get_info()`, `psr_get_val()`, or `psr_set_val()` (including `gather_val_array`, `insert_val_into_array`, `find_cos`, `fits_cos_max`, `pick_avail_cos`) can read a `struct feat_node *` pointer from `info->features[i]` and dereference freed memory after `xfree()` (hypervisor use-after-free).
     - If `info->feat_init` transitions to `false` between `psr_set_val()` line 1353 and `write_psr_msrs()` line 1321, `write_psr_msrs()` calls `get_socket_info(socket)` without checking `IS_ERR(info)` and immediately dereferences `info->features[feat_type]->cos_max` (`psr.c:1329`) on `ERR_PTR(-ENOENT)` (and `do_write_psr_msrs()` at lines 1276-1285 likewise omits an `IS_ERR(sock_info)` check).

  2. Latent out-of-bounds read on `CPU_UP_CANCELED` (`psr.c:1648,1657`):
     `cpu_callback` wires `case CPU_UP_CANCELED:` (`psr.c:1675`) to `psr_cpu_fini(cpu)`. `psr_cpu_fini()` reads `socket = cpu_to_socket(cpu)` and indexes `socket_cpumask[socket]` without checking `socket < nr_sockets` or `cpu_data[cpu].apicid != BAD_APICID` (contrast `cpu_smpboot_free()` at `xen/arch/x86/smpboot.c:983-988`, which explicitly guards `c[cpu].apicid != BAD_APICID` because an unidentified CPU has `phys_proc_id == XEN_INVALID_SOCKET_ID == ~0U`). If `CPU_UP_CANCELED` were delivered to `psr`'s `cpu_callback` before `identify_cpu()` ran on `cpu`, `socket_cpumask[~0U]` would read 32 GiB out of bounds and crash Xen. In r44 today this second defect is masked: `psr.c`'s `cpu_nfb` is the only CPU notifier with `.priority = -1` (all other 24 x86/common/driver CPU notifiers have priority `>= 0`), placing it strictly last in `cpu_chain`, and `cpu_up()` (`xen/common/cpu.c:166-182`) passes the post-`CPU_UP_PREPARE` cursor `nb` (which points to the last notifier) directly to `CPU_UP_CANCELED` without resetting `nb = NULL`, so `notifier_call_chain()` begins reverse traversal at `nb->prev` and skips `psr`'s `cpu_nfb`.
- Preconditions and Qubes defaults:
  - `CONFIG_X86_PSR=y`, `CONFIG_SYSCTL=y`, `# CONFIG_XSM is not set` (dummy XSM: `XEN_SYSCTL_cpu_hotplug`, `XENPF_cpu_offline`, `XEN_SYSCTL_psr_alloc`, and `XEN_DOMCTL_psr_alloc` are all `XSM_PRIV`, dom0 only).
  - Xen boot parameter `psr=cat`, `psr=cdp`, or `psr=mba` (Qubes default: `opt_psr == 0`, PSR disabled).
  - Multi-socket Intel RDT/PQE system (`nr_sockets >= 2`, because CPU 0 on socket 0 cannot be offlined at `xen/common/cpu.c:118`).
  - Concurrent dom0 offline of the last CPU on a secondary socket and dom0 PSR domctl/sysctl targeting that socket.
- Duplicate search:
  - Newest upstream tree (`QubesOS/xen` `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): byte-identical to r44; unfixed.
  - `r43` (`RELEASE-4.19.6` + Qubes patches): identical code in `psr_cpu_fini` (`1631-1644`), `cpu_callback` (`1646-1667`), `free_socket_resources` (`221-244`), and `write_psr_msrs` (`1296-1323`).
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/psr.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no hits for `psr_cpu_fini` or `free_socket_resources`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/psr.c:psr_cpu_fini`): `cpu_smpboot_free` (`xen/arch/x86/smpboot.c:988`) properly checks `c[cpu].apicid != BAD_APICID`; HVM `svm_cpu_dead`/`vmx_cpu_dead` only free per-CPU state for the already-dead CPU.
- Ratings:
  - `defect: high` - unsynchronized `xfree` of `struct feat_node` while concurrent hypercall paths dereference it (hypervisor use-after-free and `ERR_PTR(-ENOENT)` dereference), plus a latent `socket_cpumask[~0U]` OOB read on `CPU_UP_CANCELED`.
  - `trigger under Qubes defaults: low` - dom0-only (`XSM_PRIV`), requires non-default `psr=cat|cdp|mba`, multi-socket Intel RDT/PQE hardware, and concurrent dom0 CPU offline + PSR domctl/sysctl.
  - Confidence: high (verified locking across `do_sysctl`, `do_domctl`, `continue_hypercall_on_cpu`, `cpu_down`, and `psr.c`).

---

## LEAD X44-0288-03 | xen/arch/x86/psr.c:1495 | psr_free_cos ignores cleared dom_set bit after socket offline, causing cos_ref underflow and ref_lock re-init race with psr_cpu_init (code-note)

- Kind: `code-note` (dom0-only; not a guest-reachable security issue under the Qubes OS threat model).
- Function: `psr_free_cos` (`xen/arch/x86/psr.c:1481-1510`) and `psr_cpu_init` (`xen/arch/x86/psr.c:1591`).
- Path:
  - Setup path: dom0 sets a non-zero COS for domain `d` on secondary socket `s >= 1` via `XEN_DOMCTL_psr_alloc` (`xen/arch/x86/domctl.c:1319-1347`, `XSM_PRIV`) -> `psr_set_val` (`psr.c:1381,1454,1468`), setting bit `d->domain_id` in `socket_info[s].dom_set`, incrementing `socket_info[s].cos_ref[cos]`, and storing `d->arch.psr_cos_ids[s] = cos`.
  - Socket offline path: dom0 offlines all CPUs on socket `s` via `XEN_SYSCTL_cpu_hotplug` / `XENPF_cpu_offline` (`XSM_PRIV`) or ACPI S3 suspend `XENPF_enter_acpi_sleep` (`xen/arch/x86/platform_hypercall.c:502`, `XSM_PRIV` -> `disable_nonboot_cpus` at `xen/arch/x86/acpi/power.c:196`) -> `cpu_down` -> `CPU_DEAD` -> `psr_cpu_fini` -> `free_socket_resources(s)` (`psr.c:244-246`), which zeroes `socket_info[s].cos_ref[]` and `socket_info[s].dom_set` without clearing `d->arch.psr_cos_ids[s]`.
  - Destroy path: dom0 `XEN_DOMCTL_destroydomain` (`XSM_PRIV`) -> `domain_kill` -> `put_domain` -> `domain_destroy` -> RCU callback `complete_domain_destroy` (`xen/common/domain.c:1510`) -> `arch_domain_destroy` (`xen/arch/x86/domain.c:981`) -> `psr_domain_free` (`psr.c:1528`) -> `psr_free_cos(d)` (`psr.c:1481-1510`).
- Defect:
  `psr_ctxt_switch_to()` (`psr.c:801`), `psr_get_val()` (`psr.c:891`), and `psr_set_val()` (`psr.c:1381`) all use `info->dom_set` to detect that a socket was reset by `free_socket_resources()` and treat `d->arch.psr_cos_ids[socket]` as 0 when the domain's bit in `dom_set` is clear. `psr_free_cos()` fails to do so:

  ```c
  /* psr_free_cos, xen/arch/x86/psr.c:1491-1506 */
  for ( socket = 0; socket < nr_sockets; socket++ )
  {
      struct psr_socket_info *info = socket_info + socket;

      clear_bit(d->domain_id, info->dom_set);

      /* cos 0 is default one which does not need be handled. */
      cos = d->arch.psr_cos_ids[socket];
      if ( cos == 0 )
          continue;

      spin_lock(&info->ref_lock);
      ASSERT(info->cos_ref[cos]);
      info->cos_ref[cos]--;
      spin_unlock(&info->ref_lock);
  }
  ```

  Two defects follow:
  1. Unconditional `cos_ref[cos]--` after socket offline:
     `clear_bit()` discards whether the domain's bit was set in `info->dom_set`. If `d` is destroyed while socket `s` is offline, or after socket `s` comes back online (e.g., after S3 resume) without an intervening `psr_get_val`/`psr_set_val` call for `d` on socket `s`, `d->arch.psr_cos_ids[s]` is still non-zero while `info->cos_ref[cos]` was zeroed to `0` by `free_socket_resources(s)`. In debug builds `ASSERT(info->cos_ref[cos])` crashes Xen; in release builds (`# CONFIG_DEBUG is not set`, Qubes default), `info->cos_ref[cos]--` underflows `0` to `UINT_MAX` (`0xffffffff`), permanently leaking that COS slot. Worse, if socket `s` came back online and another domain `d2` was assigned `cos` (`cos_ref[cos] == 1`), destroying `d` silently decrements `d2`'s active refcount to `0`, allowing `pick_avail_cos()` to reuse `cos` and overwrite its MSRs while `d2` still uses it, and later underflowing `cos_ref[cos]` when `d2` is destroyed.
  2. Unsynchronized `spin_lock(&info->ref_lock)` vs `spin_lock_init(&info->ref_lock)` and `memset(info->cos_ref, 0)`:
     `psr_free_cos()` runs from an RCU callback without `get_cpu_maps()` and without checking `info->feat_init`. While socket `s` is coming back online (`CPU_STARTING`), `psr_cpu_init()` (`psr.c:1591`) calls `spin_lock_init(&info->ref_lock)` unconditionally when `!info->feat_init`, which can re-initialize `info->ref_lock` while `psr_free_cos()` holds it on another CPU. Similarly, `free_socket_resources()` (`psr.c:244`) runs `memset(info->cos_ref, 0, ...)` without holding `info->ref_lock`. (Note: `cpu_hotplug_begin()` calls `rcu_barrier()` only before taking `cpu_add_remove_lock`, which does not prevent new `complete_domain_destroy` RCU callbacks from being queued and executed while `cpu_up()`/`cpu_down()` is in progress.)
- Preconditions and Qubes defaults:
  - `CONFIG_X86_PSR=y`, `# CONFIG_XSM is not set` (dummy XSM: dom0 only), `# CONFIG_DEBUG is not set` (Qubes ships release Xen, so the `ASSERT` is compiled out and `cos_ref[cos]--` underflows).
  - Xen boot parameter `psr=cat`, `psr=cdp`, or `psr=mba` (Qubes default: `opt_psr == 0`, PSR disabled).
  - Multi-socket Intel RDT/PQE system (`nr_sockets >= 2`).
  - Dom0 sets a non-zero COS on a secondary socket for a domain, then offlines that socket (or performs ACPI S3 suspend/resume), and later destroys that domain.
- Duplicate search:
  - Newest upstream tree (`QubesOS/xen` `dev-qubes` HEAD `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`): byte-identical to r44; unfixed.
  - `r43` (`RELEASE-4.19.6` + Qubes patches): identical code at `xen/arch/x86/psr.c:1460-1489` and `1576`.
  - `xsa-history.tsv`: no XSAs listed for `xen/arch/x86/psr.c`.
  - Tracker (`/srv/qubes-lab/tracker`): no hits for `psr_free_cos` or `psr_cpu_init`.
  - Variants (`xenidx.py similar r44:xen/arch/x86/psr.c:psr_free_cos`): `psr_ctxt_switch_to` (801), `psr_get_val` (891), and `psr_set_val` (1381) all properly test `info->dom_set` before trusting `d->arch.psr_cos_ids[socket]`; only `psr_free_cos` omits the check.
- Ratings:
  - `defect: medium` - deterministic COS refcount underflow / debug ASSERT crash / live COS slot aliasing after multi-socket offline or S3 suspend-resume, plus concurrent `spin_lock_init` race with `psr_cpu_init`.
  - `trigger under Qubes defaults: low` - dom0-only (`XSM_PRIV`), requires non-default `psr=cat|cdp|mba`, multi-socket Intel RDT/PQE hardware, dom0 COS assignment on a secondary socket, and socket offline or S3 suspend before domain teardown.
  - Confidence: high (verified every reference to `psr_cos_ids`, `dom_set`, `cos_ref`, and `ref_lock` across `xen/`).
