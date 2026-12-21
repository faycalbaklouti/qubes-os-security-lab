# Findings: X44-0289 (`xen/arch/x86/shutdown.c:1-655`, `xen/arch/x86/sysctl.c:1-430`, `xen/arch/x86/vm_event.c:1-322`, tree `r44`)

No guest-reachable security vulnerabilities were found in chunk `X44-0289`. Every function across all three files remains unreachable from HVM/PVH qubes, PV64 stub domains, and PCI-passthrough driver domains under Qubes OS defaults (`0` class changes to `G`).

Three dom0-only memory-safety defects in `xen/arch/x86/vm_event.c` are recorded below as `code-note` leads (not security issues under the Qubes OS threat model).

---

## LEAD X44-0289-01 | xen/arch/x86/vm_event.c:37 | code-note: vm_event_init_domain leaves partial v->arch.vm_event allocations on ENOMEM, causing NULL dereference with EMULATE_EACH_REP

- **Classification:** `code-note` (not security under the Qubes OS threat model; requires dom0 `XSM_PRIV` domctls).

- **Defect description:**
  `vm_event_init_domain()` allocates `v->arch.vm_event` in a loop over all vCPUs of `d`, returning `-ENOMEM` immediately if any allocation fails without freeing the `v->arch.vm_event` pointers already allocated for lower-numbered vCPUs:

  ```c
  /* xen/arch/x86/vm_event.c:26-42 */
  int vm_event_init_domain(struct domain *d)
  {
      struct vcpu *v;

      for_each_vcpu ( d, v )
      {
          if ( v->arch.vm_event )
              continue;

          v->arch.vm_event = xzalloc(struct arch_vm_event);

          if ( !v->arch.vm_event )
              return -ENOMEM;
      }

      return 0;
  }
  ```

  Its sole caller, `vm_event_enable()` (`xen/common/vm_event.c:76-105`), jumps to `err:` on failure (`destroy_ring_for_helper` and `xfree(ved)`) and does not call `vm_event_cleanup_domain(d)` either. Consequently, if `xzalloc` succeeds for `d->vcpu[0]` and fails for `d->vcpu[k]` (`k >= 1`), `d` is left in a half-initialized state where `d->vcpu[0]->arch.vm_event != NULL` while `d->vcpu[k]->arch.vm_event == NULL`.

  `arch_monitor_domctl_op()` (`xen/arch/x86/include/asm/monitor.h:47-59`) assumes that `d->vcpu[0]->arch.vm_event != NULL` implies every vCPU of `d` has a non-NULL `arch.vm_event`:

  ```c
  /* xen/arch/x86/include/asm/monitor.h:47-58 */
  case XEN_DOMCTL_MONITOR_OP_EMULATE_EACH_REP:
      domain_pause(d);
      if ( d->max_vcpus && d->vcpu[0] && d->vcpu[0]->arch.vm_event )
          d->arch.mem_access_emulate_each_rep = !!mop->event;
      else
          rc = -EINVAL;
      domain_unpause(d);
      break;
  ```

  Once `d->arch.mem_access_emulate_each_rep` is set to `1`, `hvmemul_virtual_to_linear()` (`xen/arch/x86/hvm/emulate.c:970-972`) dereferences `current->arch.vm_event->emulate_flags` without checking `current->arch.vm_event != NULL`:

  ```c
  /* xen/arch/x86/hvm/emulate.c:970-972 */
  if ( unlikely(current->domain->arch.mem_access_emulate_each_rep) &&
       current->arch.vm_event->emulate_flags != 0 )
     max_reps = 1;
  ```

  When `d->vcpu[k]` (`k >= 1`) executes any emulated string instruction (`REP MOVS`, `REP STOS`, `REP INS`, `REP OUTS`, etc.), Xen dereferences a NULL pointer (`current->arch.vm_event`) and crashes the host. (Calling `vm_event_cleanup_domain(d)` on allocation failure in `vm_event_init_domain()` — or on `err:` in `vm_event_enable()` — and checking `vm_event_is_enabled(current)` at `emulate.c:971` closes the defect.)

- **Path:**
  1. Dom0 calls `do_domctl(XEN_DOMCTL_vm_event_op)` (`xen/common/domctl.c:877`, gated by `xsm_domctl(XSM_PRIV, d, op)` at `:544`) -> `vm_event_domctl()` (`xen/common/vm_event.c:705`, `XEN_DOMCTL_VM_EVENT_OP_MONITOR` / `XEN_VM_EVENT_ENABLE`) -> `vm_event_enable()` (`xen/common/vm_event.c:76`) -> `vm_event_init_domain(d)` (`xen/arch/x86/vm_event.c:26-42`), which fails with `-ENOMEM` on `vcpu[k >= 1]`.
  2. Dom0 calls `do_domctl(XEN_DOMCTL_monitor_op)` (`xen/common/domctl.c:916`, `XSM_PRIV`) -> `monitor_domctl()` (`xen/common/monitor.c:55`) -> `arch_monitor_domctl_op()` (`xen/arch/x86/include/asm/monitor.h:47-55`, `XEN_DOMCTL_MONITOR_OP_EMULATE_EACH_REP`), which checks only `d->vcpu[0]->arch.vm_event` and enables `d->arch.mem_access_emulate_each_rep`.
  3. `d->vcpu[k]` enters `hvmemul_virtual_to_linear()` (`xen/arch/x86/hvm/emulate.c:970-971`) with `reps_p != NULL` and `current->arch.vm_event == NULL`.

- **Preconditions and Qubes OS defaults:**
  - `CONFIG_VM_EVENT=y` (selected by `CONFIG_MEM_ACCESS=y` in Qubes `xen/.config`; compiled into `xen-syms`).
  - `CONFIG_XSM` is not set in Qubes `xen/.config`, so `xsm_domctl(XSM_PRIV, d, op)` (`xen/include/xsm/dummy.h:150-175`) restricts both `XEN_DOMCTL_vm_event_op` and `XEN_DOMCTL_monitor_op` strictly to dom0 (`is_control_domain(current->domain)`).
  - Qubes OS never invokes `XEN_DOMCTL_vm_event_op` or `XEN_DOMCTL_monitor_op` under default configuration.
  - Requires a multi-vCPU HVM domain `d`, a mid-loop `xzalloc` `-ENOMEM` failure in `vm_event_init_domain()`, and a subsequent dom0 `XEN_DOMCTL_MONITOR_OP_EMULATE_EACH_REP` domctl despite the failed enable.

- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `vm_event_init_domain()` (`xen/arch/x86/vm_event.c:26-42`) is unchanged and unfixed (`git log -L 26,42:xen/arch/x86/vm_event.c` shows last change in `780f119c8b`).
  - **`xsa-history.tsv`:** no XSA recorded for `xen/arch/x86/vm_event.c`.
  - **Tracker grep (`/srv/qubes-lab/tracker`):** no existing lead, advisory, or note covers this defect.
  - **`r43` comparison:** `vm_event_init_domain()` is byte-identical in `r43` and `r44`.
  - **Variants (`xenidx.py similar r44:xen/arch/x86/vm_event.c:vm_event_init_domain -k 10`):** checked `vm_event_enable` (`xen/common/vm_event.c:44-106`, which similarly fails to call `vm_event_cleanup_domain(d)` on `prepare_ring_for_helper()` or `alloc_unbound_xen_event_channel()` errors, leaving `v->arch.vm_event` allocated until domain destruction) and `arch_vcpu_create` (`xen/arch/x86/domain.c:507-573`, cleans up properly on failure).

- **Ratings:**
  - `defect: medium` — Clear NULL pointer dereference crashing Xen, but requires an `-ENOMEM` allocation failure mid-way through `for_each_vcpu()` followed by an `EMULATE_EACH_REP` domctl on a domain whose `vm_event` enable failed.
  - `trigger under Qubes defaults: low` — Dom0-only (`XSM_PRIV`), and Qubes OS never enables `vm_event` or monitor operations by default.

---

## LEAD X44-0289-02 | xen/arch/x86/vm_event.c:54 | code-note: vm_event_cleanup_domain frees v->arch.vm_event without synchronizing with concurrent evtchn monitor_notification/vm_event_resume

- **Classification:** `code-note` (not security under the Qubes OS threat model; requires dom0 `XSM_PRIV` domctls to attach a `vm_event` ring).

- **Defect description:**
  `vm_event_cleanup_domain()` immediately frees and clears `v->arch.vm_event` for every vCPU of `d`, relying on a comment stating that callers are serialized by `domctl_lock` or domain cleanup:

  ```c
  /* xen/arch/x86/vm_event.c:44-59 */
  /*
   * Implicitly serialized by the domctl lock,
   * or on domain cleanup paths only.
   */
  void vm_event_cleanup_domain(struct domain *d)
  {
      struct vcpu *v;

      for_each_vcpu ( d, v )
      {
          xfree(v->arch.vm_event);
          v->arch.vm_event = NULL;
      }

      d->arch.mem_access_emulate_each_rep = 0;
  }
  ```

  However, the `vm_event` response consumer `vm_event_resume()` (`xen/common/vm_event.c:357-452`) is invoked not only from `XEN_VM_EVENT_RESUME` (under `domctl_lock`), but also from the Xen-bound event channel callback `monitor_notification()` (`xen/common/vm_event.c:551-554`) when the introspection domain sends an event via `EVTCHNOP_send`:

  ```c
  /* xen/common/event_channel.c:875-885 */
  if ( consumer_is_xen(rchn) )
  {
      /* Don't keep holding the lock for the call below. */
      xen_event_channel_notification_t fn = xen_notification_fn(rchn);
      struct vcpu *rv = rd->vcpu[rchn->notify_vcpu_id];

      rcu_lock_domain(rd);
      evtchn_read_unlock(lchn);
      fn(rv, rport);
      rcu_unlock_domain(rd);
      return 0;
  }
  ```

  `evtchn_send()` drops `lchn`'s lock before calling `monitor_notification(rv, rport)`, holding only `rcu_lock_domain(rd)` — neither `domctl_lock`, nor `d->event_lock`, nor `ved->lock`. Inside `vm_event_resume()`:
  - `vm_event_get_response()` acquires `ved->lock`, copies `rsp`, and releases `ved->lock` (`xen/common/vm_event.c:321-346`).
  - Outside `ved->lock` and outside `domctl_lock`, `vm_event_resume()` calls `vm_event_emulate_check(v, &rsp)` (`xen/arch/x86/vm_event.c:263`), `vm_event_register_write_resume(v, &rsp)` (`xen/arch/x86/vm_event.c:79`), and `vm_event_set_registers(v, &rsp)` (`xen/arch/x86/vm_event.c:116`), all of which unconditionally dereference `v->arch.vm_event`.

  Concurrently on another CPU, either `XEN_DOMCTL_vm_event_op(XEN_VM_EVENT_DISABLE)` (`xen/common/vm_event.c:714`) or `XEN_DOMCTL_destroydomain` -> `domain_kill()` -> `vm_event_cleanup()` (`xen/common/domain.c:1346`, `xen/common/vm_event.c:584`, which executes before `put_domain()` and without waiting for an RCU grace period) invokes `vm_event_disable(d, &d->vm_event_monitor)` (`xen/common/vm_event.c:184-224`):
  - `domain_pause(d)` pauses only the target domain `d`'s vCPUs, not the dom0/introspection vCPU executing `evtchn_send()` -> `monitor_notification()`.
  - `spin_lock(&ved->lock)` succeeds immediately while `vm_event_resume()` is between `vm_event_get_response()` calls.
  - `free_xen_event_channel(d, ved->xen_port)` does not wait for the in-flight `fn(rv, rport)` because `evtchn_send()` already released `lchn`.
  - `vm_event_cleanup_domain(d)` synchronously executes `xfree(v->arch.vm_event); v->arch.vm_event = NULL;`, and `vm_event_disable()` then calls `xfree(ved); *p_ved = NULL;`.

  The concurrent `vm_event_resume()` thread therefore suffers:
  1. A **heap use-after-free write or NULL pointer dereference** on `v->arch.vm_event` in `vm_event_emulate_check()` (`vm_event.c:267, 282, 284, 291, 292, 298, 299`), `vm_event_register_write_resume()` (`vm_event.c:91`), or `vm_event_set_registers()` (`vm_event.c:120-121`).
  2. A **heap use-after-free** on `ved` (acquiring `ved->lock` and reading unmapped `ved->front_ring.sring` on the next iteration of `while ( vm_event_get_response(d, ved, &rsp) )`, or right after `monitor_notification()` reads `v->domain->vm_event_monitor`).

  (Secondary note for non-Qubes builds with `CONFIG_MEM_PAGING=y` or `CONFIG_MEM_SHARING=y`: `vm_event_disable()` on one ring also calls `vm_event_cleanup_domain(d)` unconditionally, freeing `v->arch.vm_event` even while another `vm_event` ring remains active on `d`. Both options are disabled in Qubes `xen/.config`.)

- **Path:**
  - Thread 1 (dom0 introspection consumer): `do_event_channel_op(EVTCHNOP_send)` -> `evtchn_send()` (`xen/common/event_channel.c:875-884`, releases `lchn` lock before callback) -> `monitor_notification()` (`xen/common/vm_event.c:551-554`) -> `vm_event_resume()` (`xen/common/vm_event.c:357-452`) -> `vm_event_emulate_check()` / `vm_event_register_write_resume()` / `vm_event_set_registers()` (`xen/arch/x86/vm_event.c:263, 79, 116`).
  - Thread 2 (dom0 control stack): `do_domctl(XEN_DOMCTL_vm_event_op, XEN_VM_EVENT_DISABLE)` (`xen/common/domctl.c:877`, `xen/common/vm_event.c:714`) or `do_domctl(XEN_DOMCTL_destroydomain)` -> `domain_kill()` (`xen/common/domain.c:1346`) -> `vm_event_cleanup()` (`xen/common/vm_event.c:584`) -> `vm_event_disable()` (`xen/common/vm_event.c:215`) -> `vm_event_cleanup_domain()` (`xen/arch/x86/vm_event.c:48-59`).

- **Preconditions and Qubes OS defaults:**
  - `CONFIG_VM_EVENT=y` (selected by `CONFIG_MEM_ACCESS=y` in Qubes `xen/.config`).
  - `CONFIG_XSM` is not set in Qubes `xen/.config`; `XEN_DOMCTL_vm_event_op` (`XEN_VM_EVENT_ENABLE`/`DISABLE`) and `XEN_DOMCTL_destroydomain` require `XSM_PRIV` (dom0 only).
  - Qubes OS never attaches a `vm_event` ring (`d->vm_event_monitor` is always `NULL`), so `monitor_notification` is never bound to an event channel under Qubes defaults.
  - Triggerable whenever an active `vm_event` consumer sends an event-channel notification concurrently with `XEN_VM_EVENT_DISABLE` or `destroydomain` on the monitored guest.

- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `vm_event_cleanup_domain()` (`xen/arch/x86/vm_event.c:48-59`), `vm_event_disable()` / `vm_event_resume()` (`xen/common/vm_event.c`), and `evtchn_send()` (`xen/common/event_channel.c:875-885`) are unchanged and unfixed (`git log -L 48,59:xen/arch/x86/vm_event.c` shows last change in `490a39a1db`).
  - **`xsa-history.tsv`:** no XSA recorded for `xen/arch/x86/vm_event.c`; `XSA-492` on `xen/common/vm_event.c` (`b4a7c17146f4`) dropped the XSM `vm_event_control` hook and did not address teardown synchronization.
  - **Tracker grep (`/srv/qubes-lab/tracker`):** related sibling lead `work/XF44-0131/FINDINGS.md` (`X44-0131-02`) reported `mem_access_memop()` racing with `vm_event_disable()`'s `xfree(ved)` and explicitly deferred `*_notification` -> `vm_event_resume()` as unaudited (noting chunk `X44-0299` `xen/common/vm_event.c`, which has not completed yet). No existing lead covers `vm_event_cleanup_domain()` freeing `v->arch.vm_event` concurrently with `monitor_notification()` -> `vm_event_resume()`.
  - **`r43` comparison:** `vm_event_cleanup_domain()` is byte-identical in `r43` and `r44`.
  - **Variants (`xenidx.py similar r44:xen/arch/x86/vm_event.c:vm_event_cleanup_domain -k 10` and `query`):** checked `vm_event_cleanup`, `vm_event_disable`, `arch_vcpu_destroy` (`xen/arch/x86/domain.c:575-591`, runs only from `complete_domain_destroy` after RCU grace period, safe), `arch_monitor_cleanup_domain` (`xen/arch/x86/monitor.c:37-42`, similarly called under `XEN_VM_EVENT_DISABLE` after `vm_event_disable()` while `d` is paused). In non-Qubes builds with `CONFIG_MEM_PAGING` or `CONFIG_MEM_SHARING`, `mem_paging_notification` and `mem_sharing_notification` share the identical race against `vm_event_disable()` -> `vm_event_cleanup_domain()`.

- **Ratings:**
  - `defect: high` — Unambiguous concurrent heap use-after-free write and NULL pointer dereference on `v->arch.vm_event` (and heap UAF on `ved`) during normal domain teardown or `XEN_VM_EVENT_DISABLE` while a `vm_event` notification is in flight.
  - `trigger under Qubes defaults: low` — Dom0-only (`XSM_PRIV`), and Qubes OS never enables `vm_event` rings by default.

---

## LEAD X44-0289-03 | xen/arch/x86/vm_event.c:282 | code-note: vm_event_emulate_check copies rsp->data.emul.read without bounding emul.read.size, causing heap OOB read in HVM emulation (plus union confusion on SOFTWARE_BREAKPOINT)

- **Classification:** `code-note` (not security under the Qubes OS threat model; requires dom0 `XSM_PRIV` domctls to attach a `vm_event` ring, though it also leaks Xen heap memory if a buggy or delegated introspection consumer supplies an oversized `emul.read.size`).

- **Defect description:**
  `vm_event_emulate_check()` copies `rsp->data.emul.read` (including its 32-bit `size` field) directly from the `vm_event` response into `v->arch.vm_event->emul.read` at lines 282 and 298 without verifying or clamping `size <= sizeof(v->arch.vm_event->emul.read.data)` (`sizeof(struct vm_event_regs_x86) - sizeof(uint32_t) == 340` bytes):

  ```c
  /* xen/arch/x86/vm_event.c:274-305 */
      switch ( rsp->reason )
      {
      case VM_EVENT_REASON_MEM_ACCESS:
          if ( p2m_mem_access_emulate_check(v, rsp) )
          {
              if ( rsp->flags & VM_EVENT_FLAG_SET_EMUL_READ_DATA )
                  v->arch.vm_event->emul.read = rsp->data.emul.read;

              v->arch.vm_event->emulate_flags = rsp->flags;
          }
          break;

      case VM_EVENT_REASON_SOFTWARE_BREAKPOINT:
          if ( rsp->flags & VM_EVENT_FLAG_SET_EMUL_INSN_DATA )
          {
              v->arch.vm_event->emul.insn = rsp->data.emul.insn;
              v->arch.vm_event->emulate_flags = rsp->flags;
          }
          break;

      case VM_EVENT_REASON_DESCRIPTOR_ACCESS:
          if ( rsp->flags & VM_EVENT_FLAG_SET_EMUL_READ_DATA )
              v->arch.vm_event->emul.read = rsp->data.emul.read;
          v->arch.vm_event->emulate_flags = rsp->flags;
          break;
  ```

  Neither of the two downstream consumers in `xen/arch/x86/hvm/emulate.c` bounds `emul.read.size` against `sizeof(emul.read.data)` (340 bytes) either:

  1. **`set_context_data()` (`xen/arch/x86/hvm/emulate.c:104-119`):**
     ```c
     unsigned int safe_size =
         min(size, curr->arch.vm_event->emul.read.size);

     memcpy(buffer, curr->arch.vm_event->emul.read.data, safe_size);
     memset(buffer + safe_size, 0, size - safe_size);
     ```
     Called from `hvmemul_rep_movs()` (`xen/arch/x86/hvm/emulate.c:2055-2072`) with `bytes = *reps * bytes_per_rep` (up to `PAGE_SIZE == 4096` bytes for RAM-to-RAM `REP MOVS`), and copies `buf` into guest memory via `hvm_copy_to_guest_phys(dgpa, buf, bytes, curr)`. When `emul.read.size > 340` and `bytes > 340`, `memcpy()` reads up to 4096 bytes starting at `emul.read.data[0]` — reading past the 340-byte `emul.read.data` buffer and past the end of the `struct arch_vm_event` heap allocation (~744 bytes) into adjacent Xen heap memory and copying those bytes into the guest.

  2. **`hvmemul_rep_outs_set_context()` (`xen/arch/x86/hvm/emulate.c:1862-1906`):**
     ```c
     ev = current->arch.vm_event;
     ptr = ev->emul.read.data;
     avail = ev->emul.read.size;

     for ( done = 0; done < *reps; ++done )
     {
         unsigned int size = min(bytes_per_rep, avail);
         uint32_t data = 0;
         ...
         memcpy(&data, ptr, size);
         avail -= size;
         ptr += size;
         rc = hvmemul_do_pio_buffer(dst_port, bytes_per_rep, IOREQ_WRITE, &data);
     ```
     With `emul.read.size` up to `UINT32_MAX` and guest `REP OUTS` (`*reps` up to 4096, `bytes_per_rep` up to 4, i.e., up to 16,384 bytes per emulation call), `ptr` walks unboundedly past `ev->emul.read.data` and past `struct arch_vm_event` on the Xen heap, emitting adjacent Xen heap memory over I/O ports (or faulting on an unmapped heap page and crashing Xen).

  3. **Related union type confusion on `VM_EVENT_REASON_SOFTWARE_BREAKPOINT` (`xen/arch/x86/vm_event.c:288-294`):**
     `struct arch_vm_event` stores `emul.read` and `emul.insn` in a `union` (`xen/arch/x86/include/asm/vm_event.h:20-23`). In the `VM_EVENT_REASON_SOFTWARE_BREAKPOINT` branch, `vm_event_emulate_check()` writes `v->arch.vm_event->emul.insn = rsp->data.emul.insn` and assigns `v->arch.vm_event->emulate_flags = rsp->flags` without clearing `VM_EVENT_FLAG_SET_EMUL_READ_DATA`. Because `hvm_vm_event_do_resume()` (`xen/arch/x86/hvm/vm_event.c:81-90`) checks `VM_EVENT_FLAG_SET_EMUL_READ_DATA` before `VM_EVENT_FLAG_SET_EMUL_INSN_DATA`, a response setting both flags causes `hvm_vm_event_do_resume()` to choose `EMUL_KIND_SET_CONTEXT_DATA`, interpreting the first 4 bytes of the 16-byte instruction buffer `emul.insn.data` as `emul.read.size` (triggering the same out-of-bounds read above).

- **Path:**
  1. Dom0 enables `XEN_DOMCTL_VM_EVENT_OP_MONITOR` (`XEN_VM_EVENT_ENABLE`) on an HVM domain `d`.
  2. When a vCPU pauses on a `VM_EVENT_REASON_MEM_ACCESS`, `VM_EVENT_REASON_DESCRIPTOR_ACCESS`, or `VM_EVENT_REASON_SOFTWARE_BREAKPOINT` event, the ring consumer replies with `VM_EVENT_FLAG_EMULATE | VM_EVENT_FLAG_SET_EMUL_READ_DATA` (with `rsp->data.emul.read.size > 340`) or `VM_EVENT_FLAG_EMULATE | VM_EVENT_FLAG_SET_EMUL_INSN_DATA | VM_EVENT_FLAG_SET_EMUL_READ_DATA`.
  3. `vm_event_resume()` (`xen/common/vm_event.c:419`) -> `vm_event_emulate_check()` (`xen/arch/x86/vm_event.c:263-306`) stores the unbounded `emul.read.size` (or aliases `emul.insn.data` as `emul.read.size`).
  4. On vCPU resume: `hvm_do_resume()` (`xen/arch/x86/hvm/hvm.c:537`) -> `hvm_vm_event_do_resume()` (`xen/arch/x86/hvm/vm_event.c:81-92`) -> `hvm_emulate_one_vm_event(EMUL_KIND_SET_CONTEXT_DATA, ...)` (`xen/arch/x86/hvm/emulate.c:2898`) -> `hvmemul_rep_movs()` -> `set_context_data()` (`emulate.c:2063, 110-113`) or `hvmemul_rep_outs()` -> `hvmemul_rep_outs_set_context()` (`emulate.c:1921, 1878-1895`).

- **Preconditions and Qubes OS defaults:**
  - `CONFIG_VM_EVENT=y` (selected by `CONFIG_MEM_ACCESS=y` in Qubes `xen/.config`).
  - `CONFIG_XSM` is not set in Qubes `xen/.config`, so only dom0 (`XSM_PRIV`) can enable `vm_event` and write to the `vm_event` response ring.
  - Qubes OS never enables `vm_event` monitoring under default configuration. (In non-Qubes deployments using XSM/FLASK to delegate `vm_event` introspection to a separate unprivileged VMI domain, that domain controls `rsp->data.emul.read.size` and could read Xen heap memory out of bounds.)

- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `HEAD` `119f9b8f47a2a5288d2d83219c70ad7c9f48ebbd`, `4.23-dev-636-g119f9b8f47`):** `vm_event_emulate_check()` (`xen/arch/x86/vm_event.c:263-306`), `set_context_data()` (`xen/arch/x86/hvm/emulate.c:104-119`), and `hvmemul_rep_outs_set_context()` (`xen/arch/x86/hvm/emulate.c:1862-1906`) are all unchanged and unfixed (`git log -L 263,306:xen/arch/x86/vm_event.c` shows last change in `99192701e3`).
  - **`xsa-history.tsv`:** no XSA recorded for `xen/arch/x86/vm_event.c`; none of the XSAs on `xen/arch/x86/hvm/emulate.c` (`XSA-190`, `XSA-203`, `XSA-239`, `XSA-491`, `XSA-510`) addresses `emul.read.size`.
  - **Tracker grep (`/srv/qubes-lab/tracker`):** `work/XF44-0031` and `work/XF43-0014` (`emulate.c:1-1473`) briefly noted in their `LEDGER.tsv` / `CHECKLIST.md` that `set_context_data()` does not clamp `emul.read.size` to `sizeof(emul.read.data)`, without filing a lead; `work/XF44-0032` and `work/XF43-0015` missed the unbounded `avail = ev->emul.read.size` walk in `hvmemul_rep_outs_set_context()`. No existing lead covers `vm_event_emulate_check()`, `hvmemul_rep_outs_set_context()`, or the `SOFTWARE_BREAKPOINT` union confusion.
  - **`r43` comparison:** `vm_event_emulate_check()` is byte-identical in `r43` and `r44`.
  - **Variants (`xenidx.py similar r44:xen/arch/x86/vm_event.c:vm_event_emulate_check -k 10` and full-tree grep of `emul.read`):** checked all references to `emul.read` and `emul.insn` across `xen/`. `emul.insn` has fixed size 16 bytes with `BUILD_BUG_ON(sizeof(hvio->mmio_insn) != sizeof(curr->arch.vm_event->emul.insn.data))` at `hvm/emulate.c:2882` (safe). The only consumers of `emul.read.size` are `set_context_data()` (`emulate.c:111`) and `hvmemul_rep_outs_set_context()` (`emulate.c:1880`), both of which lack a `sizeof(emul.read.data)` upper bound.

- **Ratings:**
  - `defect: high` — Clear heap out-of-bounds read past `struct arch_vm_event` (up to 4096 bytes into guest RAM via `hvmemul_rep_movs`, or up to 16 KB+ per call over PIO / until page-fault crash via `hvmemul_rep_outs_set_context`), plus union type confusion on `SOFTWARE_BREAKPOINT`.
  - `trigger under Qubes defaults: low` — Dom0-only (`XSM_PRIV`) under Qubes's dummy XSM policy, and Qubes OS never enables `vm_event` rings by default.
