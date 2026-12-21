# Findings: X44-0131 (`xen/common/mem_access.c:1-129`, tree `r44`)

## LEAD X44-0131-01 | xen/common/mem_access.c:47 | Pre-XSM domain metadata disclosure via `rcu_lock_live_remote_domain_by_id()` and `p2m_mem_access_sanity_check()`

- **Path from attacker to the line:**
  1. Any unprivileged HVM/PVH qube, driver domain, or PV64 stub domain invokes `__HYPERVISOR_memory_op` (`cmd = XENMEM_access_op` = `21`, `arg` pointing to a guest-controlled `xen_mem_access_op_t`).
  2. PV64 stub domain: `pv_hypercall()` -> `do_memory_op()` (`xen/common/memory.c:1550`) -> `case XENMEM_access_op:` (`xen/common/memory.c:1810-1812`) -> `mem_access_memop()` (`xen/common/mem_access.c:31`).
  3. HVM/PVH 64-bit guest: `hvm_hypercall()` -> `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:22-37`) -> `do_memory_op()` (`xen/common/memory.c:1810-1812`) -> `mem_access_memop()` (`xen/common/mem_access.c:31`).
  4. HVM/PVH 32-bit compat guest: `hvm_memory_op()` (`xen/arch/x86/hvm/hypercall.c:35`) -> `compat_memory_op()` (`xen/common/compat/memory.c:338-352, 481`) -> `do_memory_op()` -> `mem_access_memop()`.
  5. Inside `mem_access_memop()` (`xen/common/mem_access.c:39-52`), `copy_from_guest(&mao, arg, 1)` reads `mao.domid`, then line 42 calls `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (`xen/common/domain.c:1292-1305`), then line 47 calls `p2m_mem_access_sanity_check(d)` (`xen/arch/x86/mm/mem_access.c:468-471`), all **before** line 50 calls `xsm_mem_access(XSM_DM_PRIV, d)`.

- **What the attacker controls and what goes wrong:**
  The guest controls `mao.domid` (16-bit `domid_t`). In `xen/common/mem_access.c:39-56`:
  ```c
      if ( copy_from_guest(&mao, arg, 1) )
          return -EFAULT;

      rc = rcu_lock_live_remote_domain_by_id(mao.domid, &d);
      if ( rc )
          return rc;

      rc = -EINVAL;
      if ( !p2m_mem_access_sanity_check(d) )
          goto out;

      rc = xsm_mem_access(XSM_DM_PRIV, d);
      if ( rc )
          goto out;

      rc = -ENODEV;
      if ( unlikely(!vm_event_check_ring(d->vm_event_monitor)) )
          goto out;
  ```
  Where `p2m_mem_access_sanity_check(d)` (`xen/arch/x86/mm/mem_access.c:468-471`) is:
  ```c
  bool p2m_mem_access_sanity_check(const struct domain *d)
  {
      return is_hvm_domain(d) && cpu_has_vmx && hap_enabled(d);
  }
  ```
  And `rcu_lock_live_remote_domain_by_id()` (`xen/common/domain.c:1292-1305`) returns `-ESRCH` if `dom` does not exist, `-EPERM` if `*d == current->domain`, and `-EINVAL` if `(*d)->is_dying` is non-zero.
  Because both `rcu_lock_live_remote_domain_by_id()` (line 42) and `p2m_mem_access_sanity_check()` (line 47) run before `xsm_mem_access(XSM_DM_PRIV, d)` (line 50) and before `vm_event_check_ring()` (line 55), calling `XENMEM_access_op` across arbitrary `domid` values yields distinct hypercall error codes:
  - **Consequence 1 (`shown`):** Foreign `domid` existence disclosure: nonexistent `domid`s return `-ESRCH`, while existing remote domains return `-EINVAL`, `-EPERM`, or `-ENODEV`.
  - **Consequence 2 (`shown`):** Foreign domain PV vs HVM/PVH type disclosure on Intel VMX hosts (`cpu_has_vmx == true`): live PV domains (such as dom0 and PV64 stub domains) fail `p2m_mem_access_sanity_check(d)` at line 47 and return `-EINVAL`, whereas live HVM/PVH domains (such as AppVMs and HVM qubes) pass line 47 and fail `xsm_mem_access()` at line 50 with `-EPERM` (or reach line 55 and return `-ENODEV` if the caller is that domain's stub domain).
  - **Consequence 3 (`shown`):** Foreign domain `is_dying` teardown-state disclosure on Intel VMX hosts: a foreign HVM/PVH domain transitions from returning `-EPERM` (live) to `-EINVAL` (dying, from `domain.c:1298-1301`) to `-ESRCH` (destroyed).
  - **Consequence 4 (`shown`):** On AMD SVM hosts (`cpu_has_vmx == false`), `p2m_mem_access_sanity_check(d)` always returns `false`, so all live remote domains return `-EINVAL` (still distinguishable from nonexistent domains returning `-ESRCH` and own `domid` returning `-EPERM`).
  - No domain memory is read or modified and no host instability occurs.

- **Preconditions under Qubes defaults:**
  - Any unprivileged guest (PVH AppVM, HVM qube, driver domain, or PV64 stub domain); no special privileges, no XSM policy, and no `vm_event` configuration required.
  - `CONFIG_VM_EVENT=y` is compiled in by default on x86_64 (`xen/common/Kconfig:179-182`, confirmed in `meta/r44/build/built-files.tsv` -> `common/mem_access.o`).
  - `CONFIG_XSM` is not set (`xen/.config`), so dummy XSM (`XSM_DM_PRIV`) is active at line 50.
  - PV vs HVM/PVH distinction and live vs dying distinction apply on Intel VMX+HAP hosts; domid existence disclosure applies on both Intel VMX and AMD SVM hosts.
  - Nothing left unestablished for reachability.

- **Decisive observation for a lab test:**
  From an unprivileged PVH AppVM on an Intel Qubes OS host, invoke `__HYPERVISOR_memory_op(XENMEM_access_op, &mao)` with `mao.domid` set to (a) an unused `domid`, (b) dom0 (`0`) or a running PV64 stubdom `domid`, (c) another running PVH/HVM AppVM's `domid`, and (d) an AppVM undergoing shutdown/teardown. Observe distinct return values: `-ESRCH` for unused `domid`, `-EINVAL` for PV domains (dom0/stubdom) and dying HVM/PVH domains, and `-EPERM` for live remote HVM/PVH domains (and own `domid`).

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `xen/common/mem_access.c:42-52` is byte-for-byte identical; `git log -L 42,57:xen/common/mem_access.c` shows line 50 was split from `xsm_vm_event_op` to `xsm_mem_access` in `0f5bff46db` (2015-04-09) and line 55 was updated in `15e4dd5e86` (2017-08-30), with `p2m_mem_access_sanity_check(d)` remaining before `xsm_mem_access()` since introduction.
  - `xsa-history.tsv`: no XSA recorded for `xen/common/mem_access.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`):
    - **Related / partially overlapping existing leads:** `work/XF44-0016/FINDINGS.md` filed `X44-0016-01` (`rcu_lock_remote_domain_by_id` at `xen/common/domain.c:1278`) and `X44-0016-02` (`rcu_lock_live_remote_domain_by_id` at `xen/common/domain.c:1298`), both citing `mem_access_memop()` (`xen/common/mem_access.c:42-52`) as a caller. Verifier `work/XV-002/VERIFY.md:140-160` classified both as `code-note` (minor error-code metadata leak, no memory/state exposure). This lead records the caller-side defect at `xen/common/mem_access.c:47` (`p2m_mem_access_sanity_check(d)` ordered before `xsm_mem_access(XSM_DM_PRIV, d)`), which causes the PV-vs-HVM/PVH classification oracle independently of `rcu_lock_live_remote_domain_by_id()`'s `is_dying` check.

- **Comparison with `r43`:**
  `diff -u /srv/lanes/xenwave/trees/r43/xen/common/mem_access.c /srv/lanes/xenwave/trees/r44/xen/common/mem_access.c` is empty (byte-for-byte identical in `r43` and `r44`).

- **Variants:**
  - `xenidx.py similar r44:xen/common/mem_access.c:mem_access_memop -k 15`: checked `do_memory_op` (`xen/common/memory.c:1550-2035`), `do_altp2m_op` (`xen/arch/x86/hvm/hvm.c:4557-4924`), `arch_memory_op` (`xen/arch/x86/mm.c:4757-4981`), `hvm_memory_op` (`xen/arch/x86/hvm/hypercall.c:22-38`).
    - In `do_memory_op`: `XENMEM_remove_from_physmap` (`xen/common/memory.c:1786-1788`) similarly checks `paging_mode_translate(d)` before `xsm_remove_from_physmap()` (`-EACCES` vs `-EPERM`), and `XENMEM_current_reservation`/`maximum_reservation`/`maximum_gpfn`/`add_to_physmap`/`add_to_physmap_batch`/`acquire_resource` return `-ESRCH` from `rcu_lock_*domain_by_*id` before XSM.
    - Contrast `mem_paging_memop()` (`xen/arch/x86/mm/mem_paging.c:438-444`, not built in Qubes) and `mem_sharing_memop()` (`xen/arch/x86/mm/mem_sharing.c:2007-2013`, not built in Qubes): both run `xsm_*` immediately after `rcu_lock_live_remote_domain_by_id()`, before any domain-type checks.
    - Contrast `do_dm_op` (`xen/arch/x86/hvm/dm.c:355-365`): also checks `!is_hvm_domain(d)` (`-EINVAL`) before `xsm_dm_op(XSM_DM_PRIV, d)` (`-EPERM`), same pre-XSM type-leak pattern (already noted under `XV-002` for `X44-0016-01`).
    - Contrast `do_domctl` (`xen/common/domctl.c:370-372`): explicitly masks `-ESRCH` as `-EPERM` for non-control domains.
  - `xenidx.py query --tree r44 "rcu_lock_live_remote_domain_by_id domain type check before xsm check" -k 15`: returned `rcu_lock_live_remote_domain_by_id`, `rcu_lock_remote_domain_by_id`, `rcu_lock_domain_by_id`, `rcu_lock_domain_by_any_id`, `get_domain_by_id`, `knownalive_domain_from_domid`, `gnttab_copy_lock_domain`, `get_domain_state`. All callers of `rcu_lock_live_remote_domain_by_id` in `r44` were checked: only `mem_access_memop()` is built under Qubes x86 config (`mem_paging.c` and `mem_sharing.c` are disabled in `xen/.config`; `ffa.c` is Arm-only).

- **Optional features / modes / parameters:**
  - `CONFIG_VM_EVENT`: enabled by default on x86 via `default X86` in `xen/common/Kconfig:179-182` and compiled into Qubes Xen (`meta/r44/build/built-files.tsv`: `common/mem_access.o`); guest cannot change it.
  - `CONFIG_XSM`: disabled in Qubes `qubes-vmm-xen/config` (`# CONFIG_XSM is not set`); guest cannot change it.
  - Intel VMX (`cpu_has_vmx`) + HAP (`hap_enabled`): standard on Intel Qubes hosts (`qubes-core-admin` creates HVM/PVH domains with HAP enabled); guest cannot change it.
  - `vm_event_monitor` ring: **not required** for this lead (line 55 executes after lines 42-52).

- **Ratings:**
  - `defect: low` — Checking domain-type state (`p2m_mem_access_sanity_check(d)`) and `is_dying` before `xsm_mem_access(XSM_DM_PRIV, d)` violates XSM check-before-inspect ordering and leaks foreign domain existence, PV-vs-HVM/PVH type, and dying state, but exposes no guest/hypervisor memory and causes no state corruption or DoS (consistent with verifier `XV-002` classifying the overlapping `X44-0016-01`/`X44-0016-02` helper leads as `code-note`).
  - `trigger under Qubes defaults: high` — Directly reachable from every unprivileged PVH/HVM AppVM, driver domain, and stub domain under Qubes OS 4.3 and 4.4 defaults with zero optional features enabled.

---

## LEAD X44-0131-02 | xen/common/mem_access.c:55 | Unsynchronized use-after-free read and TOCTOU race on `d->vm_event_monitor` against `vm_event_disable()`

- **Path from attacker to the line:**
  1. A compromised PV64 stub domain `S` (running QEMU for its target HVM qube `d`, so `S->target == d`) invokes `__HYPERVISOR_memory_op` (`cmd = XENMEM_access_op` = `21`, `mao.domid = d->domain_id`).
  2. `pv_hypercall()` -> `do_memory_op()` (`xen/common/memory.c:1550`) -> `case XENMEM_access_op:` (`xen/common/memory.c:1810-1812`) -> `mem_access_memop()` (`xen/common/mem_access.c:31`).
  3. Line 39: `copy_from_guest(&mao, arg, 1)` succeeds.
  4. Line 42: `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (`xen/common/domain.c:1292-1305`) succeeds while `d` is alive, acquiring **only** `rcu_read_lock(&d->rcu_lock)`.
  5. Line 47: `p2m_mem_access_sanity_check(d)` returns `true` (target `d` is an HVM domain with HAP on Intel VMX).
  6. Line 50: `xsm_mem_access(XSM_DM_PRIV, d)` (`xen/include/xsm/dummy.h:583-587, 93-95`) returns `0` because `S->target == d`.
  7. Line 55: `if ( unlikely(!vm_event_check_ring(d->vm_event_monitor)) )` reads `d->vm_event_monitor` and calls `vm_event_check_ring()` (`xen/common/vm_event.c:513-516`) without holding `domctl_lock` or any lock synchronized with `vm_event_disable()`.

- **What the attacker controls and what goes wrong:**
  The stub domain `S` controls the timing and repetition of `XENMEM_access_op` calls targeting `d` (including concurrent calls across its vCPUs or rapid looping while `d`'s `vm_event_monitor` ring is disabled or `d` is destroyed).
  In `xen/common/mem_access.c:42-56`:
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

      rc = -ENODEV;
      if ( unlikely(!vm_event_check_ring(d->vm_event_monitor)) )
          goto out;
  ```
  `vm_event_check_ring()` (`xen/common/vm_event.c:513-516`) dereferences the pointer passed to it:
  ```c
  bool vm_event_check_ring(struct vm_event_domain *ved)
  {
      return ved && ved->ring_page;
  }
  ```
  Concurrently, dom0 can execute `vm_event_disable(d, &d->vm_event_monitor)` (`xen/common/vm_event.c:184-224`) via **either**:
  - `do_domctl(XEN_DOMCTL_vm_event_op)` with `mode = XEN_DOMCTL_VM_EVENT_OP_MONITOR`, `op = XEN_VM_EVENT_DISABLE` (`xen/common/vm_event.c:710-718`), which holds `domctl_lock` and calls `domain_pause(d)` before `vm_event_disable(d, &d->vm_event_monitor)`; **or**
  - `do_domctl(XEN_DOMCTL_destroydomain)` -> `domain_kill(d)` (`xen/common/domain.c:1307-1348`), which holds `domctl_lock`, calls `domain_pause(d)`, sets `d->is_dying` (`DOMDYING_dying` -> `DOMDYING_dead`), and calls `vm_event_cleanup(d)` (`xen/common/domain.c:1346`, `xen/common/vm_event.c:581-585`) -> `vm_event_disable(d, &d->vm_event_monitor)` **before** `put_domain(d)` and **without** waiting for an RCU grace period.

  Inside `vm_event_disable()` (`xen/common/vm_event.c:213-224`):
  ```c
          destroy_ring_for_helper(&ved->ring_page, ved->ring_pg_struct);

          vm_event_cleanup_domain(d);

          spin_unlock(&ved->lock);
      }

      xfree(ved);
      *p_ved = NULL;

      return 0;
  ```
  Crucially:
  1. `domain_pause(d)` (`xen/common/domain.c:1639-1643`) pauses only `d`'s vCPUs; it does **not** pause `d`'s stub domain `S` (a separate `struct domain`), nor does `mem_access_memop()` acquire `domctl_lock`.
  2. `vm_event_disable()` frees `ved` synchronously with `xfree(ved)` (no RCU deferral / `call_rcu`) and even calls `xfree(ved)` at line 220 **before** clearing `*p_ved = NULL` (`d->vm_event_monitor = NULL`) at line 221.
  3. Thus a concurrent `mem_access_memop()` call from `S` (or from a concurrent dom0 thread) can load `ved = d->vm_event_monitor` either immediately before `xfree(ved)` or in the window between `xfree(ved)` (line 220) and `*p_ved = NULL` (line 221), and then dereference `ved->ring_page` in `vm_event_check_ring(ved)`.

  Consequences:
  - **Consequence 1 (`shown`):** Heap use-after-free read of `ved->ring_page` (`xen/common/vm_event.c:515`) from a `struct vm_event_domain` object freed by `xfree(ved)` (`xen/common/vm_event.c:220`).
  - **Consequence 2 (`inferred`):** If the freed `struct vm_event_domain` slab/xmalloc allocation is unmapped/poisoned (e.g. debug/poison builds) or triggers a page fault on freed Xen heap memory, this causes a Xen hypervisor crash (host DoS). If the freed chunk is immediately reallocated to another Xen heap object whose bytes at `offsetof(struct vm_event_domain, ring_page)` are non-zero, `vm_event_check_ring(ved)` erroneously returns `true` after `vm_event_disable()` has freed the monitor ring.
  - **Consequence 3 (`shown`):** TOCTOU race even without UAF: if line 55 observes `ved->ring_page != NULL` just before `vm_event_disable()` destroys the ring, `mem_access_memop()` proceeds into `p2m_set_mem_access()` / `p2m_set_mem_access_multi()` (`mem_access.c:69, 80`) after the monitor ring is disabled, installing P2M mem_access restrictions on `d` with no listener attached.

- **Preconditions under Qubes defaults:**
  - Attacker domain type: compromised PV64 stub domain `S` (`S->target == d`) for an HVM qube `d` on an Intel VMX+HAP host (`p2m_mem_access_sanity_check(d)` requires `cpu_has_vmx`).
  - **Critical precondition NOT met under Qubes defaults:** `d->vm_event_monitor` must be non-NULL (a VM event monitor ring must have been enabled on `d` by dom0 via `XEN_DOMCTL_vm_event_op` / `XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE`, and then disabled via `XEN_VM_EVENT_DISABLE` or torn down via `domain_kill(d)` while `S` is running).
  - Under Qubes defaults (`CONFIG_XSM` unset), `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_ENABLE`) is gated by `xsm_domctl(XSM_PRIV, d, op)` (`xen/common/domctl.c:550`, `xen/include/xsm/dummy.h:151-174`), so neither an AppVM nor a stub domain can enable `d->vm_event_monitor`.
  - Checked Qubes repositories (`/srv/qubes-lab/repos/{qubes-core-admin,qubes-core-libvirt,qubes-vmm-xen,qubes-vmm-xen-stubdom-linux}`): Qubes OS never calls `xc_monitor_enable()` or `XEN_DOMCTL_VM_EVENT_OP_MONITOR`, so `d->vm_event_monitor` is always `NULL` under Qubes defaults (`vm_event_check_ring(NULL)` short-circuits before dereferencing).
  - Therefore this UAF is only reachable if a user/administrator in dom0 explicitly attaches a VMI / VM-event monitor tool (e.g. `xen-access`, LibVMI, DRAKVUF) to an HVM qube with a stub domain (or triggers concurrent `XENMEM_access_op` from dom0 against `XEN_VM_EVENT_DISABLE` / `destroydomain`).
  - Also note: whether Xen's xmalloc/TLSF allocator unmaps freed pages immediately vs keeping them mapped in the xenheap pool depends on allocation size and heap state (not verified by live run here, as source review only).

- **Decisive observation for a lab test:**
  On an Intel VMX host running a Xen debug/poison build (or instrumented with ASAN/KASAN or a watchpoint/delay between `vm_event.c:220` `xfree(ved)` and `221` `*p_ved = NULL`), attach a monitor ring (`XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE`) to an HVM domain `d` that has a running PV64 stub domain `S`. While `S` continuously invokes `XENMEM_access_op` targeting `d`, have dom0 invoke `XEN_VM_EVENT_DISABLE` (or `xl destroy d` before destroying `S`). Observe a use-after-free read of `ved->ring_page` in `vm_event_check_ring()` called from `mem_access_memop()` (or in a poisoned build, `ved->ring_page` reading poison bytes `0xa5a5...` and `mem_access_memop()` wrongly passing line 55 instead of returning `-ENODEV`).

- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): both `xen/common/mem_access.c:55` and `xen/common/vm_event.c:220-221` (`xfree(ved); *p_ved = NULL;`) are unchanged and unfixed.
  - `git log -L 42,57:xen/common/mem_access.c` and `git log -L 215,224:xen/common/vm_event.c`: introduced by commit `15e4dd5e86` (2017-08-30, *"common/vm_event: Initialize vm_event lists on domain creation"*), which moved `struct vm_event_domain` allocation/deallocation from domain lifetime (`complete_domain_destroy`, post-RCU) into `vm_event_enable()` / `vm_event_disable()` (`xfree(ved)` before `*p_ved = NULL`), while `mem_access_memop()` remained protected only by `rcu_read_lock(&d->rcu_lock)`. Commit `27a94e914f` (2019-05-31) refactored `(*ved)` to `ved` / `*p_ved` while preserving the `xfree(ved); *p_ved = NULL;` order.
  - `xsa-history.tsv`: no XSA recorded for `xen/common/mem_access.c` or `xen/common/vm_event.c` covering this race.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no existing lead, advisory, or note** covers this UAF. (`work/XF44-0103/FINDINGS.md:154` checked `vm_event_disable` only for `free_xen_event_channel` and assumed `domctl_lock` serialized all callers, missing `mem_access_memop()`.)

- **Comparison with `r43`:**
  Identical code in `r43`: `xen/common/mem_access.c` has zero diff against `r44`, and `vm_event_disable()` / `vm_event_check_ring()` in `r43/xen/common/vm_event.c` are identical to `r44` (`diff -u` of `vm_event.c` only touches `IS_ENABLED(CONFIG_ALTP2M)` / `IS_ENABLED(CONFIG_VMTRACE)` in `vm_event_resume()`).

- **Variants:**
  - `xenidx.py similar r44:xen/common/mem_access.c:mem_access_memop -k 15`: checked `do_memory_op`, `do_altp2m_op`, `p2m_set_mem_access`, `p2m_set_mem_access_multi`, `p2m_get_mem_access`. None of those other `r44` hits dereference `d->vm_event_monitor` without pausing `d`.
  - `xenidx.py query --tree r44 "vm_event_check_ring pointer read racing with xfree in vm_event_disable" -k 15` plus full tree grep of `vm_event_check_ring(` across `r44/xen/`:
    1. **`xen/arch/x86/mm/mem_paging.c:447` (`mem_paging_memop`)** — **direct variant (not built in Qubes, `CONFIG_MEM_PAGING` unset):** identical pattern (`rcu_lock_live_remote_domain_by_id` -> `xsm_mem_paging(XSM_DM_PRIV, d)` -> `vm_event_check_ring(d->vm_event_paging)`) racing with `vm_event_disable(d, &d->vm_event_paging)` (`xfree(ved); *p_ved = NULL;`).
    2. `xen/arch/x86/mm/mem_access.c:174, 207` (`p2m_mem_access_check`): runs on `d`'s own vCPU (`v = current`), which is paused by `domain_pause(d)` before `vm_event_disable()` runs; safe against `vm_event_disable()`.
    3. `xen/common/vm_event.c:546, 553, 560` (`*_notification` event-channel callbacks calling `vm_event_resume(v->domain, v->domain->vm_event_*)`): `vm_event_disable()` calls `free_xen_event_channel(d, ved->xen_port)` (line 201, which takes `evtchn_write_lock` / closes the Xen-bound port) before `xfree(ved)` (line 220); however, if `notify_via_xen_event_channel` / `evtchn_send` runs concurrently without serializing past `vm_event_resume`, that belongs to chunk `X44-0299` (`xen/common/vm_event.c`) and was not audited beyond noting the pattern.
    4. `xen/arch/x86/livepatch.c:44, 48, 51` (`has_active_waitqueue(d->vm_event_*)`): runs inside livepatch stop-machine context, and `CONFIG_LIVEPATCH` is disabled in Qubes.

- **Optional features / modes / parameters:**
  - `CONFIG_VM_EVENT`: enabled by default on x86 (`xen/common/Kconfig:179-182`, built in Qubes `meta/r44/build/built-files.tsv`); guest cannot change it.
  - `d->vm_event_monitor` (VM event monitor ring): **off by default** in Qubes OS (`qubes-core-admin`, `qubes-core-libvirt`, `qubes-vmm-xen-stubdom-linux` never invoke `XEN_DOMCTL_vm_event_op` / `xc_monitor_enable`). Only dom0 (`XSM_PRIV`, `xen/common/domctl.c:550`) can enable it; an unprivileged guest or stub domain cannot enable it.
  - HVM qube with PV64 Linux stub domain: default for HVM qubes in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196-202`, `linux-stubdom` defaults to `True`); guest cannot change it.
  - Intel VMX + HAP: hardware-dependent (`cpu_has_vmx`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Genuine, unambiguous heap use-after-free read (plus TOCTOU) on `d->vm_event_monitor` (`ved->ring_page`) because `mem_access_memop()` holds only `rcu_read_lock(&d->rcu_lock)` while `vm_event_disable()` calls `xfree(ved)` synchronously and even before `*p_ved = NULL`, without pausing stub domains or holding a shared lock.
  - `trigger under Qubes defaults: low` — Unreachable under stock Qubes OS defaults because `d->vm_event_monitor` is `NULL` unless dom0 explicitly enables a VM event monitor (`XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE`, `XSM_PRIV` dom0-only) on an HVM qube; only triggerable when a dom0 VMI tool enables and then disables/tears down `vm_event_monitor` on a qube with a compromised stub domain.
