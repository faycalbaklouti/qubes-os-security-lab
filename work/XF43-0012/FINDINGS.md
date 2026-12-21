# Findings — X43-0012 (`r43`)

## LEAD X43-0012-01 | xen/common/domctl.c:662 | Qubes patch 1011 in `XEN_DOMCTL_createdomain` returns directly on error without calling `domctl_lock_release()`, permanently leaking `domctl_lock` and `hypercall_deadlock_mutex`

- **Path from attacker to line:**
  1. Control domain (dom0) invokes `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:199,278`) with `op->cmd == XEN_DOMCTL_createdomain`.
  2. `do_domctl()` (`xen/common/domctl.c:323`) copies `op` (`330`), checks `op->interface_version` (`333`), sets `d = NULL` (`338-340`), passes `xsm_domctl(XSM_OTHER, NULL, op)` -> `XSM_PRIV` (`568`, `xen/include/xsm/dummy.h:171`), and acquires `current->domain->hypercall_deadlock_mutex` and `domctl_lock` via `domctl_lock_acquire()` (`domctl.c:572`, `129-148`).
  3. Dispatches to `case XEN_DOMCTL_createdomain:` (`domctl.c:655-687`), where Qubes patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch` executes `return -EINVAL;` (`662`), `return -ENOMEM;` (`667`), or `return -EEXIST;` (`672`), bypassing `domctl_lock_release()` at `domctl.c:955`.

- **What is controlled and what goes wrong:**
  Quoted code (`xen/common/domctl.c:572-580, 655-673, 955`):
  ```c
      if ( !domctl_lock_acquire() )
      {
          if ( d && d != dom_io )
              rcu_unlock_domain(d);
          return hypercall_create_continuation(
              __HYPERVISOR_domctl, "h", u_domctl);
      }

      switch ( op->cmd )
      {
      ...
      case XEN_DOMCTL_createdomain:
      {
          domid_t        dom;
          static domid_t rover = 1;

          /* Refuse explicit domid via op->domain */
          if ( (op->domain > 0) && (op->domain < DOMID_FIRST_RESERVED) )
              return -EINVAL;

          if ( rover >= DOMID_FIRST_RESERVED ) {
              printk(XENLOG_ERR
                     "domctl: out of available domid values, reboot the system\n");
              return -ENOMEM;
          }

          dom = rover++;
          if ( ! is_free_domid(dom) )
              return -EEXIST;
  ...
      domctl_lock_release();
  ```
  - **Consequence 1 (`shown`):** If dom0 calls `XEN_DOMCTL_createdomain` with an explicit `op->domain` in `1..32751` (`662`), or once `rover` reaches `DOMID_FIRST_RESERVED` (`32752 = 0x7ff0`) after 32,751 domain creations since boot (`667`), or if `!is_free_domid(dom)` (`672`), `do_domctl()` returns directly without calling `domctl_lock_release()` (`955`). Both the global `domctl_lock` and dom0's `hypercall_deadlock_mutex` remain permanently held.
  - **Consequence 2 (`shown`):** Every subsequent `do_domctl()` that acquires `domctl_lock` (including `XEN_DOMCTL_destroydomain`, `pausedomain`, `unpausedomain`, `createdomain`, `max_mem`, `max_vcpus`) fails `domctl_lock_acquire()` at `domctl.c:572` and re-enters `hypercall_create_continuation(__HYPERVISOR_domctl, "h", u_domctl)` (`576-577`) indefinitely. Any concurrent `HVM_PARAM_IDENT_PT` (`xen/arch/x86/hvm/hvm.c:4293`) or `domain_pause(dom0)` (`hypercall_deadlock_mutex` users in `xen/common/domain.c:1445,1593`) also fails to acquire the lock. Thus, instead of returning `-ENOMEM` cleanly so the administrator can shut down qubes and reboot when domids are exhausted, dom0 loses all ability to shut down or destroy running qubes and wedges in hypercall continuations until a hard power-off.
  - **Consequence 3 (`inferred`):** Under the Qubes threat model, dom0 is trusted, so direct invocation with an explicit `op->domain` is a dom0-only clear bug rather than a direct guest attack; however, if an untrusted qube is permitted by qrexec policy to spawn disposable VMs without user prompts, repeated disposable starts over host uptime can advance `rover` to `32752` and trigger the permanent `domctl_lock` leak on the 32,752nd creation.

- **Preconditions under Qubes defaults:**
  - `XEN_DOMCTL_createdomain` is gated by `xsm_domctl(XSM_OTHER, NULL, op)` -> `XSM_PRIV` (`is_control_domain(current->domain)` in `xen/include/xsm/dummy.h:171`, `# CONFIG_XSM is not set`), so only dom0 executes it directly.
  - Qubes patch `1011` is applied unconditionally in `qubes-vmm-xen` `release4.3` (`xen.spec.in:155`, `meta/r43/patches.tsv` row 70).
  - Could not establish from hypervisor source alone whether any default Qubes qrexec policy lets an unprivileged qube trigger 32,751 disposable starts without user confirmation (depends on user/policy configuration).

- **Decisive observation for a lab test:**
  Invoke `XEN_DOMCTL_createdomain` from dom0 through `/dev/xen/privcmd` with an explicit `op->domain` in `1..32751` (or exhaust 32,751 sequential domain creations until `rover == DOMID_FIRST_RESERVED` and observe the `domctl: out of available domid values, reboot the system` console message), confirm the call returns `-EINVAL` (or `-ENOMEM`), and then invoke any `domctl_lock`-acquiring domctl (such as a normal auto-allocated `XEN_DOMCTL_createdomain` or `XEN_DOMCTL_destroydomain`): on unpatched `r43`, the follow-up domctl never returns (spins in `__HYPERVISOR_domctl` continuations), whereas a lockless domctl (`XEN_DOMCTL_getdomaininfo`) still returns immediately; after replacing the three `return` statements with `ret = ...; break;`, the follow-up locked domctl returns immediately.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` on `aws`, `/srv/qubes-lab/repos/xen`): `git show 0bc9cd4722 -- xen/common/domctl.c` ("Always allocate domid sequentially, and do not reuse them", rebased onto Xen 4.23-unstable) still has the identical three direct `return` statements (`return -EINVAL;`, `return -ENOMEM;`, `return -EEXIST;`) leaking `domctl_lock`.
  - `xsa-history.tsv`: no XSA (this bug is in Qubes-specific patch `1011`, not upstream Xen).
  - Tracker (`/srv/qubes-lab/tracker` on `aws`): **already tracked and submitted** in `advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md`, `advisories/WORKAROUNDS.md:1669`, `docs/coverage-ledger-2026-12-12.md:39` (noting `0bc9cd4722`), `proofs/QubesOS__qubes-vmm-xen__226/` (`QubesOS/qubes-issues#11354`, `QubesOS/qubes-vmm-xen#226`, open as of 18 Dec 2026).

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/xen/common/domctl.c:673-686` does **not** include patch `1011` and uses upstream `domid_alloc(op->domain)` with `ret = -EEXIST; break;` (`680-681`), so `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main`) is not affected. However, `QubesOS/xen` `dev-qubes` commit `0bc9cd4722` re-applies the buggy patch `1011` verbatim.

- **Variants:**
  - `xenidx.py similar r43:xen/common/domctl.c:do_domctl -k 15`: checked `arch_do_domctl` (`xen/arch/x86/domctl.c:201-1349`, returns via `break` to caller `do_domctl` which calls `domctl_lock_release()`), `iommu_do_domctl` (`xen/drivers/passthrough/iommu.c:627-646`, returns to `do_domctl`), `do_paging_domctl_cont` (`xen/arch/x86/mm/paging.c:748-788`, releases `domctl_lock_release()` at line 773 on every path after `domctl_lock_acquire()` at line 769), `gdbsx_domctl`, `vm_event_domctl`, `monitor_domctl`, `hap_domctl` — none bypass `domctl_lock_release()`.
  - `xenidx.py query --tree r43 "early return without releasing spinlock domctl_lock" -k 15`: checked `domctl_lock_acquire` (`domctl.c:129-148`, unlocks `hypercall_deadlock_mutex` on failure), `domctl_lock_release` (`150-154`), `do_domctl` (`323-965`, all other `case` blocks after line 572 use `break` and reach line 955 `domctl_lock_release()`), `do_paging_domctl_cont` (`paging.c:769-774`, clean), and `hvm_set_param` (`xen/arch/x86/hvm/hvm.c:4293-4303`, `domctl_lock_release()` always runs when acquired). No other `domctl_lock` leak found.

- **Optional features / modes / parameters and Qubes defaults:**
  - Patch `1011` (`1011-Always-allocate-domid-sequentially-and-do-not-reuse-.patch`): enabled unconditionally in `qubes-vmm-xen` `release4.3` (`xen.spec.in:155`, `meta/r43/patches.tsv` row 70); guest cannot change it.
  - `CONFIG_XSM`: unset (`# CONFIG_XSM is not set` in `xen/.config` from `qubes-vmm-xen`), so dummy XSM (`XSM_PRIV`) restricts `XEN_DOMCTL_createdomain` to dom0; guest cannot change it.

- **Ratings:**
  - `defect: high` — Unambiguous permanent lock leak of both global `domctl_lock` and dom0's `hypercall_deadlock_mutex` on all three error exits added by Qubes patch `1011`, wedging all subsequent `domctl_lock`-acquiring hypercalls until hard power-off.
  - `trigger under Qubes defaults: low` — Only dom0 can call `XEN_DOMCTL_createdomain` directly (`XSM_PRIV`); reaching `rover >= DOMID_FIRST_RESERVED` indirectly requires 32,751 domain creations without reboot (already tracked under `QubesOS/qubes-vmm-xen#226`).

---

## LEAD X43-0012-02 | xen/common/domctl.c:370 | Pre-XSM domain lookups, type/IOMMU checks, and bounds checks in `do_domctl()` let any unprivileged guest enumerate active domids, PV-vs-HVM type, IOMMU presence, and host `paddr_bits`

- **Path from attacker to line:**
  1. Any unprivileged guest (PVH AppVM, HVM qube, PV64 stub domain, or driver domain) invokes hypercall `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:199,278`).
  2. `do_domctl()` (`xen/common/domctl.c:323`) copies the caller-supplied `struct xen_domctl` (`330`) and verifies `op->interface_version == XEN_DOMCTL_INTERFACE_VERSION` (`333-334`).
  3. Before any XSM check, `do_domctl()` executes:
     - `domctl.c:370-372`: `d = rcu_lock_domain_by_id(op->domain); if ( !d ) return -ESRCH;`
     - `domctl.c:391-403` (`XEN_DOMCTL_iomem_permission`): wrap check `(mfn + nr_mfns - 1) < mfn` returning `-EINVAL` before `xsm_iomem_permission()` (`401`).
     - `domctl.c:419-435` (`XEN_DOMCTL_memory_mapping`): wrap and `((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT))` checks returning `-EINVAL` before `xsm_iomem_mapping()` (`433`).
     - `domctl.c:480-495` (`XEN_DOMCTL_irq_permission`): `pirq >= current->domain->nr_pirqs` returning `-EINVAL` before `xsm_irq_permission()` (`493`).
     - `domctl.c:511-525` (`XEN_DOMCTL_set_target`): `e = get_domain_by_id(op->u.set_target.target)` returning `-ESRCH` (`513-517`), `d == e` returning `-EINVAL` (`519-520`), and `!is_hvm_domain(e)` returning `-EOPNOTSUPP` (`521-522`), all before `xsm_set_target(XSM_PRIV, d, e)` (`524`).
     - `domctl.c:535-543` (`XEN_DOMCTL_vm_event_op` with `XEN_VM_EVENT_GET_VERSION`): calls `vm_event_domctl()` (`xen/common/vm_event.c:597-600`) with no XSM check at all, returning `0` when `op->domain` exists.
     - `domctl.c:552-554` (`XEN_DOMCTL_get_device_group`): calls `iommu_do_domctl()` (`xen/drivers/passthrough/iommu.c:633-634`), returning `-EOPNOTSUPP` if `!is_iommu_enabled(d)` before `xsm_get_device_group()` (`xen/drivers/passthrough/pci.c:1713`).
     - `domctl.c:556-561` (`ioport_permission`, `ioport_mapping`, `bind_pt_irq`, `unbind_pt_irq`): dispatches to `arch_do_domctl()`, where `xen/arch/x86/domctl.c:229,539,577,622` check bounds and `!is_hvm_domain(d)` returning `-EINVAL` before their `xsm_*` checks.

- **What is controlled and what goes wrong:**
  Quoted code (`xen/common/domctl.c:369-374, 427-435, 511-543`):
  ```c
      default:
          d = rcu_lock_domain_by_id(op->domain);
          if ( !d )
              return -ESRCH;
          break;
      }
  ...
      case XEN_DOMCTL_memory_mapping:
      {
          ...
          ret = -EINVAL;
          if ( mfn_end < mfn || /* Wrap? */
               ((mfn | mfn_end) >> (paddr_bits - PAGE_SHIFT)) ||
               (gfn + nr_mfns - 1) < gfn ) /* Wrap? */
              goto domctl_out_unlock_domonly;

          ret = xsm_iomem_mapping(XSM_DM_PRIV, d, mfn, mfn_end, add);
  ...
      case XEN_DOMCTL_set_target:
      {
          struct domain *e = get_domain_by_id(op->u.set_target.target);

          ret = -ESRCH;
          if ( !e )
              goto domctl_out_unlock_domonly;

          if ( d == e )
              ret = -EINVAL;
          else if ( !is_hvm_domain(e) )
              ret = -EOPNOTSUPP;
          else
              ret = xsm_set_target(XSM_PRIV, d, e);
  ...
      case XEN_DOMCTL_vm_event_op:
          if ( op->u.vm_event_op.op == XEN_VM_EVENT_GET_VERSION )
          {
              /* No XSM check (and potentially d == NULL) here. */
              ret = vm_event_domctl(d, &op->u.vm_event_op);
              if ( !ret )
                  copyback = true;
              goto domctl_out_unlock_domonly;
          }
  ```
  - **Consequence 1 — Active `domid` enumeration (`shown`):** An unprivileged guest scanning `op->domain` across `0..32751` gets `-ESRCH` (`domctl.c:372`) for absent domains vs `-EPERM` for existing domains on any domctl in `r43` (and even with upstream commit `a89ca78901` applied in `r44`, still gets `0` vs `-EPERM` via `XEN_VM_EVENT_GET_VERSION` at `536-542`, `-EINVAL` vs `-EPERM` via invalid arguments to `iomem_permission`/`memory_mapping`/`irq_permission`, and `-ESRCH` vs `-EOPNOTSUPP`/`-EPERM` via `XEN_DOMCTL_set_target` with `op->domain = 0` and `target = X`). On Qubes OS, sequential non-reused domids (`patch 1011`) also let any guest track total qubes launched since boot and real-time qube start/stop timing.
  - **Consequence 2 — Cross-domain PV vs HVM/PVH type and refcnt=0 dying-state oracle (`shown`):** Calling `XEN_DOMCTL_set_target` with `op->domain = 0` (always exists) and `op->u.set_target.target = X` (`X != 0`) returns `-ESRCH` (`515`) if `X` does not exist or its `refcnt == 0` (`get_domain(e)` fails while `rcu_lock_domain_by_id(X)` still finds it), `-EOPNOTSUPP` (`522`) if `X` is a PV domain (dom0 or a PV64 stub domain such as `sys-net-dm`/`sys-usb-dm`), and `-EPERM` (`524`) if `X` is an HVM or PVH qube.
  - **Consequence 3 — Foreign IOMMU / PCI-passthrough status oracle (`shown`):** Calling `XEN_DOMCTL_get_device_group` (`552-554`) with `op->domain = X` returns `-EOPNOTSUPP` (`xen/drivers/passthrough/iommu.c:634`) if domain `X` has no IOMMU enabled (standard PVH AppVMs, DispVMs, HVM without PCI passthrough, PV64 stubdoms) vs `-EPERM` (`xen/drivers/passthrough/pci.c:1713`) if `X` has IOMMU/PCI passthrough enabled (`sys-net`, `sys-usb`, PCI-assigned HVMs).
  - **Consequence 4 — Host physical address width (`paddr_bits`) oracle (`shown`):** Calling `XEN_DOMCTL_memory_mapping` (`428-433`) with `op->domain = 0`, `first_gfn = 0`, `nr_mfns = 1`, and `first_mfn = 1UL << b` returns `-EINVAL` when `b >= paddr_bits - 12` and `-EPERM` when `b < paddr_bits - 12`, revealing the host CPU's exact `paddr_bits`.

- **Preconditions under Qubes defaults:**
  - None beyond running kernel-mode code in any unprivileged guest (PVH AppVM, HVM qube, PV64 stub domain, or driver domain).
  - `# CONFIG_XSM is not set` in Qubes `xen/.config` (dummy policy in `xen/include/xsm/dummy.h`); `__HYPERVISOR_domctl` is exposed in all hypercall tables (`xen/include/hypercall-defs.c:278`).
  - No hypervisor memory corruption or guest memory content disclosure occurs; the disclosed data is cross-domain metadata and host `paddr_bits`.

- **Decisive observation for a lab test:**
  From an unprivileged PVH AppVM on Qubes OS 4.3, issue `__HYPERVISOR_domctl` with `interface_version = XEN_DOMCTL_INTERFACE_VERSION`:
  1. `XEN_DOMCTL_set_target` with `domain = 0` and `target` iterating `0..64`: observe `-EINVAL` for `0`, `-EOPNOTSUPP` for every running PV64 stub domain (`-dm`), `-EPERM` for every running PVH/HVM qube, and `-ESRCH` for unused domids.
  2. `XEN_DOMCTL_get_device_group` with `domain` iterating active domids: observe `-EPERM` only for domains with IOMMU/PCI passthrough (`dom0`, `sys-net`, `sys-usb`) and `-EOPNOTSUPP` for all other running qubes.
  3. `XEN_DOMCTL_memory_mapping` with `domain = 0`, `first_gfn = 0`, `nr_mfns = 1`, `first_mfn = 1UL << b`: observe the `-EPERM` to `-EINVAL` transition at `b = paddr_bits - 12`.
  4. `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_GET_VERSION`) with `domain` iterating `0..64`: observe `0` for every active domid and `-ESRCH` (in `r43`) / `-EPERM` (in `r44`) for absent domids.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`dev-qubes` on `aws`, `/srv/qubes-lab/repos/xen`): commit `a89ca78901` (`2026-06-16`, Jan Beulich, "domctl: error code adjustment for unpriv callers") masked `-ESRCH` as `-EPERM` at `domctl.c:372` specifically so unprivileged callers cannot determine domain existence from error codes. That commit is **absent from `r43`**, and in both `r44` and newest upstream (`dev-qubes`), `git log -L 485,515:xen/common/domctl.c` and `git log -L 398,425:xen/common/domctl.c` confirm that `XEN_DOMCTL_set_target`, `XEN_DOMCTL_vm_event_op(XEN_VM_EVENT_GET_VERSION)`, `XEN_DOMCTL_iomem_permission`, `XEN_DOMCTL_memory_mapping`, and `XEN_DOMCTL_get_device_group` remain unfixed and completely bypass `a89ca78901`.
  - `xsa-history.tsv`: `XSA-217` (`e42c68e8b5`) added `!is_hvm_domain(e)` ahead of `xsm_set_target()`, and `XSA-492` (`4a93d1fb4f`) moved these sub-ops ahead of `xsm_domctl()`; no XSA addresses these pre-XSM oracles.
  - Tracker (`/srv/qubes-lab/tracker` on `aws`): overlaps `work/XF44-0018/FINDINGS.md` (`X44-0018-01`, same pre-XSM checks in `r44`) and `work/XF44-0161/FINDINGS.md` (`iommu_do_domctl` `is_iommu_enabled(d)`), as well as sibling cross-hypercall oracle leads `work/XF44-0016` (`rcu_lock_remote_domain_by_id`), `work/XF44-0126` (`do_paging_domctl_cont`), and `work/XF44-0131` (`mem_access_memop`); earlier verifiers (`work/XV-002`, `work/XV-014`) classified this oracle class as `code-note` (real inconsistency with `a89ca78901` without memory corruption or guest content disclosure). In `r43`, `domctl.c:372` additionally lacks `a89ca78901` and `domctl.c:480-508` still contains `XEN_DOMCTL_irq_permission`.

- **Other tree (`r44`) comparison:**
  `/srv/lanes/xenwave/trees/r44/xen/common/domctl.c` includes `a89ca78901` at line 372 (`return is_control_domain(current->domain) ? -ESRCH : -EPERM;`) and moved `XEN_DOMCTL_irq_permission` into `xen/arch/x86/domctl.c` (`345ca8b6e7`), but keeps the exact same pre-XSM code for `XEN_DOMCTL_set_target` (`491-505`), `XEN_DOMCTL_vm_event_op(XEN_VM_EVENT_GET_VERSION)` (`515-522`), `XEN_DOMCTL_iomem_permission` (`405-411`), `XEN_DOMCTL_memory_mapping` (`435-443`), `XEN_DOMCTL_get_device_group` (`532-534`), and `arch_do_domctl` dispatch (`536-544`).

- **Variants:**
  - `xenidx.py similar r43:xen/common/domctl.c:do_domctl -k 15`: checked `xen/arch/x86/domctl.c:arch_do_domctl` (rank 3: `ioport_permission` line 229, `bind_pt_irq` line 539, `unbind_pt_irq` line 577, `ioport_mapping` line 622 all check bounds or `!is_hvm_domain(d)` before `xsm_*`), `xen/drivers/passthrough/iommu.c:iommu_do_domctl` (rank 4: checks `is_iommu_enabled(d)` at line 633 before `xsm_get_device_group`), and `xen/arch/x86/mm/paging.c:do_paging_domctl_cont` (rank 9: returns `-ESRCH` at line 764 before `xsm_domctl` at line 766, also unfixed in `r44`).
  - `xenidx.py query --tree r43 "domain lookup by id and domain type check before xsm permission check returning ESRCH or EOPNOTSUPP" -k 15`: checked `xen/common/domain.c:get_domain_by_id` (rank 2, used by `XEN_DOMCTL_set_target`), `xen/common/domain.c:rcu_lock_remote_domain_by_id` (rank 3, returns `-ESRCH` before caller XSM checks in `dm_op`, `acquire_resource`, `p2m_add_foreign`, `mem_access_memop`), and `xen/common/domain.c:rcu_lock_domain_by_id` (rank 9, used at `domctl.c:370` and `do_paging_domctl_cont`).

- **Optional features / modes / parameters and Qubes defaults:**
  - `CONFIG_XSM`: unset (`# CONFIG_XSM is not set` in `xen/.config` from `qubes-vmm-xen`); dummy XSM in `xen/include/xsm/dummy.h` applies. Guest cannot change it.
  - Guest virtualization modes: AppVMs default to `pvh` (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`), and PCI-assigned qubes (`sys-net`, `sys-usb`) require `hvm` (`qubesvm.py:187-192`) paired with a PV64 Linux stub domain (`qubesvm.py:869,891`). Guest cannot change its mode; `__HYPERVISOR_domctl` is reachable from all of them (`hypercall-defs.c:278`).
  - Sequential non-reused domids (`Patch1011`, `qubes-vmm-xen/xen.spec.in:155`): enabled unconditionally on `release4.3`, amplifying domid enumeration into a monotonic qube-launch counter; guest cannot change it.

- **Ratings:**
  - `defect: medium` — Directly contradicts upstream Xen's stated design intent in commit `a89ca78901` (*"Unprivileged callers better wouldn't be in the position of figuring out domain existence from error codes"*) and leaks cross-domain metadata (active domids, PV vs HVM/PVH type, IOMMU/PCI-passthrough status, dying `refcnt == 0` state, and host `paddr_bits`) across the hypervisor boundary, though without memory corruption or guest memory content disclosure.
  - `trigger under Qubes defaults: high` — Directly reachable by every unprivileged PVH AppVM, HVM qube, PV64 stub domain, and driver domain on default Qubes OS 4.3 (and `r44` / `dev-qubes` for the pre-XSM sub-ops) with no special configuration or privileges.
