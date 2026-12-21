# Findings: X44-0016 (`xen/common/domain.c:1-1477`, r44)

## LEAD X44-0016-01 | xen/common/domain.c:1281 | Unprivileged foreign domain existence oracle via `rcu_lock_remote_domain_by_id()` returning `-ESRCH` before XSM checks

- **Path from the attacker to the line:**
  Any unprivileged HVM, PVH, or PV64 guest (including AppVMs, driver domains, and stub domains) can reach `rcu_lock_remote_domain_by_id()` through multiple hypercalls exposed in `xen/include/hypercall-defs.c:244,289` (`memory_op` and `dm_op` are enabled for `pv64`, `hvm64`, and `hvm32`):
  1. `__HYPERVISOR_dm_op` -> `do_dm_op()` (`xen/common/dm.c:22-41`) -> `dm_op()` (`xen/arch/x86/hvm/dm.c:355`) -> `rcu_lock_remote_domain_by_id(op_args->domid, &d)` (`xen/common/domain.c:1278-1281`), preceding `if (!is_hvm_domain(d)) return -EINVAL` (`dm.c:359-361`) and `xsm_dm_op(XSM_DM_PRIV, d)` (`dm.c:363`).
  2. `__HYPERVISOR_memory_op(XENMEM_acquire_resource)` -> `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:33`) or `do_memory_op()` (`xen/common/memory.c:2023-2026`) -> `acquire_resource()` (`xen/common/memory.c:1433`) -> `rcu_lock_remote_domain_by_id(xmar.domid, &d)` (`xen/common/domain.c:1278-1281`), preceding `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`memory.c:1437`).
  3. `__HYPERVISOR_memory_op(XENMEM_add_to_physmap_batch)` with `space = XENMAPSPACE_gmfn_foreign` and `domid = DOMID_SELF` -> `do_memory_op()` (`xen/common/memory.c:1730-1759`) -> `xenmem_add_to_physmap_batch()` (`xen/common/memory.c:1156`) -> `xenmem_add_to_physmap_one()` (`xen/arch/x86/mm/p2m.c:2042`) -> `p2m_add_foreign()` (`xen/arch/x86/mm/p2m.c:1919`) -> `rcu_lock_remote_domain_by_id(foreigndom, &fdom)` (`xen/common/domain.c:1278-1281`), preceding `xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom)` (`p2m.c:1928`).

- **What the attacker controls and what goes wrong:**
  The attacker supplies an arbitrary 16-bit target `domid_t` (`op_args->domid`, `xmar.domid`, or `xatpb.u.foreign_domid`). In `xen/common/domain.c:1278-1290`:
  ```c
  int rcu_lock_remote_domain_by_id(domid_t dom, struct domain **d)
  {
      if ( (*d = rcu_lock_domain_by_id(dom)) == NULL )
          return -ESRCH;

      if ( *d == current->domain )
      {
          rcu_unlock_domain(*d);
          return -EPERM;
      }

      return 0;
  }
  ```
  Because `rcu_lock_remote_domain_by_id()` unconditionally returns `-ESRCH` when `dom` does not exist—regardless of whether `current->domain` has control/DM privilege—while callers subsequently reject existing foreign domains with `-EPERM` from XSM (or `-EINVAL` for PV domains in `dm_op` at `xen/arch/x86/hvm/dm.c:359-361`), an unprivileged guest gets distinct error codes depending on foreign domain existence and type:
  - **Consequence 1 (shown):** Any unprivileged qube can enumerate every active domain ID on the host (`0..DOMID_FIRST_RESERVED-1`), learning the exact set of running qubes, their creation/destruction timing, and whether a given domid is alive (`-EPERM` or `-EINVAL`) versus nonexistent (`-ESRCH`).
  - **Consequence 2 (shown):** Via `dm_op()` (`xen/arch/x86/hvm/dm.c:355-365`), any unprivileged qube also distinguishes existing PV foreign domains (dom0 and HVM stub domains, which return `-EINVAL` at line 359 before `xsm_dm_op`) from existing HVM/PVH foreign domains (which reach `xsm_dm_op` and return `-EPERM`), exposing host workload topology and qube count/types across the isolation boundary.
  - Note: Upstream Xen explicitly treated this exact error-code leak in `do_domctl()` as an information disclosure bug to fix in commit `a89ca7890165` ("domctl: error code adjustment for unpriv callers", June 2026: `return is_control_domain(current->domain) ? -ESRCH : -EPERM;`), noting *"Unprivileged callers better wouldn't be in the position of figuring out domain existence from error codes."* That fix only covered `do_domctl()` and left `rcu_lock_remote_domain_by_id()` and its hypercall callers unaddressed.

- **Preconditions under Qubes defaults:**
  None beyond running code in any untrusted HVM qube, PVH qube, driver domain, or PV64 stub domain capable of issuing hypercalls (kernel privilege inside the guest). Under Qubes defaults, XSM is disabled (dummy policy, `CONFIG_XSM` unset), `CONFIG_HVM=y`, `CONFIG_PV=y`, `altp2m` is disabled and `nested_virt` is disabled (so `arch_acquire_resource_check(currd)` in `xen/arch/x86/mm/p2m-basic.c:224-226` returns `true` for all Qubes qubes). No special boot parameter or optional feature is needed.

- **Decisive observation for a lab test:**
  From an unprivileged PVH or HVM qube on Qubes OS, invoke `__HYPERVISOR_memory_op(XENMEM_acquire_resource)` (with `pad=0`, `frame=0`, `nr_frames=0`) and `__HYPERVISOR_dm_op` (with `nr_bufs=1` and a valid buffer header) across candidate `domid` values: observe `-ESRCH` (`-3`) for unused domids, `-EPERM` (`-1`) for existing foreign HVM/PVH qubes, and (with `dm_op`) `-EINVAL` (`-22`) for dom0 and PV64 stub domains, confirming full live enumeration of foreign domain IDs and PV vs HVM/PVH classification without any cross-domain permission.

- **Duplicate search:**
  - Newest upstream (`ssh aws`, `/srv/qubes-lab/repos/xen` `HEAD` `dev-qubes`): `xen/common/domain.c:1278-1290`, `xen/arch/x86/hvm/dm.c:355-365`, `xen/common/memory.c:1413-1419`, and `xen/arch/x86/mm/p2m.c:1923-1934` are unchanged and still return `-ESRCH` before XSM. `git log -L 1278,1305:xen/common/domain.c` shows only two commits (`02be82737e06` in 2012 and `79cd41ecce31` in 2013).
  - `xsa-history.tsv`: no XSA covers `rcu_lock_remote_domain_by_id()` or pre-XSM `-ESRCH` leaks in `xen/common/domain.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`, `JUDGE-QUEUE`): no finding or advisory covers `rcu_lock_remote_domain_by_id()` (earlier calibration chunk `XFC-0002` noted a distinct pre-XSM oracle in `evtchn_alloc_unbound`).

- **Comparison with r43:**
  Identical code in r43: `xen/common/domain.c:978-990`, `xen/arch/x86/hvm/dm.c:354-365`, `xen/common/memory.c:1279-1285`, and `xen/arch/x86/mm/p2m.c` all exhibit the exact same pre-XSM `-ESRCH` / `-EINVAL` leak.

- **Variants checked:**
  - `xenidx.py similar r44:xen/common/domain.c:rcu_lock_remote_domain_by_id`: checked `rcu_lock_live_remote_domain_by_id` (see Lead `X44-0016-02`), `rcu_lock_domain_by_id` (callers `do_domctl` fixed in `a89ca7890165`; `XENMEM_claim_pages` at `memory.c:1833-1838` returns `-EINVAL` for NULL vs `-EPERM` from `xsm_claim_pages` — same pre-XSM existence leak outside this chunk; `SCHEDOP_remote_shutdown` at `sched/core.c:1983-1988` returns `-ESRCH` vs `-EPERM` — same pre-XSM existence leak outside this chunk), `rcu_lock_domain_by_any_id` (callers `evtchn_alloc_unbound`, `evtchn_status`, `XENMEM_add_to_physmap(_batch)` also return `-ESRCH` before XSM, outside this chunk), and `get_domain_by_id` (caller `XEN_DOMCTL_set_target` in `domctl.c:492-503` runs only after `do_domctl` looks up `op->domain`, so an unprivileged guest passing its own `op->domain` reaches `get_domain_by_id(op->u.set_target.target)` and sees `-ESRCH` vs `-EINVAL`/`-EOPNOTSUPP`/`-EPERM` before `xsm_set_target` — outside this chunk).
  - `xenidx.py query --tree r44 "rcu_lock_domain_by_id or rcu_lock_remote_domain_by_id returning ESRCH before XSM permission check"`: returned `rcu_lock_remote_domain_by_id`, `rcu_lock_domain_by_id`, `rcu_lock_live_remote_domain_by_id`, `rcu_lock_domain_by_any_id`, `gnttab_copy_lock_domain`, and `get_domain_by_id`; `gnttab_copy_lock_domain` sets `GNTST_bad_domain` in grant copy where cross-domain visibility is inherent to grant ops.

- **Optional features / Qubes defaults:**
  - `CONFIG_HVM=y`, `CONFIG_PV=y`, `CONFIG_XSM` unset (dummy policy): Qubes `xen/.config` defaults (`trees/r44/xen/.config`). Guest cannot change.
  - `HVM_PARAM_ALTP2M == XEN_ALTP2M_disabled` and `!nestedhvm_enabled(d)` (required for `acquire_resource` and `p2m_add_foreign`, not required for `dm_op`): Qubes libvirt template `qubes-core-admin/templates/libvirt/xen.xml:25` explicitly disables nested HVM and leaves altp2m disabled. Guest cannot enable either.

- **Ratings:**
  - `defect: medium` — Clear missing privilege check on error-code normalization before XSM enforcement, matching the exact class upstream fixed in `do_domctl` (`a89ca7890165`), though the impact is cross-domain metadata disclosure (domain existence and PV/HVM type) rather than memory corruption or guest memory content disclosure.
  - `trigger under Qubes defaults: high` — Triggerable by any unprivileged HVM, PVH, or PV64 guest under default Qubes OS 4.3 and 4.4 configurations with zero special preconditions.

---

## LEAD X44-0016-02 | xen/common/domain.c:1298 | Unprivileged foreign domain `is_dying` state oracle via `rcu_lock_live_remote_domain_by_id()` before XSM check

- **Path from the attacker to the line:**
  Any unprivileged HVM, PVH, or PV64 guest invokes `__HYPERVISOR_memory_op(XENMEM_access_op)`:
  1. `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:33`) or `do_memory_op()` (`xen/common/memory.c:1810-1811`)
  2. `mem_access_memop()` (`xen/common/mem_access.c:31-52`)
  3. `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (`xen/common/domain.c:1292-1305`)
  4. Followed by `if (!p2m_mem_access_sanity_check(d))` (`mem_access.c:46-48`, returning `-EINVAL`) and only then `xsm_mem_access(XSM_DM_PRIV, d)` (`mem_access.c:50`, returning `-EPERM`) and `vm_event_check_ring(d->vm_event_monitor)` (`mem_access.c:55`, returning `-ENODEV`).

- **What the attacker controls and what goes wrong:**
  The attacker controls `mao.domid` (16-bit `domid_t`) in the `xen_mem_access_op_t` struct copied at `xen/common/mem_access.c:39`. In `xen/common/domain.c:1292-1305`:
  ```c
  int rcu_lock_live_remote_domain_by_id(domid_t dom, struct domain **d)
  {
      int rv;
      rv = rcu_lock_remote_domain_by_id(dom, d);
      if ( rv )
          return rv;
      if ( (*d)->is_dying )
      {
          rcu_unlock_domain(*d);
          return -EINVAL;
      }

      return 0;
  }
  ```
  And in `xen/common/mem_access.c:42-52`:
  ```c
      rc = rcu_lock_live_remote_domain_by_id(mao.domid, &d);
      if ( rc )
          return rc;

      rc = -EINVAL;
      if ( !p2m_mem_access_sanity_check(d) )
          goto out;

      rc = xsm_mem_access(XSM_DM_PRIV, d);
      if ( rc )
          goto out;
  ```
  Because `rcu_lock_live_remote_domain_by_id()` checks `(*d)->is_dying` and returns `-EINVAL` before the caller's `xsm_mem_access()` check (which returns `-EPERM`), and because `mem_access.c` is compiled in Qubes (`CONFIG_VM_EVENT=y` by `default X86` in `xen/common/Kconfig:179-182`, confirmed in `meta/r44/build/built-files.tsv`), an unprivileged guest invoking `XENMEM_access_op` observes:
  - **Consequence 1 (shown):** On Intel VMX hosts (`cpu_has_vmx == true`), for any existing foreign HVM/PVH domain (with HAP enabled), `XENMEM_access_op` returns `-EPERM` while the domain is alive (`is_dying == DOMDYING_alive`), flips to `-EINVAL` the moment the domain enters `DOMDYING_dying`/`DOMDYING_dead` during teardown, and then flips to `-ESRCH` once removed from `domain_hash`. An unprivileged guest can therefore monitor not only existence and HVM/HAP vs PV type, but also real-time teardown/dying transitions (including zombie domains stuck in `DOMDYING_dying`/`DOMDYING_dead`) of arbitrary foreign qubes without any XSM permission.
  - **Consequence 2 (shown):** Even on AMD SVM hosts (`cpu_has_vmx == false`, where `p2m_mem_access_sanity_check()` returns `false` -> `-EINVAL`), `rcu_lock_live_remote_domain_by_id()` still runs before `xsm_mem_access()` and leaks domain existence (`-ESRCH` vs `-EINVAL`) and self-ID (`-EPERM`).

- **Preconditions under Qubes defaults:**
  - `CONFIG_VM_EVENT=y` (compiled by default on x86_64 in Qubes r44 and r43; verified in `meta/r44/build/built-files.tsv`). Note that `vm_event` does **not** need to be enabled on any domain because `vm_event_check_ring()` (`mem_access.c:55`) runs *after* `rcu_lock_live_remote_domain_by_id()`, `p2m_mem_access_sanity_check()`, and `xsm_mem_access()`.
  - Full `is_dying` discrimination (`-EPERM` vs `-EINVAL`) requires an Intel VMX host (`cpu_has_vmx && hap_enabled(d)` in `xen/arch/x86/mm/mem_access.c:470`); existence discrimination (`-ESRCH` vs `-EINVAL`) works on both Intel and AMD hosts.
  - Any unprivileged HVM, PVH, or PV64 guest with guest-kernel execution can issue `XENMEM_access_op`.

- **Decisive observation for a lab test:**
  On an Intel VMX Qubes OS host, from an unprivileged qube, call `__HYPERVISOR_memory_op(XENMEM_access_op)` with `mao.domid` set to another running PVH or HVM qube: observe `-EPERM` (`-1`) while the target qube is running, `-EINVAL` (`-22`) while the target qube is shutting down/dying (`d->is_dying != 0`) or paused in teardown, and `-ESRCH` (`-3`) after destruction completes.

- **Duplicate search:**
  - Newest upstream (`ssh aws`, `/srv/qubes-lab/repos/xen` `HEAD` `dev-qubes`): `xen/common/domain.c:1292-1305` and `xen/common/mem_access.c:42-52` are unchanged. `git log -L 1292,1305:xen/common/domain.c` shows only the original introduction commit `79cd41ecce31` (2013).
  - `xsa-history.tsv`: no XSA covers `rcu_lock_live_remote_domain_by_id()`.
  - Tracker grep (`/srv/qubes-lab/tracker`, `JUDGE-QUEUE`): no finding or advisory covers `rcu_lock_live_remote_domain_by_id()`; `ENTRY-XEN-20261217/reviews.md:145` noted that `mem_access_memop` is gated by `xsm_mem_access` and `vm_event_check_ring` at lines 50-55, overlooking that lines 42-48 execute before `xsm_mem_access` and leak `is_dying`, existence, and `p2m_mem_access_sanity_check` via error codes.

- **Comparison with r43:**
  Identical code in r43: `xen/common/domain.c:992-1005` and `xen/common/mem_access.c:42-52` are byte-for-byte equivalent.

- **Variants checked:**
  - `xenidx.py similar r44:xen/common/domain.c:rcu_lock_live_remote_domain_by_id`: checked `rcu_lock_remote_domain_by_id` (Lead `X44-0016-01`), `rcu_lock_domain_by_id`, `rcu_lock_domain_by_any_id`, `knownalive_domain_from_domid`, `get_domain_by_id`, and all callers of `rcu_lock_live_remote_domain_by_id`: `mem_access_memop` (built in Qubes), `mem_sharing_domctl` and `mem_paging_domctl` (not built: `CONFIG_MEM_SHARING` and `CONFIG_MEM_PAGING` are unset in Qubes `xen/.config`), and `ffa.c` (Arm-only, not built).
  - `xenidx.py query --tree r44 "look up remote domain by domid returning ESRCH or EINVAL before XSM permission check"`: verified all top hypervisor hits (`rcu_lock_remote_domain_by_id`, `domid_to_domain`, `get_domain_by_id`, `knownalive_domain_from_domid`, `rcu_lock_live_remote_domain_by_id`, `get_domain_state`, `rcu_lock_domain_by_id`, `rcu_lock_domain_by_any_id`). Notably, `XENMEM_claim_pages` (`xen/common/memory.c:1833-1840`) checks `d->is_dying` *after* `xsm_claim_pages`, avoiding the `is_dying` leak that `rcu_lock_live_remote_domain_by_id()` introduces.

- **Optional features / Qubes defaults:**
  - `CONFIG_VM_EVENT=y`: enabled by default on x86 (`xen/common/Kconfig:179-182`, confirmed compiled in `meta/r44/build/built-files.tsv`). Guest cannot change.
  - `cpu_has_vmx`: hardware-dependent (true on Intel hosts such as Qubes Intel systems; false on AMD SVM hosts where only existence `-ESRCH` vs `-EINVAL` leaks). Guest cannot change.
  - `hap_enabled(d)`: enabled by default for all Qubes PVH and HVM qubes (`CONFIG_SHADOW_PAGING` is unset). Guest cannot change.

- **Ratings:**
  - `defect: medium` — Pre-XSM state inspection (`is_dying` returning `-EINVAL` before `xsm_mem_access`) leaks foreign domain lifecycle state alongside existence; compare `XENMEM_claim_pages` (`memory.c:1837-1840`), which explicitly defers its `d->is_dying` check until after `xsm_claim_pages()`.
  - `trigger under Qubes defaults: high` — Triggerable by any unprivileged qube on default Qubes OS 4.3 and 4.4 Intel VMX systems without `vm_event` enabled on any domain (and existence oracle works on AMD as well).

---

## Non-security dom0-only observation (not a guest-triggerable lead)

- **`domain_create()` (`xen/common/domain.c:883-924`) early-exit `domid_bitmap` leak:** When `XEN_DOMCTL_createdomain` (`xen/common/domctl.c:676-690`) allocates a `domid` via `domid_alloc()` and calls `domain_create()`, commit `656b9ca03bd3` removed `domid_free(domid)` from `domctl.c` under the assumption that `domain_create()` always cleans up via `_domain_destroy()` -> `domid_free()`. However, three early error returns in `domain_create()` (`domain.c:884` on `sanitise_domain_config()` failure, `domain.c:887` on `alloc_domain_struct()` OOM, and `domain.c:923` on late_hwdom check) return `ERR_PTR(...)` directly without calling `domid_free(domid)`, leaving that bit permanently set in `domid_bitmap`. Because `XEN_DOMCTL_createdomain` requires `XSM_PRIV` (dom0-only) and Qubes' `domid_alloc()` does not reuse domids sequentially anyway, this is not reachable by any untrusted guest and is recorded here for completeness rather than as a security lead.
