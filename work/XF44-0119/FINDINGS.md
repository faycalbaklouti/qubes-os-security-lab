# Findings — Chunk X44-0119 (r44)

## LEAD X44-0119-01 | xen/arch/x86/mm/p2m-basic.c:134 | p2m_init frees hostp2m before p2m_teardown_nestedp2m unlinks nested_p2m->np2m_list (heap UAF write)

- **Path from attacker to line:**
  1. `do_domctl()` (`xen/common/domctl.c:550`, `XEN_DOMCTL_createdomain`, gated by `xsm_domctl(XSM_PRIV, ...)`, dom0 only)
  2. `domain_create()` (`xen/common/domain.c:900` sets `d->nr_altp2m = config->altp2m.nr`)
  3. `arch_domain_create()` (`xen/arch/x86/domain.c:877`)
  4. `paging_domain_init()` (`xen/arch/x86/mm/paging.c:620`)
  5. `p2m_init()` (`xen/arch/x86/mm/p2m-basic.c:111-139`):
     - `p2m_init_hostp2m(d)` (`p2m-basic.c:115`) allocates `hostp2m` via `xzalloc(struct p2m_domain)` (`p2m-basic.c:53`) and initializes `hostp2m->np2m_list` (`nested.c:19`).
     - `p2m_init_nestedp2m(d)` (`p2m-basic.c:124`) allocates `MAX_NESTEDP2M` (10) nested `p2m_domain` structs and links each into `hostp2m->np2m_list` via `list_add(&p2m->np2m_list, &p2m_get_hostp2m(d)->np2m_list)` (`xen/arch/x86/mm/nested.c:42`).
     - `p2m_init_altp2m(d)` (`p2m-basic.c:131`, called when `hvm_altp2m_supported()`) fails with `-ENOMEM` (`xen/arch/x86/mm/altp2m.c:134-144`).
     - Error path executes `p2m_teardown_hostp2m(d)` (`p2m-basic.c:134`) before `p2m_teardown_nestedp2m(d)` (`p2m-basic.c:135`).

- **What goes wrong (quoted code):**
  ```c
  /* xen/arch/x86/mm/nested.c:42 */
  list_add(&p2m->np2m_list, &p2m_get_hostp2m(d)->np2m_list);

  /* xen/arch/x86/mm/p2m-basic.c:131-136 */
  rc = hvm_altp2m_supported() ? p2m_init_altp2m(d) : 0;
  if ( rc )
  {
      p2m_teardown_hostp2m(d);
      p2m_teardown_nestedp2m(d);
  }

  /* xen/arch/x86/mm/nested.c:53-61 */
  for ( i = 0; i < MAX_NESTEDP2M; i++ )
  {
      if ( !d->arch.nested_p2m[i] )
          continue;
      p2m = d->arch.nested_p2m[i];
      list_del(&p2m->np2m_list);
      p2m_free_one(p2m);
      d->arch.nested_p2m[i] = NULL;
  }
  ```
  - `shown` (**Heap use-after-free write**): `p2m_teardown_hostp2m(d)` (`p2m-basic.c:99-109`) calls `p2m_free_one(hostp2m)` -> `xfree(hostp2m)` and sets `d->arch.p2m = NULL`. Immediately afterward, `p2m_teardown_nestedp2m(d)` (`nested.c:58`) calls `list_del(&p2m->np2m_list)`. Because `d->arch.nested_p2m[0]->np2m_list.next` and `d->arch.nested_p2m[MAX_NESTEDP2M - 1]->np2m_list.prev` point to `&hostp2m->np2m_list`, `list_del()` (`xen/include/xen/list.h:181-188`) executes `__list_del(entry->prev, entry->next)`, writing `next->prev = prev` and `prev->next = next` directly into the already-freed `hostp2m` xenheap object.
  - `shown` (**Debug assertion / crash**): On debug builds where `xfree()` poisons freed memory, `ASSERT(entry->next->prev == entry)` / `ASSERT(entry->prev->next == entry)` (`list.h:183-184`) triggers immediately.
  - `inferred` (**Heap corruption if reallocated**): On release builds, if another CPU allocates the freed `hostp2m` slab slot between `p2m-basic.c:134` and `nested.c:58`, `list_del()` corrupts the newly allocated xenheap object at the offset of `struct p2m_domain.np2m_list`.
  - Contrast `p2m_final_teardown()` (`p2m-basic.c:206-210`), which uses the safe order: `p2m_teardown_nestedp2m(d)` before `p2m_teardown_hostp2m(d)`.

- **Preconditions under Qubes defaults (and unknowns):**
  - Only dom0 (`XSM_PRIV`) can invoke `XEN_DOMCTL_createdomain`. No untrusted qube, stub domain, or driver domain can call it directly (trusted dom0/toolstack per threat model; reported as a clear defect).
  - In `r44`, `p2m_init_altp2m(d)` only allocates non-zero memory (and thus can return `-ENOMEM`) when `hvm_altp2m_supported()` is true (Intel VMX) AND `d->nr_altp2m > 0`. Under Qubes defaults, `altp2m` is disabled so `d->nr_altp2m == 0` (`tools/libs/light/libxl_create.c:485-492`), and `xvzalloc_array(struct p2m_domain *, 0)` returns `ZERO_BLOCK_PTR` (non-NULL), so `p2m_init_altp2m()` succeeds without allocating.
  - In `r43` (Xen 4.19.6, Qubes OS 4.3.2), `p2m_init_altp2m(d)` runs unconditionally for every HVM/PVH domain and always allocates `MAX_ALTP2M` (10) `p2m_domain` structs (`r43/xen/arch/x86/mm/altp2m.c:125-136`) even with `altp2m` disabled, so xenheap OOM during any HVM/PVH qube creation hits this UAF on Qubes 4.3.2.
  - Unknowns: none in the Xen code path.

- **Decisive observation for a lab test:**
  - Inject an allocation failure in `p2m_init_altp2m()` during creation of an HVM/PVH domain (in `r44` with `altp2m_count > 0` on Intel VMX, or in `r43` on any HVM/PVH domain) on a build with xenheap free-poisoning or `CONFIG_DEBUG=y`. Observe `list_del()` at `nested.c:58` tripping `ASSERT(entry->next->prev == entry)` or writing pointers into the freed `hostp2m` slab before fixing the teardown order, and clean `-ENOMEM` rollback with zero writes to freed memory after swapping lines `p2m-basic.c:134` and `135`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed. `git blame -L 130,139 xen/arch/x86/mm/p2m-basic.c` shows lines 132-136 date back to `e2b2ff67795` (2022-04-08, moved from `p2m.c`), and line 131 was last touched by `5e1a1ef4eb5` (2024-07-24) without fixing the teardown order.
  - `xsa-history.tsv`: `p2m-basic.c` lists only `XSA-410` (`1df52a270225`, `p2m_teardown` `remove_root` and `arch_acquire_resource_check`), unrelated to `p2m_init`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding or mention of `p2m_init` / `p2m_teardown_nestedp2m` / `p2m_teardown_hostp2m` teardown-order UAF.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/mm/p2m-basic.c:128-136`) has the exact same bug, and is broader in reach because `r43` calls `p2m_init_altp2m(d)` unconditionally for every HVM/PVH domain (`MAX_ALTP2M = 10` allocations even when altp2m is disabled).

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/p2m-basic.c:p2m_init`:
    - `p2m_final_teardown` (`p2m-basic.c:196-211`): checked, tears down `altp2m` -> `nestedp2m` -> `hostp2m` in safe order.
    - `p2m_init_nestedp2m` (`nested.c:25-46`): checked, calls `p2m_teardown_nestedp2m(d)` while `hostp2m` is still live.
    - `p2m_init_altp2m` (`altp2m.c:125-151`): checked, `altp2m` does not link into `hostp2m->np2m_list`, unwinds via `p2m_teardown_altp2m(d)`.
    - `p2m_init_hostp2m` (`p2m-basic.c:81-97`) and `p2m_init_one` (`p2m-basic.c:51-70`): checked, clean rollback.
  - `xenidx.py query --tree r44 "error path teardown frees parent structure before child unlinks list"`:
    - Checked `p2m_teardown` (`p2m-basic.c:148-194`) and `hap_teardown` (`hap.c:578-642`): no parent-before-child list unlink UAF.

- **Optional features / modes / Qubes defaults:**
  - `altp2m_count` (`config->altp2m.nr`, required `> 0` in `r44`, not required in `r43`): Qubes default is `0` (`LIBXL_ALTP2M_MODE_DISABLED` -> `b_info->altp2m_count = 0` in `tools/libs/light/libxl_create.c:485-492`; `qubes-core-admin/templates/libvirt/xen.xml` does not enable altp2m). Guest cannot change it (`XEN_DOMCTL_createdomain` is `XSM_PRIV`).
  - Intel VMX (`hvm_altp2m_supported()`, required in `r44`, not required in `r43`): hardware property; guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional heap use-after-free write into freed `hostp2m` on the `p2m_init_altp2m()` error path.
  - `trigger under Qubes defaults: low` — Only dom0 (`XSM_PRIV`) can invoke `domain_create()`, and it additionally requires xenheap OOM during `p2m_init_altp2m()` (plus non-default `nr_altp2m > 0` on `r44`).

---

## LEAD X44-0119-02 | xen/arch/x86/mm/mem_access.c:391 | p2m_set_mem_access_multi calls copy_from_guest_offset under altp2m lock (order 40), triggering _check_lock_level BUG() for non-control HVM/PVH callers

- **Path from attacker to line:**
  1. Non-control HVM/PVH caller domain `C` (`!is_control_domain(C)`, `C != d`, e.g., an HVM/PVH stub domain with `C->target == d`) invokes `__HYPERVISOR_hvm_op` (`op = HVMOP_altp2m`, `a.cmd = HVMOP_altp2m_set_mem_access_multi`, `a.domain = d`, `view != 0`, `nr >= 1`).
  2. `do_hvm_op()` -> `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4557,4633,4807-4833`) (or `compat_altp2m_op()` `hvm.c:4954-5001` for 32-bit compat HVM callers).
  3. `xsm_hvm_altp2mhvm_op()` (`xen/include/xsm/dummy.h:562-580`) passes `XSM_DM_PRIV` (for `XEN_ALTP2M_external` / `XEN_ALTP2M_limited`) or `XSM_TARGET` (for `XEN_ALTP2M_mixed`).
  4. `p2m_set_mem_access_multi()` (`xen/arch/x86/mm/mem_access.c:361-422`):
     - Acquires `p2m_lock(p2m)` (`mem_access.c:381`, `MM_LOCK_ORDER_p2m = 16`).
     - Acquires `p2m_lock(ap2m)` (`mem_access.c:383`, `MM_LOCK_ORDER_altp2m = 40`, setting `this_cpu(mm_lock_level) = 40`).
     - Calls `copy_from_guest_offset(&gfn_l, pfn_list, start, 1)` (`mem_access.c:391`).
  5. `copy_from_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3482`) -> `hvm_copy_from_guest_linear()` -> `__hvm_copy()` (`hvm.c:3359`) -> `hvm_translate_get_page()` -> `hap_gva_to_gfn()` -> `p2m_get_page_from_gfn(C->hostp2m, ...)` (`xen/arch/x86/mm/p2m.c:394-397`).
  6. Because `C != d`, `p2m_locked_by_me(C->hostp2m)` is false, so `p2m_read_lock(C->hostp2m)` -> `_mm_read_lock(C, &C->hostp2m->lock, MM_LOCK_ORDER_p2m)` (`mm-locks.h:158`) -> `_check_lock_level(C, 16)` (`mm-locks.h:61-70`).

- **What attacker controls and what goes wrong (quoted code):**
  ```c
  /* xen/arch/x86/mm/mem_access.c:381-396 */
  p2m_lock(p2m);
  if ( ap2m )
      p2m_lock(ap2m);

  while ( start < nr )
  {
      p2m_access_t a;
      uint8_t access;
      uint64_t gfn_l;

      if ( copy_from_guest_offset(&gfn_l, pfn_list, start, 1) ||
           copy_from_guest_offset(&access, access_list, start, 1) )
      {
          rc = -EFAULT;
          break;
      }

  /* xen/arch/x86/mm/mm-locks.h:50-70 */
  static inline int _lock_level(const struct domain *d, int l)
  {
      ASSERT(l <= MM_LOCK_ORDER_MAX);

      return l + (d && is_control_domain(d) ? MM_LOCK_ORDER_MAX : 0);
  }

  static inline void _check_lock_level(const struct domain *d, int l)
  {
      int lvl = _lock_level(d, l);

      if ( unlikely(_get_lock_level() > lvl) )
      {
          printk("mm locking order violation: %i > %i\n", _get_lock_level(), lvl);
          BUG();
      }
  }
  ```
  - `shown` (**Host crash via `BUG()` on release builds**): Caller `C` passes any valid active altp2m `view != 0` and `nr >= 1` targeting remote domain `d`. `p2m_lock(ap2m)` raises `this_cpu(mm_lock_level)` to `40` (`MM_LOCK_ORDER_altp2m`). `copy_from_guest_offset()` then walks `C`'s guest linear address `pfn_list`, acquiring `p2m_read_lock(C->hostp2m)` at `MM_LOCK_ORDER_p2m` (`16`). Because `_lock_level()` (`mm-locks.h:54`) adds the `+MM_LOCK_ORDER_MAX` (`+64`) bias only when `is_control_domain(C)` is true, `_lock_level(C, 16)` returns `16` for any non-control domain (including a device-model stub domain or XSM-delegated introspection domain). `_check_lock_level()` sees `40 > 16`, logs `mm locking order violation: 40 > 16`, and executes `BUG()` (`mm-locks.h:68`), crashing the host hypervisor.
  - `shown` (**Also applies to 32-bit compat HVM callers**): `compat_altp2m_op()` (`hvm.c:4979-5001`) copies only the top-level `xen_hvm_altp2m_op` struct into `COMPAT_ARG_XLAT_VIRT_BASE`; `pfn_list` and `access_list` remain guest linear addresses that trigger `copy_from_user_hvm()` -> `p2m_read_lock(C->hostp2m)`.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX (`hvm_altp2m_supported()`) and `HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled` (`external`, `limited`, or `mixed`) with `d->nr_altp2m > 0` and `altp2m_active(d)` enabled on target domain `d` (dom0 `XSM_PRIV` setup; off under Qubes defaults).
  - Requires the calling domain `C` (`C != d`, `!is_control_domain(C)`) to be an HVM/PVH domain (`paging_mode_translate(C)`) authorized by `xsm_hvm_altp2mhvm_op()` (e.g., a PVH/HVM stub domain with `C->target == d`, or a non-dom0 HVM/PVH introspection domain under XSM/Flask). Under Qubes defaults, stub domains are PV64 (`tools/libs/light/libxl_dm.c:2070`), so their `copy_from_guest_offset()` uses PV guest copy without taking a caller p2m lock.
  - Unknowns: none in the Xen code path.

- **Decisive observation for a lab test:**
  - On an Intel VMX host, configure target HVM domain `d` with `altp2m=external` (or `limited`/`mixed`) and an active altp2m view `1`, and invoke `HVMOP_altp2m_set_mem_access_multi` (`view = 1`, `nr = 1`) targeting `d` from a non-dom0 PVH/HVM domain `C` with `XSM_DM_PRIV` on `d`. Observe Xen crashing with `mm locking order violation: 40 > 16` and `BUG()` at `mm-locks.h:68` before a fix, and succeeding without a lock-order violation after copying guest array elements outside `p2m_lock(ap2m)` (or before taking target p2m locks).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed. `git blame -L 380,405 xen/arch/x86/mm/mem_access.c` shows lines 381-396 unchanged since `a43a9ce34b0` (2016-12-09).
  - `xsa-history.tsv`: `mem_access.c` has no XSA entries; `mm-locks.h` lists only `XSA-453` (speculative lock hardening).
  - Tracker grep (`/srv/qubes-lab/tracker`): `XF44-0038` reported `do_altp2m_op` `int rc` truncation (`X44-0038-05`) and `compat_altp2m_op` double fetch (`X44-0038-07`); no existing finding covers the `p2m_set_mem_access_multi` `copy_from_guest_offset` under `p2m_lock(ap2m)` lock-order `BUG()`.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/mm/mem_access.c:414-429`, `mm-locks.h:50-70`) has the exact same code and bug.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/mem_access.c:p2m_set_mem_access_multi`:
    - `p2m_set_mem_access` (`mem_access.c:305-359`): takes scalar `gfn`/`access`, does not call `copy_from_guest`.
    - `p2m_set_suppress_ve_multi` (`altp2m.c:666-725`): takes already-copied `struct xen_hvm_altp2m_suppress_ve_multi *sve`, does not call `copy_from_guest` under `p2m_lock(ap2m)`.
    - `p2m_change_altp2m_gfn` (`altp2m.c:521-573`): no `copy_from_guest`.
  - `xenidx.py query --tree r44 "copy_from_guest_offset called while holding p2m_lock or altp2m lock"`:
    - Checked all `copy_from_guest`/`copy_to_guest` calls in `xen/arch/x86/mm/`: `hap_track_dirty_vram` (`hap.c:133`) releases `paging_lock(d)` at `hap.c:96,119` before `copy_to_guest`; `paging.c:500` is dom0-only `XEN_DOMCTL_SHADOW_OP` (`XSM_PRIV`); `mem_paging.c:386` is not built (`!CONFIG_MEM_PAGING`). `p2m_set_mem_access_multi` is the unique guest/stubdom-reachable `copy_from_guest` under `p2m_lock(ap2m)`.

- **Optional features / modes / Qubes defaults:**
  - `HVM_PARAM_ALTP2M` (`altp2m` mode): Qubes default is `XEN_ALTP2M_disabled` (`0`), from `tools/libs/light/libxl_x86.c:831` and `libxl_create.c:485-492,715`; `qubes-core-admin/templates/libvirt/xen.xml` never enables altp2m. Guest cannot enable it (`xsm_hvm_param_altp2mhvm` requires `XSM_PRIV`, `xen/include/xsm/dummy.h:555-560`).
  - Stub domain type: Qubes default is PV64 Linux stubdom (`tools/libs/light/libxl_dm.c:2070` `dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV;`, `qubes-core-admin/templates/libvirt/xen.xml:195-202`, `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch`). Guest cannot change stubdom type.

- **Ratings:**
  - `defect: high` — Deterministic host `BUG()` crash via mm lock-order violation (`40 > 16`) when a non-control HVM/PVH domain calls `HVMOP_altp2m_set_mem_access_multi` with `view != 0`.
  - `trigger under Qubes defaults: low` — Blocked by two Qubes defaults: `HVM_PARAM_ALTP2M` is disabled (requires dom0 `XSM_PRIV`) and Qubes stub domains are PV64 rather than HVM/PVH.

---

## LEAD X44-0119-03 | xen/arch/x86/mm/mem_access.c:325 | p2m_set_mem_access and p2m_set_mem_access_multi use hostp2m instead of ap2m for default_access reads and updates when altp2m_idx != 0

- **Path from attacker to line:**
  1. Caller authorized by `xsm_hvm_altp2mhvm_op()` invokes `__HYPERVISOR_hvm_op` (`op = HVMOP_altp2m`) with `a.cmd = HVMOP_altp2m_set_mem_access` (`view != 0`, `gfn = INVALID_GFN` (`~0ULL`) or `access = XENMEM_access_default`) or `HVMOP_altp2m_set_mem_access_multi` (`view != 0`, `access_list[i] = XENMEM_access_default`).
  2. `do_hvm_op()` -> `do_altp2m_op()` (`xen/arch/x86/hvm/hvm.c:4792-4833`) -> `p2m_set_mem_access()` (`xen/arch/x86/mm/mem_access.c:305-359`) or `p2m_set_mem_access_multi()` (`mem_access.c:361-422`).

- **What attacker controls and what goes wrong (quoted code):**
  ```c
  /* xen/arch/x86/mm/mem_access.c:309-333 */
  struct p2m_domain *p2m = p2m_get_hostp2m(d), *ap2m = NULL;
  ...
  if ( altp2m_idx )
  {
      if ( !altp2m_is_eptp_valid(d, altp2m_idx) )
          return -EINVAL;

      ap2m = d->arch.altp2m_p2m[array_index_nospec(altp2m_idx, d->nr_altp2m)];
  }

  if ( !xenmem_access_to_p2m_access(p2m, access, &a) )
      return -EINVAL;

  /* If request to set default access. */
  if ( gfn_eq(gfn, INVALID_GFN) )
  {
      p2m->default_access = a;
      return 0;
  }

  /* xen/arch/x86/mm/mem_access.c:398 (in p2m_set_mem_access_multi) */
  if ( !xenmem_access_to_p2m_access(p2m, access, &a) )
  ```
  - `shown` (**Wrong p2m mutated on `INVALID_GFN`**): `do_altp2m_op()` (`hvm.c:4799-4805`) forwards `a.u.mem_access.gfn` directly to `p2m_set_mem_access()` without rejecting `INVALID_GFN` (`~0ULL`). When `altp2m_idx != 0` (`ap2m != NULL`) and `gfn == INVALID_GFN`, line 331 writes `p2m->default_access = a` (mutating the host p2m's `default_access` without holding `p2m_lock`) instead of `ap2m->default_access`, leaving the target altp2m view's `default_access` unchanged. By contrast, `p2m_get_mem_access()` (`mem_access.c:440,444`) reassigns `p2m = d->arch.altp2m_p2m[altp2m_idx]` and reads `ap2m->default_access` when `gfn == INVALID_GFN`.
  - `shown` (**Wrong p2m consulted for `XENMEM_access_default`**): Both `p2m_set_mem_access()` (`mem_access.c:325`) and `p2m_set_mem_access_multi()` (`mem_access.c:398`) pass `p2m` (always `hostp2m`) instead of `ap2m ?: p2m` to `xenmem_access_to_p2m_access()` (`xen/arch/x86/mm/p2m.c:2248-2250`), so passing `XENMEM_access_default` for an altp2m view applies `hostp2m->default_access` instead of `ap2m->default_access`.

- **Preconditions under Qubes defaults (and unknowns):**
  - Requires Intel VMX (`hvm_altp2m_supported()`) and `HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled` with an active altp2m view (`view != 0`), which requires dom0 `XSM_PRIV` setup and is disabled under Qubes defaults.
  - Note: any caller authorized for `HVMOP_altp2m_set_mem_access` on `view != 0` can also pass `view = 0` to modify hostp2m directly, so this is a functional/state-confusion bug rather than a privilege boundary crossing.
  - Unknowns: none in the Xen code path.

- **Decisive observation for a lab test:**
  - On an altp2m-enabled HVM domain with view `1` created with `hvmmem_default_access = XENMEM_access_rx` while `hostp2m->default_access` is `XENMEM_access_rwx`, call `HVMOP_altp2m_set_mem_access(view = 1, gfn = ~0ULL, access = XENMEM_access_r)` followed by `HVMOP_altp2m_get_mem_access(view = 0, gfn = ~0ULL)` and `HVMOP_altp2m_get_mem_access(view = 1, gfn = ~0ULL)`. Observe view `0` (hostp2m) changing to `r` while view `1` stays `rx`, and `HVMOP_altp2m_set_mem_access(view = 1, gfn = G, access = XENMEM_access_default)` applying `hostp2m`'s default instead of view `1`'s `default_access`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed. `git blame -L 324,334 xen/arch/x86/mm/mem_access.c` and `398` show lines unchanged since `a43a9ce34b0` (2016-12-09).
  - `xsa-history.tsv`: no XSA entries for `mem_access.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing finding covering `default_access` targeting `hostp2m` instead of `ap2m`.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/mm/mem_access.c:358-366,431`) has the exact same code and bug.

- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/arch/x86/mm/mem_access.c:p2m_set_mem_access` and `xenidx.py query --tree r44 "set default_access on host p2m instead of altp2m view"`:
    - `p2m_get_mem_access` (`mem_access.c:424-445`): correctly reassigns `p2m` to `ap2m` before `_p2m_get_mem_access()`.
    - `p2m_set_mem_access_multi` (`mem_access.c:398`): shares the `xenmem_access_to_p2m_access(p2m, ...)` variant (included in this lead).
    - `p2m_init_next_altp2m` (`altp2m.c:430`): intentionally passes `hostp2m` when creating a new altp2m view whose own `default_access` is not yet set (`p2m_activate_altp2m` sets `p2m->default_access = a` at `altp2m.c:389`).

- **Optional features / modes / Qubes defaults:**
  - `HVM_PARAM_ALTP2M` (`altp2m` mode): Qubes default is `XEN_ALTP2M_disabled` (`0`), from `tools/libs/light/libxl_x86.c:831` and `libxl_create.c:485-492,715`; `qubes-core-admin/templates/libvirt/xen.xml` never enables altp2m. Guest cannot enable it (`xsm_hvm_param_altp2mhvm` requires `XSM_PRIV`, `xen/include/xsm/dummy.h:555-560`).

- **Ratings:**
  - `defect: medium` — Clear logic bug: `p2m_set_mem_access()` mutates `hostp2m->default_access` instead of `ap2m->default_access` on `INVALID_GFN` and both `p2m_set_mem_access*` functions resolve `XENMEM_access_default` against `hostp2m` instead of `ap2m`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `HVM_PARAM_ALTP2M` is disabled (dom0 `XSM_PRIV` only), and does not cross a privilege boundary even when enabled.
