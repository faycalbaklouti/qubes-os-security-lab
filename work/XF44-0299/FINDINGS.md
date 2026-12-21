# Findings — Chunk X44-0299 (`xen/common/vm_event.c:1-825`, tree `r44`)

Summary: 3 leads total — **2 new dom0-only `code-note` memory-safety defects** (`X44-0299-01`, `X44-0299-02`) and **1 G-class security lead** (`X44-0299-03`, cross-referencing the `do_domctl` side already tracked in `XF44-0018`, `XF43-0012`, and `XV-017`/`V-017-05`).

---

## LEAD X44-0299-01 | xen/common/vm_event.c:53 | [code-note] NULL-pointer dereference and union type confusion on d->arch.hvm.params when enabling monitor ring on a PV domain

- **Classification:** `code-note` (not security under Qubes threat model; requires dom0 `XSM_PRIV` under Qubes defaults).
- **Path:**
  1. Control domain (dom0; or a domain granted `DOMAIN2__VM_EVENT` under Flask XSM) invokes `__HYPERVISOR_domctl` with `op->cmd = XEN_DOMCTL_vm_event_op`, `op->domain = <pv_domid>` (any live PV domain with at least one vCPU, e.g., a PV64 stub domain), `op->u.vm_event_op.mode = XEN_DOMCTL_VM_EVENT_OP_MONITOR`, `op->u.vm_event_op.op = XEN_VM_EVENT_ENABLE`.
  2. `do_domctl()` (`xen/common/domctl.c:370, 550, 877`) resolves `d`, passes `xsm_domctl(XSM_PRIV, d, op)`, acquires `domctl_lock`, and calls `vm_event_domctl(d, &op->u.vm_event_op)`.
  3. `vm_event_domctl()` (`xen/common/vm_event.c:606-631, 695-708`) verifies `d != NULL`, `d != current->domain`, `!d->is_dying`, and `d->vcpu[0] != NULL`, then executes `case XEN_DOMCTL_VM_EVENT_OP_MONITOR:` -> `case XEN_VM_EVENT_ENABLE:` -> `arch_monitor_init_domain(d)` (which allocates `d->arch.monitor.msr_bitmap` without checking `is_hvm_domain(d)`) -> `vm_event_enable(d, vec, &d->vm_event_monitor, _VPF_mem_access, HVM_PARAM_MONITOR_RING_PFN, monitor_notification)`.
  4. `vm_event_enable()` (`xen/common/vm_event.c:53`) immediately executes `unsigned long ring_gfn = d->arch.hvm.params[param];` (`param == HVM_PARAM_MONITOR_RING_PFN == 28`).
- **What goes wrong:**
  Unlike `XEN_DOMCTL_VM_EVENT_OP_PAGING` (`vm_event.c:654`, checks `hap_enabled(d)`) and `XEN_DOMCTL_VM_EVENT_OP_SHARING` (`vm_event.c:746`, checks `hap_enabled(d)`), `XEN_DOMCTL_VM_EVENT_OP_MONITOR` (`vm_event.c:695-708`) checks neither `is_hvm_domain(d)` nor `has_hvm_params(d)`. On x86, `struct arch_domain` (`xen/arch/x86/include/asm/domain.h:343-346`) places `struct pv_domain pv` (`sizeof == 64` bytes in `r44` DWARF) and `struct hvm_domain hvm` (`sizeof == 344` bytes) in an anonymous union, and `d->arch.hvm.params` is a `uint64_t *` pointer (`xen/arch/x86/include/asm/hvm/domain.h:93`, offset `0x318` in `struct domain`, well past the 64-byte `pv_domain`) allocated only by `hvm_domain_initialise()` (`xen/arch/x86/hvm/hvm.c:635`) for HVM domains (`xen/arch/x86/domain.c:904-908`). Because `alloc_domain_struct()` zero-initializes `struct domain` (`xen/common/domain.c:335`), `d->arch.hvm.params` is `NULL` for every PV domain.
  ```c
  /* xen/common/vm_event.c:44-53 */
  static int vm_event_enable(
      struct domain *d,
      struct xen_domctl_vm_event_op *vec,
      struct vm_event_domain **p_ved,
      int pause_flag,
      int param,
      xen_event_channel_notification_t notification_fn)
  {
      int rc;
      unsigned long ring_gfn = d->arch.hvm.params[param];
  ```
  In the compiled `r44` release hypervisor (`xen-syms`, `vm_event_domctl+0xc9..0xd8`, where `vm_event_enable` is inlined), Xen unconditionally loads `d->arch.hvm.params` (`mov 0x318(%rbx), %rax`) and dereferences `0xe0(%rax)` (`28 * 8`) even before branching on `*p_ved != NULL`, producing a deterministic ring-0 page fault at `0x00000000000000e0` and crashing the host.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_VM_EVENT=y` and `CONFIG_MEM_ACCESS=y` (enabled in Qubes `r44` and `r43` `xen/.config`).
  - A live PV target domain with >= 1 vCPU (present on Qubes OS whenever any HVM qube runs with a PV64 stub domain).
  - Caller must pass `xsm_domctl(XSM_PRIV, d, op)` — dom0 only under Qubes defaults (`CONFIG_XSM` is not set). Qubes OS never calls `XEN_DOMCTL_VM_EVENT_OP_MONITOR` by default.
  - Note: Under a non-Qubes `CONFIG_XSM=y` Flask policy that delegates `DOMAIN2__VM_EVENT` to an unprivileged introspection domain, that domain could trigger this host crash directly against any PV domain it has permission over.
- **Decisive observation for a lab test:**
  From dom0 against a live PV domain (e.g., a PV stub domain), issuing `XEN_DOMCTL_vm_event_op` with `mode = XEN_DOMCTL_VM_EVENT_OP_MONITOR` and `op = XEN_VM_EVENT_ENABLE` triggers a Xen hypervisor fatal page fault at linear address `0x00000000000000e0` inside `vm_event_domctl` instead of returning `-EOPNOTSUPP` / `-EINVAL`.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `xen/common/vm_event.c` has zero diff against `r44`; `git log -L 44,66:xen/common/vm_event.c` and `-L 695,725:xen/common/vm_event.c` confirm `d->arch.hvm.params[param]` has lacked an `is_hvm_domain(d)` check since `vm_event_enable` was introduced.
  - `xsa-history.tsv`: `xen/common/vm_event.c` lists only `XSA-492` (`b4a7c17146f4`), which did not add a domain-type check.
  - Tracker (`/srv/qubes-lab/tracker`): grepped for `vm_event_enable` and `hvm.params` — no existing lead or advisory reports this defect.
- **Other tree (`r43`):** Identical bug present in `r43` (`xen/common/vm_event.c:53` and `695-708` have zero diff against `r44`).
- **Variant check (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/vm_event.c:vm_event_enable -k 10`: checked `vm_event_domctl` (same path; `PAGING` at line 654 and `SHARING` at line 746 both guard with `hap_enabled(d)`).
  - `xenidx.py query --tree r44 "access arch.hvm.params without checking is_hvm_domain" -k 10` plus grep of `hvm.params` across `r44/xen/`: checked `hvmop_set_param` (`hvm.c:4404`, guards `is_hvm_domain(d)`), `hvmop_get_param` (`hvm.c:4514`, guards `is_hvm_domain(d)`), `viridian_feature_mask` (`asm/hvm/hvm.h:521`, guards `has_hvm_params(d)` and `is_hvm_domain(d)`), `hvm_copy_context_and_params` (not built, `CONFIG_MEM_SHARING` unset, uses `hvm_get_param`/`hvm_set_param`). `vm_event_enable` is the only unguarded x86 dereference of `d->arch.hvm.params`.
- **Ratings:**
  - `defect: high` — deterministic ring-0 NULL-pointer dereference (`0xe0`) and union type confusion verified in both source and compiled `r44` `xen-syms` disassembly.
  - `trigger under Qubes defaults: low` — gated by `xsm_domctl(XSM_PRIV)` (dom0 only with `CONFIG_XSM` unset), and Qubes OS never enables `vm_event` monitor rings.

---

## LEAD X44-0299-02 | xen/common/vm_event.c:220 | [code-note] Heap use-after-free and unmapped ring dereference between vm_event_disable() and monitor_notification()/vm_event_resume()

- **Classification:** `code-note` (not security under Qubes defaults; both ring teardown and event-channel notification consumer are dom0 under Qubes defaults; note also that the same `xfree(ved); *p_ved = NULL;` teardown bug is already tracked on the stubdom-reachable `mem_access_memop()` -> `vm_event_check_ring()` path in `XF44-0131` as `X44-0131-02`).
- **Path:**
  1. Control domain (dom0; or a Flask-authorized monitoring domain) enables a `vm_event` monitor ring on target HVM domain `d` (`vm_event_enable()` registers `monitor_notification` on `ved->xen_port` via `alloc_unbound_xen_event_channel(d, 0, current->domain->domain_id, monitor_notification)` at `vm_event.c:87-89`) and binds an interdomain event channel `lport` to `(d, ved->xen_port)`.
  2. **Thread A (consumer vCPU in dom0 or helper domain):** invokes `EVTCHNOP_send` on `lport` -> `evtchn_send()` (`xen/common/event_channel.c:847-885`):
     - Acquires `evtchn_read_lock(lchn)` (line 856), reads `fn = xen_notification_fn(rchn)` (`monitor_notification`) and `rv = rd->vcpu[0]` (lines 878-879), takes `rcu_lock_domain(rd)` (line 881), **releases `evtchn_read_unlock(lchn)` (line 882)**, and calls `fn(rv, rport)` = `monitor_notification(rv, rport)` (`xen/common/vm_event.c:551-554`) holding only `rcu_lock_domain(rd)`.
     - `monitor_notification()` reads `v->domain->vm_event_monitor` (line 553) and calls `vm_event_resume(v->domain, v->domain->vm_event_monitor)` (`vm_event.c:357-454`), which calls `vm_event_check_ring(ved)` locklessly (line 371), loops `while (vm_event_get_response(d, ved, &rsp))` (`vm_event.c:314-347, 375`), and handles responses using `v->arch.vm_event` (`vm_event.c:417-449`).
  3. **Thread B (dom0):** concurrently disables the monitor ring via `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_DISABLE`, `vm_event.c:710-718`) or destroys `d` via `XEN_DOMCTL_destroydomain` -> `domain_kill(d)` -> `vm_event_cleanup(d)` (`xen/common/domain.c:1346`, `vm_event.c:581-585`) -> `vm_event_disable(d, &d->vm_event_monitor)` (`vm_event.c:184-224`).
- **What goes wrong:**
  `vm_event_disable()` holds `domctl_lock` and `domain_pause(d)`, neither of which blocks Thread A (which runs in dom0 or the helper domain and holds neither `domctl_lock` nor `lchn->lock` after `event_channel.c:882`). Consequently, `free_xen_event_channel(d, ved->xen_port)` (`vm_event.c:201`) closes the event channel immediately without waiting for in-flight `monitor_notification()` / `vm_event_resume()` calls to finish, and `vm_event_disable()` proceeds to tear down every object Thread A is using:
  ```c
  /* xen/common/vm_event.c:201-224 */
          free_xen_event_channel(d, ved->xen_port);
          ...
          destroy_ring_for_helper(&ved->ring_page, ved->ring_pg_struct);

          vm_event_cleanup_domain(d);

          spin_unlock(&ved->lock);
      }

      xfree(ved);
      *p_ved = NULL;
  ```
  This opens four distinct memory-safety faults inside `xen/common/vm_event.c`:
  1. **Heap UAF read on `ved->ring_page` (`vm_event.c:553, 371, 515`):** Thread A loads `ved = v->domain->vm_event_monitor` before `*p_ved = NULL` (`221`) and dereferences `ved->ring_page` after synchronous `xfree(ved)` (`220`) with no RCU deferral.
  2. **Heap UAF write on `ved->lock` (`vm_event.c:321, 375`):** Thread A passes `vm_event_check_ring(ved)` (`371`) before teardown (or loops back to `while (vm_event_get_response(d, ved, &rsp))` at `375`) and executes `spin_lock(&ved->lock)` on the `xfree`'d `struct vm_event_domain`.
  3. **Unmapped VMAP / freed-page dereference on `front_ring->sring->rsp_prod` (`vm_event.c:321-326`):** `vm_event_get_response()` takes `spin_lock(&ved->lock)` without re-checking `ved->ring_page != NULL`. Even if Thread A acquires `ved->lock` right after `vm_event_disable()` releases it at `217` (before `xfree(ved)` at `220`), `destroy_ring_for_helper()` (`213`) has already called `unmap_domain_page_global()` (`vunmap`) and `put_page_and_type()`, leaving `ved->front_ring.sring` pointing to an unmapped VMAP address that line `326` (`RING_HAS_UNCONSUMED_RESPONSES(front_ring)`) immediately dereferences.
  4. **Heap UAF write / NULL-pointer dereference on `v->arch.vm_event` (`vm_event.c:417-449`):** After `vm_event_get_response()` unlocks `ved->lock` (`344`), Thread B acquires `ved->lock` in `vm_event_disable()` and executes `vm_event_cleanup_domain(d)` (`215`, `xen/arch/x86/vm_event.c:53-54`: `xfree(v->arch.vm_event); v->arch.vm_event = NULL;`) while Thread A is executing `vm_event_emulate_check(v, &rsp)` (`417`, writes `v->arch.vm_event->emulate_flags = 0`), `vm_event_register_write_resume(v, &rsp)` (`423`, dereferences `v->arch.vm_event->write_data`), or `vm_event_set_registers(v, &rsp)` (`439`, writes `v->arch.vm_event->gprs` and `set_gprs = true`).
  Verified in compiled `r44` `xen-syms` (`vm_event_disable+0x93..0xb7`): `destroy_ring_for_helper` -> `vm_event_cleanup_domain` -> `_spin_unlock` -> `xfree` -> `movq $0x0, (%r12)` executes in that exact order.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_VM_EVENT=y` and `CONFIG_MEM_ACCESS=y` (enabled in Qubes `r44` and `r43`).
  - Dom0 must enable `vm_event_monitor` (`XSM_PRIV`, unused in stock Qubes OS) and concurrently race `EVTCHNOP_send` on the bound monitoring event channel with `XEN_VM_EVENT_DISABLE` or `domain_kill(d)`.
  - Under a non-Qubes `CONFIG_XSM=y` Flask setup where a separate unprivileged introspection domain holds `DOMAIN2__VM_EVENT`, that domain controls `EVTCHNOP_send` timing against dom0's `domain_kill(d)` or `XEN_VM_EVENT_DISABLE`.
- **Decisive observation for a lab test:**
  On a Xen build with poison/ASAN or an injected delay between `event_channel.c:882` (`evtchn_read_unlock`) and `vm_event_resume()`, attach a `vm_event_monitor` ring to an HVM domain, issue continuous `EVTCHNOP_send` notifications on the bound port from one vCPU while disabling the monitor ring (`XEN_VM_EVENT_DISABLE`) or destroying the domain from another vCPU. Observe a ring-0 page fault or heap UAF on `ved->lock`, `front_ring->sring->rsp_prod`, or `v->arch.vm_event`.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): `xen/common/vm_event.c` is byte-for-byte identical to `r44`. `git log -L 184,224:xen/common/vm_event.c` shows synchronous `xfree(ved); *p_ved = NULL;` was introduced in `15e4dd5e86` (2017-08-30) and preserved in `27a94e914f` (2019-05-31); `vm_event_get_response()` (`-L 314,347`) has never checked `ved->ring_page` under `ved->lock`.
  - `xsa-history.tsv`: no XSA covers this race in `xen/common/vm_event.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `XF44-0131` (`X44-0131-02`) reported the stubdom-reachable UAF *read* on `vm_event_check_ring(d->vm_event_monitor)` from `xen/common/mem_access.c:55`, and explicitly noted (`XF44-0131/FINDINGS.md:179`) that the `*_notification` -> `vm_event_resume` path belonged to chunk `X44-0299` and was not audited. The `monitor_notification` -> `vm_event_resume` -> `vm_event_get_response` UAF write (`ved->lock`, `v->arch.vm_event`) and unmapped VMAP dereference (`front_ring->sring->rsp_prod`) are new findings in `X44-0299`.
- **Other tree (`r43`):** Identical code in `r43` (`vm_event_disable`, `vm_event_get_response`, `vm_event_resume`, `monitor_notification`, and `event_channel.c:875-885` are unchanged).
- **Variant check (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/vm_event.c:vm_event_disable -k 10` and `xenidx.py query --tree r44 "xfree struct before clearing pointer racing with event channel notification callback" -k 10`: checked `mem_paging_notification` (`vm_event.c:544-547`) and `mem_sharing_notification` (`vm_event.c:558-561`) — identical pattern (not built in Qubes `r44` because `CONFIG_MEM_PAGING` and `CONFIG_MEM_SHARING` are unset). Checked `default_xen_notification_fn` (`event_channel.c:88-94`, only touches `v->pause_flags`, safe under `rcu_lock_domain(rd)`). Checked `xen/common/mem_access.c:55` (already tracked as `X44-0131-02`).
- **Ratings:**
  - `defect: high` — multiple concurrent heap UAF read/write (`ved->lock`, `v->arch.vm_event`), NULL dereference, and unmapped VMAP page dereference (`front_ring->sring`) paths during active teardown.
  - `trigger under Qubes defaults: low` — requires dom0 to enable a `vm_event_monitor` ring (`XSM_PRIV`), which Qubes OS never configures under default settings.

---

## LEAD X44-0299-03 | xen/common/vm_event.c:599 | Unprivileged active domid enumeration via XSM-less XEN_VM_EVENT_GET_VERSION accepting non-DOMID_INVALID domains (cross-ref XF44-0018/XF43-0012/V-017-05)

- **Classification:** Security (information disclosure — active `domid` enumeration oracle across domains; **cross-reference / duplicate** of the `do_domctl()` side already reported in `XF44-0018`, `XF43-0012`, and `XV-017`/`V-017-05`, recorded here for completeness because `vm_event_domctl()` moved from `D0` to `G`).
- **Path:**
  1. Any unprivileged guest (HVM qube, PVH AppVM, PV64 stub domain, or driver domain) invokes `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:253`) with `op->interface_version = XEN_DOMCTL_INTERFACE_VERSION`, `op->cmd = XEN_DOMCTL_vm_event_op`, `op->u.vm_event_op.op = XEN_VM_EVENT_GET_VERSION`, and an arbitrary candidate `op->domain = X` (`X != DOMID_INVALID`).
  2. `do_domctl()` (`xen/common/domctl.c:355-373`) falls through because `op->domain != DOMID_INVALID` and executes `d = rcu_lock_domain_by_id(op->domain)`. If domain `X` does not exist, line 371 returns `-EPERM` (commit `a89ca78901`, intended to hide `-ESRCH` from unprivileged callers).
  3. If domain `X` exists (`d != NULL`), `do_domctl()` enters `case XEN_DOMCTL_vm_event_op:` (`xen/common/domctl.c:514-525`), sees `op->u.vm_event_op.op == XEN_VM_EVENT_GET_VERSION`, skips `xsm_domctl`, and calls `vm_event_domctl(d, &op->u.vm_event_op)` (`xen/common/vm_event.c:595`).
  4. `vm_event_domctl()` (`xen/common/vm_event.c:599-603`) does not verify `d == NULL` (`DOMID_INVALID`); it sets `vec->u.version = VM_EVENT_INTERFACE_VERSION` and returns `0`, which `do_domctl()` copies back to the guest.
- **What goes wrong:**
  ```c
  /* xen/common/vm_event.c:595-604 */
  int vm_event_domctl(struct domain *d, struct xen_domctl_vm_event_op *vec)
  {
      int rc;

      if ( vec->op == XEN_VM_EVENT_GET_VERSION )
      {
          vec->u.version = VM_EVENT_INTERFACE_VERSION;
          return 0;
      }
  ```
  Although `xc_vm_event_get_version()` (`tools/libs/ctrl/xc_vm_event.c:167`) always passes `DOMID_INVALID`, neither `do_domctl()` (`domctl.c:355-360, 514-520`) nor `vm_event_domctl()` (`vm_event.c:599-603`) rejects `d != NULL` (or avoids `rcu_lock_domain_by_id` when `op == XEN_VM_EVENT_GET_VERSION`). An unprivileged guest therefore receives `0` for every existing live `domid` and `-EPERM` for every absent `domid`, bypassing `a89ca78901`'s domain-existence hiding and allowing any qube to enumerate all active `domid`s and monitor qube start/stop activity (especially combined with Qubes' sequential non-reused `domid` patch `0bc9cd4722`).
- **Preconditions (with Qubes defaults):**
  - None beyond running code in any unprivileged guest (HVM, PVH, PV64 stub domain, or driver domain) with `CONFIG_VM_EVENT=y` (default in Qubes `r44` and `r43`). No XSM policy and no `vm_event` ring setup required.
- **Decisive observation for a lab test:**
  From an unprivileged PVH or HVM qube, invoke `__HYPERVISOR_domctl` with `cmd = XEN_DOMCTL_vm_event_op`, `op = XEN_VM_EVENT_GET_VERSION` across candidate `op->domain` values `0..64`: observe return value `0` (with `u.version == 7`) for every active domain on the host and `-EPERM` (`r44`) / `-ESRCH` (`r43`) for non-existent domain IDs.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`): both `xen/common/domctl.c:514-525` and `xen/common/vm_event.c:595-603` are unchanged and unfixed.
  - `xsa-history.tsv`: `XSA-492` (`b4a7c17146f4`) explicitly kept `XEN_VM_EVENT_GET_VERSION` bypassing XSM (`domctl.c:517`), leaving this oracle intact.
  - Tracker (`/srv/qubes-lab/tracker`): **already reported** on the `xen/common/domctl.c` side in `XF44-0018`, `XF43-0012` (`X43-0012-02`), and `XV-017` (`V-017-05`, `xen/common/domctl.c:518`). Do not submit separately; treat as a cross-reference to that existing finding.
- **Other tree (`r43`):** Same behavior in `r43` (`vm_event.c:599-603` identical; `r43` `domctl.c` returns `-ESRCH` vs `0` because `a89ca78901` is absent in `r43`).
- **Variant check (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/vm_event.c:vm_event_domctl -k 10`: checked `do_domctl` (`xen/common/domctl.c:315-545`, already audited in `XF44-0018`), `monitor_domctl` (`xen/common/monitor.c:31-84`, always runs after `xsm_domctl(XSM_PRIV)` at `domctl.c:550`), `arch_monitor_domctl_event`, `arch_monitor_domctl_op` (both behind `xsm_domctl(XSM_PRIV)`).
- **Ratings:**
  - `defect: low` — cross-domain metadata information disclosure (active `domid` enumeration); no memory corruption, privilege escalation, or host crash.
  - `trigger under Qubes defaults: high` — zero preconditions; directly callable by any unprivileged qube under stock Qubes OS defaults.
