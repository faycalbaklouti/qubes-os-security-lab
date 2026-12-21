# Findings — X43-0020 (`xen/arch/x86/hvm/hvm.c:4247-5460`, tree `r43`)

## LEAD X43-0020-01 | xen/arch/x86/hvm/hvm.c:5061 | hvmop_get_mem_type calls get_gfn_query_unlocked without p2m lock or d->is_dying check

- **Attacker path:**
  1. PV64 stub domain (targeting its HVM domain `d`) or an HVM/PVH qube (targeting `DOMID_SELF`) invokes `__HYPERVISOR_hvm_op(HVMOP_get_mem_type, arg)` -> `xen/include/hypercall-defs.c:274` -> `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5120-5123`) -> `hvmop_get_mem_type()` (`xen/arch/x86/hvm/hvm.c:5033-5086`).
  2. `hvmop_get_mem_type()` locks `d = rcu_lock_domain_by_any_id(a.domid)` (`hvm.c:5044`, succeeds on `DOMDYING_dying` domains while `d` remains in `domain_hash`), passes `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (`hvm.c:5048`, `xen/include/xsm/dummy.h:84-96,553-558`), checks `is_hvm_domain(d)` (`hvm.c:5053`), and calls `get_gfn_query_unlocked(d, a.pfn, &t)` (`hvm.c:5061`).
  3. `get_gfn_query_unlocked()` (`xen/arch/x86/include/asm/p2m.h:536-543`) calls `_get_gfn_type_access(..., locked = 0)` (`p2m.h:476`) -> `p2m_get_gfn_type_access(..., locked = false)` (`xen/arch/x86/mm/p2m.c:280-293`) -> `ept_get_entry()` (`xen/arch/x86/mm/p2m-ept.c:1005-1114`) on Intel EPT or `p2m_pt_get_entry()` (`xen/arch/x86/mm/p2m-pt.c:769-935`) on AMD NPT with neither `p2m_lock` nor `p2m_read_lock` held.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:5044-5061 */
  d = rcu_lock_domain_by_any_id(a.domid);
  if ( d == NULL )
      return -ESRCH;
  rc = xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type);
  if ( rc )
      goto out;
  rc = -EINVAL;
  if ( !is_hvm_domain(d) )
      goto out;
  get_gfn_query_unlocked(d, a.pfn, &t);
  ```
  The caller controls `a.domid` (self or stubdom target) and `a.pfn`, plus concurrent P2M modifications on `DOMID_SELF` (`XENMEM_populate_physmap` / `XENMEM_decrease_reservation` up to `CONFIG_DOMU_MAX_ORDER = 9`).
  - **Consequence 1 (shown):** During `domain_kill(d)` -> `domain_relinquish_resources(d)` -> `paging_teardown(d)` -> `hap_teardown(d)` -> `p2m_teardown(p2m, false, preempted)` (`xen/arch/x86/mm/p2m-basic.c:148-183`), `p2m_teardown` holds `p2m_lock(p2m)` and frees every non-root L3/L2/L1 EPT/NPT page-table page via `d->arch.paging.free_page(d, pg)` -> `hap_free_p2m_page()` -> `hap_free()` (`xen/arch/x86/mm/hap/hap.c:260-264`), which immediately calls `free_domheap_page(pg)` when `d->is_dying` is true. Because `hvmop_get_mem_type` holds no p2m lock and does not reject dying domains, `ept_next_level()` (`p2m-ept.c:357`) or `p2m_pt_get_entry()` (`p2m-pt.c:826,868,906`) can walk into freed/reallocated intermediate page-table pages and call `map_domain_page(_mfn(...))` on arbitrary non-pagetable data.
  - **Consequence 2 (inferred):** If a freed intermediate EPT/NPT page is reallocated and overwritten before the unlocked walker reads it, interpreting attacker/reused bytes as an EPT/NPT entry with an unmapped MFN causes a Xen hypervisor page fault (host crash), or with a valid MFN leaks page-type bits of arbitrary physical memory via `a.mem_type`.
  - **Consequence 3 (shown):** On AMD NPT (`p2m_pt_get_entry()` at `xen/arch/x86/mm/p2m-pt.c:874-906`), `*l2e` is read non-atomically twice: once for `flags = l2e_get_flags(*l2e)` (`874`) and again for `mfn = l2e_get_mfn(*l2e)` (`901`). A 2-vCPU HVM/PVH guest racing `HVMOP_get_mem_type(DOMID_SELF, gfn)` against `XENMEM_populate_physmap` (`extent_order = 9`, 2 MiB superpage) or `XENMEM_decrease_reservation` on the same L2 slot can cause `l1e = map_domain_page(mfn)` (`906`) to map a guest RAM frame or MFN 0 as an L1 page table.

- **Preconditions under Qubes defaults:**
  - Qubes runs HVM/PVH AppVMs with HAP (Intel EPT or AMD NPT) and HVM qubes with PV64 stub domains, with `CONFIG_XSM` disabled (`XSM_TARGET` allows self and stubdom targeting its HVM).
  - For Consequence 1 (stubdom racing target teardown): `libxl__domain_destroy()` (`tools/libs/light/libxl_domain.c:1147-1156,1272`) starts `libxl__destroy_domid(stubdom)` before `libxl__destroy_domid(domain)` and pauses the stubdom in `destroy_domid_pci_done()`; we could not establish whether every Qubes/libvirt teardown path guarantees the stubdom is paused before `domain_kill(d)` runs `p2m_teardown()`.
  - For Consequence 3 (AMD NPT self-race): any 2-vCPU HVM or PVH qube on AMD hardware (`CONFIG_DOMU_MAX_ORDER = 9` allows 2 MiB superpages; `CONFIG_PTDOM_MAX_ORDER = 12` is < 18, so 1 GiB L3 superpage replacement is not available to unprivileged guests).

- **Decisive lab observation:**
  - Under a debug/instrumented Xen build, verify whether an unlocked `get_gfn_query_unlocked()` call from `hvmop_get_mem_type()` can observe `d->is_dying` or a freed/changed intermediate EPT/NPT entry during concurrent `p2m_teardown()` (target destroy) or concurrent order-9 `XENMEM_populate_physmap` / `decrease_reservation` on AMD NPT (`p2m_pt_get_entry` L2 non-atomic double-read / `ASSERT` at `p2m-pt.c:933`), and confirm that switching `hvmop_get_mem_type()` to locked `get_gfn_query`/`put_gfn` plus a `d->is_dying` check eliminates the race.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, commit `119f9b8f47`): `hvmop_get_mem_type()` (`xen/arch/x86/hvm/hvm.c:5069`) still calls `get_gfn_query_unlocked(d, a.pfn, &t)` with no `d->is_dying` check; unchanged since `da25b27bd7`.
  - `xsa-history.tsv`: `XSA-92` (`83bb5eb4d340`) restricted `HVMOP_set_mem_type` (now `dm.c:set_mem_type`, which uses locked `get_gfn_unshare`), and `XSA-410` (`1df52a270225`) retained the root P2M page in `p2m_teardown()` under `p2m_lock`, without fixing unlocked software walks via `get_gfn_query_unlocked()`.
  - Tracker `/srv/qubes-lab/tracker`: previously logged as `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-01`, r44 copy) and `work/XF44-0108/FINDINGS.md` (`LEAD X44-0108-01`, root helper `get_gfn_query_unlocked`). Not listed in `docs/submissions.md`.

- **Comparison with `r44`:** Identical code in `r44` (`xen/arch/x86/hvm/hvm.c:5026-5079`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:hvmop_get_mem_type`: checked `dm.c:set_mem_type` (`261`, uses locked `get_gfn_unshare`/`put_gfn`), `ioreq_server_map_mem_type`, `hvmop_get_param`.
  - `xenidx.py query --tree r43 "unlocked p2m lookup racing domain teardown or page table modification"`: returned `p2m_teardown` (`p2m-basic.c:148`, acquires `p2m_lock`), `relinquish_p2m_mapping` (`p2m.c:2169`, holds `p2m_lock`). Grep of `get_gfn_query_unlocked` in `r43` also found unlocked `current->domain` callers in `xen/arch/x86/hvm/emulate.c:338,1850,1931,2010,2151`, `mtrr.c:348`, and `vmx.c:3809,3839` (sharing the live-domain AMD NPT / unlocked-read issue; `common/memory.c:392` already holds `get_gfn`).

- **Optional features/modes/parameters:**
  - HAP (Intel EPT / AMD NPT): enabled by default for all HVM and PVH qubes in Qubes OS (`CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set` in `xen/.config`); guest cannot disable it.
  - `CONFIG_DOMU_MAX_ORDER`: `PAGETABLE_ORDER` (`9`, 2 MiB) in `xen/arch/x86/include/asm/config.h:26`; guest cannot raise it.

- **Ratings:**
  - `defect: high` — Unlocked P2M walk across pages freed immediately to global domheap during `p2m_teardown`, plus non-atomic L2 PTE double-read in `p2m_pt_get_entry`.
  - `trigger under Qubes defaults: medium` — Directly reachable by every HVM/PVH qube and stubdom under Qubes defaults; live AMD NPT L2 race is self-triggerable by any 2-vCPU guest, while the teardown UAF requires a stubdom to execute `HVMOP_get_mem_type` concurrently with `p2m_teardown` (normally mitigated when `libxl__domain_destroy` pauses the stubdom first).

---

## LEAD X43-0020-02 | xen/arch/x86/hvm/hvm.c:4638 | do_altp2m_op lacks d->is_dying check, allowing NULL dereference and UAF on freed altp2m_eptp after hap_teardown

- **Attacker path:**
  1. When `HVM_PARAM_ALTP2M` is non-zero (`mixed`, `external`, or `limited`), a stub domain (`XSM_DM_PRIV`) or external caller invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m, arg)` -> `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5182`) -> `do_altp2m_op()` (`hvm.c:4596-4933`).
  2. `do_altp2m_op()` acquires `d = rcu_lock_domain_by_any_id(a.domain)` (`hvm.c:4638`) without checking `d->is_dying`, passes `is_hvm_domain(d)` (`4643`), skips `!d->arch.altp2m_active` for `HVMOP_altp2m_set_domain_state` (`4649-4651`), reads `mode = d->arch.hvm.params[HVM_PARAM_ALTP2M]` (`4657`), passes `xsm_hvm_altp2mhvm_op()` (`4665`), and enters `case HVMOP_altp2m_set_domain_state` (`4675`) -> `p2m_init_altp2m_by_id(d, 0)` (`4695`) -> `xen/arch/x86/mm/altp2m.c:396`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4638-4666 */
  d = rcu_lock_domain_by_any_id(a.domain);
  if ( d == NULL )
      return -ESRCH;
  if ( !is_hvm_domain(d) ) { rc = -EOPNOTSUPP; goto out; }
  if ( (a.cmd != HVMOP_altp2m_get_domain_state) &&
       (a.cmd != HVMOP_altp2m_set_domain_state) &&
       !d->arch.altp2m_active ) { rc = -EOPNOTSUPP; goto out; }
  mode = d->arch.hvm.params[HVM_PARAM_ALTP2M];
  if ( XEN_ALTP2M_disabled == mode ) { rc = -EINVAL; goto out; }
  if ( (rc = xsm_hvm_altp2mhvm_op(XSM_OTHER, d, mode, a.cmd)) )
      goto out;
  ```
  During domain destruction, `hap_teardown()` (`xen/arch/x86/mm/hap/hap.c:588-591`) clears `d->arch.altp2m_active = false` and runs `FREE_XENHEAP_PAGE(d->arch.altp2m_eptp)` and `FREE_XENHEAP_PAGE(d->arch.altp2m_visible_eptp)` (setting both pointers to `NULL`) without acquiring `altp2m_list_lock(d)` while `d` is still reachable via `rcu_lock_domain_by_any_id()`.
  - **Consequence 1 (shown):** Calling `HVMOP_altp2m_set_domain_state(state=1)` after `hap_teardown()` bypasses `!d->arch.altp2m_active` (`4650`) and calls `p2m_init_altp2m_by_id(d, 0)` (`4695`), which dereferences `d->arch.altp2m_eptp[0]` (`xen/arch/x86/mm/altp2m.c:396`) on a `NULL` pointer -> host crash.
  - **Consequence 2 (shown):** Any concurrent `do_altp2m_op` subop (`create_p2m`, `destroy_p2m`, `set_mem_access`, `change_gfn`, `set_domain_state`) racing `hap_teardown()` reads or writes `d->arch.altp2m_eptp` / `altp2m_visible_eptp` after `FREE_XENHEAP_PAGE` returns those pages to Xen heap (use-after-free).

- **Preconditions under Qubes defaults:**
  - Requires `HVM_PARAM_ALTP2M != XEN_ALTP2M_disabled` (opt-in per-domain config, disabled by default in Qubes OS) AND Intel VMX (`hvm_altp2m_supported()` is false on AMD SVM).
  - Requires a foreign permitted caller (`XSM_DM_PRIV`: stubdom or dom0) to invoke `HVMOP_altp2m` while `d` is dying (`hap_teardown` running or finished, before `domain_destroy` removes `d` from `domain_hash`). Under `libxl__domain_destroy()`, libxl pauses the stubdom first unless teardown ordering differs.

- **Decisive lab observation:**
  - On an Intel VMX domain created with `altp2m` enabled, invoking `HVMOP_altp2m_set_domain_state(state=1)` from an external caller after `hap_teardown()` (while `d` is still in `domain_hash` due to a held ref) triggers a Xen page fault dereferencing `NULL` at `altp2m.c:396` (`d->arch.altp2m_eptp[0]`).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, `119f9b8f47`): `do_altp2m_op()` still calls `rcu_lock_domain_by_any_id(a.domain)` with no `d->is_dying` check (only added `CONFIG_ALTP2M` and `d->nr_altp2m == 0` checks).
  - `xsa-history.tsv`: `XSA-116` (`d3c151fd3a43`) fixed earlier domain-destruction UAFs in `hvm.c`, before altp2m was added.
  - Tracker `/srv/qubes-lab/tracker`: previously logged in `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-02`) and noted in `work/XV-013/VERIFY.md:155`. Not in `docs/submissions.md`.

- **Comparison with `r44`:** Same missing `d->is_dying` check in `r44` (`xen/arch/x86/hvm/hvm.c:4557-4924`; `r44` adds `#ifdef CONFIG_ALTP2M` and `d->nr_altp2m == 0`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op`: checked `compat_altp2m_op` (inherits this path), `p2m_activate_altp2m` (dereferences `d->arch.altp2m_eptp`), `p2m_switch_vcpu_altp2m_by_id` (dereferences `d->arch.altp2m_visible_eptp` without `d->is_dying` check).
  - `xenidx.py query --tree r43 "unlocked p2m lookup racing domain teardown or page table modification"`: checked `p2m_teardown` (`p2m-basic.c:148`).

- **Optional features/modes/parameters:**
  - `HVM_PARAM_ALTP2M` (`altp2m`): Qubes default is `XEN_ALTP2M_disabled` (`0`). Comes from `tools/libs/light/libxl_create.c:741-761` (`LIBXL_ALTP2M_MODE_DISABLED = 0`); neither `qubes-core-admin` nor `libvirt` enables `altp2m`. Guest/stubdom cannot change `HVM_PARAM_ALTP2M` (`hvm_allow_set_param()` returns `-EEXIST` at `hvm.c:4192`).
  - Intel VMX (`hvm_altp2m_supported()`): hardware-dependent (true on Intel Qubes hosts, false on AMD).

- **Ratings:**
  - `defect: high` — Guaranteed NULL pointer dereference and xenheap UAF in `do_altp2m_op` against `hap_teardown()`.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `HVM_PARAM_ALTP2M` is disabled and read-only, and `libxl__domain_destroy` pauses stubdoms before target teardown.

---

## LEAD X43-0020-03 | xen/arch/x86/hvm/hvm.c:4690 | do_altp2m_op HVMOP_altp2m_set_domain_state mutates altp2m_active without locking against concurrent foreign callers

- **Attacker path:**
  1. When `HVM_PARAM_ALTP2M` is enabled (`mixed`, `external`, or `limited`), two concurrent foreign callers (e.g., a multi-vCPU stub domain with `XSM_DM_PRIV`, or a stubdom racing another permitted caller) invoke `__HYPERVISOR_hvm_op(HVMOP_altp2m, arg)` with `cmd = HVMOP_altp2m_set_domain_state` (or `set_domain_state` racing `HVMOP_altp2m_switch_p2m` / `vcpu_enable_notify`) -> `do_hvm_op()` (`hvm.c:5182`) -> `do_altp2m_op()` (`hvm.c:4675-4713`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4686-4711 */
  rc = domain_pause_except_self(d);
  if ( rc )
      break;

  ostate = d->arch.altp2m_active;
  d->arch.altp2m_active = !!a.u.domain_state.state;

  /* If the alternate p2m state has changed, handle appropriately */
  if ( d->arch.altp2m_active != ostate &&
       (ostate || !(rc = p2m_init_altp2m_by_id(d, 0))) )
  {
      for_each_vcpu( d, v )
      {
          if ( !ostate )
              altp2m_vcpu_initialise(v);
          else
              altp2m_vcpu_destroy(v);
      }

      if ( ostate )
          p2m_flush_altp2m(d);
  }
  else if ( rc )
      d->arch.altp2m_active = false;

  domain_unpause_except_self(d);
  ```
  When `current->domain != d`, `domain_pause_except_self(d)` (`xen/common/domain.c:1452-1453`) calls `domain_pause(d)`, which pauses only `d`'s vCPUs and provides zero mutual exclusion between two concurrent callers from another domain. No lock (`altp2m_list_lock` or `domain_lock`) protects `d->arch.altp2m_active` or the vCPU transition loop, and `d->arch.altp2m_active = true` is published at `4691` before `p2m_init_altp2m_by_id(d, 0)` and `altp2m_vcpu_initialise(v)` execute.
  - **Consequence 1 (shown):** Caller 1 sets `d->arch.altp2m_active = true` (`4691`) and begins `altp2m_vcpu_initialise(v)` (`xen/arch/x86/mm/altp2m.c:21-22`), setting `vcpu_altp2m(v).p2midx = 0`. Concurrently Caller 2 calls `set_domain_state(state=0)`, observes `ostate == true`, calls `altp2m_vcpu_destroy(v)` (`altp2m.c:43`), and sets `vcpu_altp2m(v).p2midx = INVALID_ALTP2M`. Caller 1 then executes `atomic_inc(&p2m_get_altp2m(v)->active_vcpus)` (`altp2m.c:22`), where `p2m_get_altp2m(v)` returns `NULL` -> NULL pointer dereference and host crash.
  - **Consequence 2 (shown):** Between Caller 1 setting `d->arch.altp2m_active = true` (`4691`) and finishing `altp2m_vcpu_initialise(v)` (`4700`), `vcpu_altp2m(v).p2midx` is still `INVALID_ALTP2M`. Caller 2 calling `HVMOP_altp2m_switch_p2m` passes `!d->arch.altp2m_active` (`4651`) and enters `p2m_switch_domain_altp2m_by_id` -> `p2m_set_altp2m()` (`xen/arch/x86/include/asm/p2m.h:904-905`), where `orig = p2m_get_altp2m(v)` is `NULL` -> triggers `BUG_ON(!orig)` -> host crash.
  - **Consequence 3 (shown):** Two concurrent `set_domain_state(state=0)` calls both observing `ostate == true`, or `set_domain_state(state=0)` racing `HVMOP_altp2m_vcpu_enable_notify`, can miscount `p2m->active_vcpus` or leave `veinfo_pg` pinned after `altp2m_active` becomes `false`.

- **Preconditions under Qubes defaults:**
  - Requires `HVM_PARAM_ALTP2M` enabled (`external`, `limited`, or `mixed`; off by default in Qubes), Intel VMX, and two concurrent foreign permitted callers (e.g., a stubdom with >= 2 vCPUs; Qubes Linux stubdoms default to 1 vCPU).

- **Decisive lab observation:**
  - On an Intel VMX domain with `altp2m` enabled, running concurrent `HVMOP_altp2m_set_domain_state(1/0)` and `HVMOP_altp2m_switch_p2m` calls from two foreign vCPUs triggers either a NULL dereference at `altp2m.c:22` or `BUG_ON(!orig)` at `asm/p2m.h:905`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, `119f9b8f47`): `do_altp2m_op` (`hvm.c:4673-4695`) still lacks locking around `d->arch.altp2m_active` and its transition loop.
  - `xsa-history.tsv`: no XSA addresses this race.
  - Tracker `/srv/qubes-lab/tracker`: previously logged in `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-03`). Not in `docs/submissions.md`.

- **Comparison with `r44`:** Same unlocked code in `r44` (`xen/arch/x86/hvm/hvm.c:4652-4690`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and `xenidx.py query --tree r43 "domain_pause_except_self toggling domain state without lock"`: checked all 3 callers of `domain_pause_except_self()` in `r43`. The other two (`p2m_destroy_altp2m_by_id` at `altp2m.c:443` and `p2m_switch_domain_altp2m_by_id` at `altp2m.c:481`) both acquire `altp2m_list_lock(d)` immediately after `domain_pause_except_self(d)`. Only `do_altp2m_op` (`hvm.c:4686`) omits the lock.

- **Optional features/modes/parameters:**
  - `HVM_PARAM_ALTP2M`: Qubes default is `XEN_ALTP2M_disabled` (`tools/libs/light/libxl_create.c:741-761`); guest/stubdom cannot enable it (`hvm.c:4192`).
  - Stubdom vCPU count: Qubes Linux stubdoms default to 1 vCPU (`qubes-core-admin` / `libxl` stubdom config); stubdom cannot change its own `max_vcpus`.

- **Ratings:**
  - `defect: high` — Missing lock and premature publication of `d->arch.altp2m_active` directly cause NULL pointer dereference or `BUG_ON(!orig)` host crash.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`altp2m` disabled and Qubes stubdoms are single-vCPU).

---

## LEAD X43-0020-04 | xen/arch/x86/hvm/hvm.c:4732 | do_altp2m_op indexes d->vcpu[vcpu_id] without array_index_nospec or NULL check and uses wrong union field at 4754

- **Attacker path:**
  1. When `HVM_PARAM_ALTP2M` is enabled (`mixed`, `limited` for `enable_notify`, or `external`), an HVM guest (in `mixed` or `limited` mode for `enable_notify` via `XSM_TARGET` at `dummy.h:575,579`) or a stubdom (`XSM_DM_PRIV`) invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m, arg)` with `cmd = HVMOP_altp2m_vcpu_enable_notify` or `HVMOP_altp2m_vcpu_disable_notify` -> `do_hvm_op()` (`hvm.c:5182`) -> `do_altp2m_op()` (`hvm.c:4715-4758`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4719-4735 and 4742-4757 */
  if ( a.u.enable_notify.pad ||
       a.u.enable_notify.vcpu_id >= d->max_vcpus )
  {
      rc = -EINVAL;
      break;
  }
  if ( !cpu_has_vmx_virt_exceptions ) { rc = -EOPNOTSUPP; break; }
  v = d->vcpu[a.u.enable_notify.vcpu_id];
  rc = altp2m_vcpu_enable_ve(v, _gfn(a.u.enable_notify.gfn));
  ...
  if ( a.u.disable_notify.vcpu_id >= d->max_vcpus )
  {
      rc = -EINVAL;
      break;
  }
  if ( !cpu_has_vmx_virt_exceptions ) { rc = -EOPNOTSUPP; break; }
  v = d->vcpu[a.u.enable_notify.vcpu_id];
  altp2m_vcpu_disable_ve(v);
  ```
  The caller controls 32-bit `vcpu_id`.
  - **Consequence 1 (shown):** Neither line `4732` nor line `4754` uses `domain_vcpu(d, vcpu_id)` (`xen/include/xen/sched.h:1045-1051`, used in the same function at `hvm.c:4900`), omitting `array_index_nospec(vcpu_id, d->max_vcpus)` before indexing `d->vcpu[]` and immediately dereferencing `v->domain` / `vcpu_altp2m(v)` in `altp2m_vcpu_enable_ve()` (`altp2m.c:52`) and `altp2m_vcpu_disable_ve()` (`altp2m.c:102`) (Spectre v1 speculative out-of-bounds read gadget).
  - **Consequence 2 (shown):** Neither line `4732` nor line `4754` checks `v == NULL`. Because `d->vcpu` is zero-allocated with size `d->max_vcpus` at domain creation (`xen/common/domain.c:678-682`) before individual vCPUs are created, any sparse/unallocated slot `< d->max_vcpus` produces a `NULL` dereference in `altp2m_vcpu_enable_ve()` (`altp2m.c:52`) or `altp2m_vcpu_disable_ve()` (`altp2m.c:102`) -> host crash.
  - **Consequence 3 (shown):** Line `4754` in `HVMOP_altp2m_vcpu_disable_notify` reads the wrong union member `a.u.enable_notify.vcpu_id` instead of `a.u.disable_notify.vcpu_id` (both sit at offset 0 of `a.u` as `uint32_t`, so it aliases today but is a latent type/maintenance bug).

- **Preconditions under Qubes defaults:**
  - Requires `HVM_PARAM_ALTP2M` enabled (disabled by default in Qubes), Intel VMX with `#VE` support (`cpu_has_vmx_virt_exceptions`), and `d->arch.altp2m_active == true`.
  - For the NULL dereference, additionally requires `d->vcpu[vcpu_id] == NULL` for some `vcpu_id < d->max_vcpus` (e.g., partial/incomplete vCPU creation; normal libxl HVM creation populates all `0..max_vcpus-1`).

- **Decisive lab observation:**
  - Inspect compiled `do_altp2m_op` disassembly on `r43` to confirm absence of `array_index_nospec` mask/sbb before `d->vcpu[vcpu_id]` at `4732`/`4754` (contrast `4900` `domain_vcpu`), and verify NULL dereference if invoked on an altp2m-active domain with an unallocated `d->vcpu[i]` slot.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, `119f9b8f47`): identical raw `d->vcpu[a.u.enable_notify.vcpu_id]` at `hvm.c:4715` and `4737`.
  - `xsa-history.tsv`: no XSA fixes lines `4732`/`4754`.
  - Tracker `/srv/qubes-lab/tracker`: previously logged in `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-04`). Not in `docs/submissions.md`.

- **Comparison with `r44`:** Identical code in `r44` (`xen/arch/x86/hvm/hvm.c:4700,4722`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and `xenidx.py query --tree r43 "direct d->vcpu array indexing without array_index_nospec or NULL check"`: returned `domain_vcpu()` (`sched.h:1045`, uses `array_index_nospec`) and `hvm_girq_dest_2_vcpu_id` (`vmsi.c:128`, iterates `for_each_vcpu`). Grep of `d->vcpu[` in `xen/arch/x86/hvm/` also found `dm.c:306` (`data->vcpuid >= d->max_vcpus || !(v = d->vcpu[data->vcpuid])`, checks NULL but lacks `array_index_nospec`) and `hvm.c:802,1018,1268,1479` (domctl-only load/save handlers, check NULL).

- **Optional features/modes/parameters:**
  - `HVM_PARAM_ALTP2M`: Qubes default is `XEN_ALTP2M_disabled` (`libxl_create.c:741-761`); guest cannot enable it (`hvm.c:4192`).
  - `cpu_has_vmx_virt_exceptions`: hardware feature on Intel Broadwell+ CPUs; guest cannot change it.

- **Ratings:**
  - `defect: medium` — Missing `domain_vcpu()` (`array_index_nospec` + NULL check) and wrong union field in guest-reachable altp2m paths.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `HVM_PARAM_ALTP2M` is disabled.

---

## LEAD X43-0020-05 | xen/arch/x86/hvm/hvm.c:4848 | do_altp2m_op truncates long continuation return from p2m_set_mem_access_multi into signed int rc

- **Attacker path:**
  1. When `HVM_PARAM_ALTP2M` is enabled (`mixed`, `external`, or `limited`), a permitted caller invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m, arg)` with `cmd = HVMOP_altp2m_set_mem_access_multi` -> `do_hvm_op()` (`hvm.c:5182`) -> `do_altp2m_op()` (`hvm.c:4833-4862`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4601 and 4833-4862 */
  int rc = 0;
  ...
  case HVMOP_altp2m_set_mem_access_multi:
      if ( a.u.set_mem_access_multi.pad ||
           a.u.set_mem_access_multi.opaque > a.u.set_mem_access_multi.nr )
      {
          rc = -EINVAL;
          break;
      }
      rc = p2m_set_mem_access_multi(d, a.u.set_mem_access_multi.pfn_list,
                                    a.u.set_mem_access_multi.access_list,
                                    a.u.set_mem_access_multi.nr,
                                    a.u.set_mem_access_multi.opaque,
                                    0x3F,
                                    a.u.set_mem_access_multi.view);
      if ( rc > 0 )
      {
          a.u.set_mem_access_multi.opaque = rc;
          rc = -ERESTART;
          if ( __copy_field_to_guest(guest_handle_cast(arg, xen_hvm_altp2m_op_t),
                                     &a, u.set_mem_access_multi.opaque) )
              rc = -EFAULT;
      }
      break;
  ```
  `p2m_set_mem_access_multi()` (`xen/arch/x86/mm/mem_access.c:394-447`) returns `long`: on preemption (`nr > ++start && !(start & 0x3F) && hypercall_preempt_check()`), it returns the positive `uint32_t` progress counter `start` (up to `0xffffffc0`). The caller controls `nr` (`uint32_t`, up to `0xffffffff`) and `opaque` (`uint64_t`, checked `<= nr` at `4835`).
  - **Consequence 1 (shown):** When `nr > 0x80000000` and `opaque >= 0x80000000` (e.g., `opaque = 0x80000000`, `nr = 0x80000100`), preemption after 64 entries returns `(long)0x80000040`. Storing it in 32-bit signed `int rc` (`4601`) sign-flips `rc` to `-2147483584` (`< 0`), so `if ( rc > 0 )` (`4854`) is false: `opaque` is not updated, `-ERESTART` is not returned, and `do_altp2m_op` returns a bogus negative error value (`-2147483584`..`-64`) to the guest (`-ERESTART` is `-85`, odd, so it does not collide with multiples of `0x40`).

- **Preconditions under Qubes defaults:**
  - Requires `HVM_PARAM_ALTP2M` enabled (disabled by default in Qubes) and Intel VMX, plus guest-accessible `pfn_list` / `access_list` mappings at index `>= 0x80000000` (feasible in a 64-bit guest via virtual address aliasing/sparse mappings).

- **Decisive lab observation:**
  - Invoking `HVMOP_altp2m_set_mem_access_multi` with `opaque = 0x80000000` and `nr = 0x80000100` under preemption returns a negative integer (`-0x7fffffc0`) instead of restarting the hypercall with updated `opaque`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, `119f9b8f47`): `do_altp2m_op()` still declares `int rc = 0` and assigns `p2m_set_mem_access_multi()` to `rc` (`hvm.c:4843`).
  - `xsa-history.tsv`: `XSA-89` (`0fe53c4f279e`) enforced preemption in `p2m_set_mem_access()`; `do_altp2m_op`'s `int rc` truncation has not been fixed.
  - Tracker `/srv/qubes-lab/tracker`: previously logged in `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-05`). Not in `docs/submissions.md`.

- **Comparison with `r44`:** Same `int rc` truncation in `r44` (`xen/arch/x86/hvm/hvm.c:4562,4828`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and `xenidx.py query --tree r43 "long hypercall continuation return value truncated to signed int"`: checked sibling caller `mem_access_memop()` (`xen/common/mem_access.c:35,80`), which properly declares `long rc;` (no truncation).

- **Optional features/modes/parameters:**
  - `HVM_PARAM_ALTP2M`: Qubes default is `XEN_ALTP2M_disabled` (`libxl_create.c:741-761`); guest cannot enable it (`hvm.c:4192`).

- **Ratings:**
  - `defect: low` — Clear signedness/truncation bug breaking hypercall continuation at `opaque >= 2^31`, but does not corrupt Xen memory or crash the host.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`HVM_PARAM_ALTP2M` disabled).

---

## LEAD X43-0020-06 | xen/arch/x86/hvm/hvm.c:4789 | do_altp2m_op HVMOP_altp2m_set_suppress_ve_multi clamps last_gfn against physical byte address instead of max GFN

- **Attacker path:**
  1. When `HVM_PARAM_ALTP2M` is enabled (`mixed`, `external`, or `limited`), a permitted caller invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m, arg)` with `cmd = HVMOP_altp2m_set_suppress_ve_multi` -> `do_hvm_op()` (`hvm.c:5182`) -> `do_altp2m_op()` (`hvm.c:4787-4804`).

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4787-4796 */
  case HVMOP_altp2m_set_suppress_ve_multi:
  {
      uint64_t max_phys_addr = (1UL << d->arch.cpuid->extd.maxphysaddr) - 1;

      a.u.suppress_ve_multi.last_gfn = min(a.u.suppress_ve_multi.last_gfn,
                                           max_phys_addr);

      if ( a.u.suppress_ve_multi.pad1 ||
           a.u.suppress_ve_multi.first_gfn > a.u.suppress_ve_multi.last_gfn )
          rc = -EINVAL;
  ```
  `a.u.suppress_ve_multi.last_gfn` is a guest frame number (GFN), whereas `max_phys_addr` is a byte address `(1UL << maxphysaddr) - 1` rather than `(1UL << (maxphysaddr - PAGE_SHIFT)) - 1` (contrast `gfn_x(gfn) >> (d->arch.cpuid->extd.maxphysaddr - PAGE_SHIFT)` in `xen/arch/x86/include/asm/paging.h:336`).
  - **Consequence 1 (shown):** `last_gfn` is clamped 4096x too high (e.g., `2^46 - 1` GFNs instead of `2^34 - 1`), so `p2m_set_suppress_ve_multi()` (`xen/arch/x86/mm/altp2m.c:675-705`) iterates across non-existent GFNs far past guest physical address space (preempted via `hypercall_preempt_check()` per iteration, so not a hard lockup, but wastes CPU/p2m lock cycles across 4096x more iterations).
  - **Consequence 2 (shown):** If `d->arch.cpuid->extd.maxphysaddr == 0`, `max_phys_addr` evaluates to `0`, clamping any `last_gfn` to `0` and rejecting any `first_gfn > 0` with `-EINVAL`.

- **Preconditions under Qubes defaults:**
  - Requires `HVM_PARAM_ALTP2M` enabled (disabled by default in Qubes) and Intel VMX.

- **Decisive lab observation:**
  - Calling `HVMOP_altp2m_set_suppress_ve_multi` with `first_gfn = 1UL << (maxphysaddr - PAGE_SHIFT)` and `last_gfn = ~0ULL` succeeds in entering `p2m_set_suppress_ve_multi()` instead of failing with `-EINVAL`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, `119f9b8f47`): identical `max_phys_addr` calculation at `hvm.c:4772-4775`.
  - `xsa-history.tsv`: no XSA addresses this line.
  - Tracker `/srv/qubes-lab/tracker`: previously logged in `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-06`). Not in `docs/submissions.md`.

- **Comparison with `r44`:** Identical code in `r44` (`xen/arch/x86/hvm/hvm.c:4757-4760`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:do_altp2m_op` and grep of `maxphysaddr` across `xen/arch/x86/`: checked `xen/arch/x86/include/asm/paging.h:336` (properly subtracts `PAGE_SHIFT` for GFN checks), `hvm.c:1065,2442` and `svmdebug.c:125` (check byte CR3 addresses, appropriate). `hvm.c:4789` is the only GFN check omitting `- PAGE_SHIFT`.

- **Optional features/modes/parameters:**
  - `HVM_PARAM_ALTP2M`: Qubes default is `XEN_ALTP2M_disabled` (`libxl_create.c:741-761`); guest cannot enable it (`hvm.c:4192`).

- **Ratings:**
  - `defect: low` — Clear unit mismatch (byte address vs GFN) over-bounding by 4096x; preemptible loop limits impact to wasted work rather than memory corruption or hang.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults (`HVM_PARAM_ALTP2M` disabled).

---

## LEAD X43-0020-07 | xen/arch/x86/hvm/hvm.c:4977 | compat_altp2m_op double-fetch bypasses 32-bit handle translation for HVMOP_altp2m_set_mem_access_multi

- **Attacker path:**
  1. A 32-bit HVM/PVH guest (`current->hcall_compat == true`, `xen/arch/x86/hvm/hypercall.c:169`) invokes `__HYPERVISOR_hvm_op(HVMOP_altp2m, arg)` -> `do_hvm_op()` (`hvm.c:5182`) -> `compat_altp2m_op(arg)` (`hvm.c:4963-5031`).
  2. `compat_altp2m_op()` copies `struct compat_hvm_altp2m_op a` from guest memory `arg` at `4977`, sees `a.cmd != HVMOP_altp2m_set_mem_access_multi`, takes `default:` at `4999`, and calls `return do_altp2m_op(arg)` at `5000` with the raw guest handle `arg`.
  3. `do_altp2m_op(arg)` fetches `struct xen_hvm_altp2m_op a` a second time from guest memory `arg` at `4607`.

- **What the attacker controls and what goes wrong:**
  ```c
  /* xen/arch/x86/hvm/hvm.c:4977-5001 */
  if ( copy_from_guest(&a, arg, 1) )
      return -EFAULT;
  ...
  switch ( a.cmd )
  {
  case HVMOP_altp2m_set_mem_access_multi:
      XLAT_hvm_altp2m_set_mem_access_multi(&nat.altp2m_op->u.set_mem_access_multi,
                                           &a.u.set_mem_access_multi);
      break;
  default:
      return do_altp2m_op(arg);
  }
  ```
  A second vCPU of the 32-bit guest overwrites `arg->cmd` in shared guest memory from a non-translated command (e.g., `HVMOP_altp2m_get_domain_state`) to `HVMOP_altp2m_set_mem_access_multi` between line `4977` and `do_altp2m_op`'s `copy_from_guest()` at `4607`.
  - **Consequence 1 (shown):** `do_altp2m_op()` executes `HVMOP_altp2m_set_mem_access_multi` on untranslated guest memory, reading 64-bit `XEN_GUEST_HANDLE` fields `pfn_list` and `access_list` directly from the 32-bit guest struct instead of zero-extended 32-bit compat handles.
  - **Consequence 2 (shown):** Because `current->hcall_compat` remains `true`, `copy_from_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3513`) accepts addresses inside `is_compat_arg_xlat_range()` (`COMPAT_ARG_XLAT_VIRT_BASE`, a 64-bit Xen virtual address unreachable via translated 32-bit compat handles) and performs a direct `memcpy()` from the vCPU's compat xlat buffer rather than guest linear memory. (Other Xen addresses outside `is_compat_arg_xlat_range` still go through `hvm_copy_from_guest_linear`, and `CONFIG_PV32` is disabled in Qubes.)

- **Preconditions under Qubes defaults:**
  - Requires `HVM_PARAM_ALTP2M` enabled (specifically `XEN_ALTP2M_mixed`, where an in-guest caller may invoke `HVMOP_altp2m_set_mem_access_multi`; disabled by default in Qubes), Intel VMX, and a 32-bit multi-vCPU HVM/PVH guest.

- **Decisive lab observation:**
  - In a 2-vCPU 32-bit HVM guest on an `altp2m=mixed` domain, toggling `arg->cmd` between `HVMOP_altp2m_get_domain_state` and `HVMOP_altp2m_set_mem_access_multi` with a 64-bit `pfn_list` pointing at `COMPAT_ARG_XLAT_VIRT_BASE` (or a non-zero upper 32-bit half) demonstrates `do_altp2m_op()` entering `HVMOP_altp2m_set_mem_access_multi` without compat translation.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`4.23-unstable`, `119f9b8f47`): identical double-fetch `return do_altp2m_op(arg);` at `hvm.c:5006`.
  - `xsa-history.tsv`: `XSA-166` (`b452430a4cdf`) fixed double-fetch of guest memory in HVM ioreq handling; `compat_altp2m_op` was added later (`9383de210e`) with this double-fetch.
  - Tracker `/srv/qubes-lab/tracker`: previously logged in `work/XF44-0038/FINDINGS.md` (`LEAD X44-0038-07`). Not in `docs/submissions.md`.

- **Comparison with `r44`:** Identical double-fetch in `r44` (`xen/arch/x86/hvm/hvm.c:4968,4991`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/hvm/hvm.c:compat_altp2m_op` and `xenidx.py query --tree r43 "compat hypercall double fetch falling back to native handler"`, plus grep for `return do_.*(arg)` across `r43/xen/`: `compat_altp2m_op` (`hvm.c:5000`) is the only compat handler in `r43` that copies a guest struct and then delegates raw `arg` back to the native handler.

- **Optional features/modes/parameters:**
  - `HVM_PARAM_ALTP2M`: Qubes default is `XEN_ALTP2M_disabled` (`libxl_create.c:741-761`); guest cannot enable it (`hvm.c:4192`).
  - 32-bit HVM/PVH mode (`current->hcall_compat`): guest-controlled (any HVM guest can execute a hypercall from 32-bit mode; `CONFIG_COMPAT=y` in `xen/.config`).

- **Ratings:**
  - `defect: medium` — Clean TOCTOU double-fetch bypassing 32-bit compat translation and exposing `COMPAT_ARG_XLAT_VIRT_BASE` to a 32-bit caller; impact is bounded because `COMPAT_ARG_XLAT_VIRT_BASE` is per-vCPU and `copy_from_user_hvm` only `memcpy`s within that 8 KiB range.
  - `trigger under Qubes defaults: low` — Unreachable under Qubes defaults because `HVM_PARAM_ALTP2M` is disabled.
