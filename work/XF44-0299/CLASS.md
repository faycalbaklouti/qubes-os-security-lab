# Class Review — Chunk X44-0299 (`xen/common/vm_event.c:1-825`, tree `r44`)

Setup class for `xen/common/vm_event.c`: `D0` (24 functions).
After checking every caller and hypercall entry point in `r44`, **2 functions move from `D0` to `G`** because an untrusted guest or stub domain reaches them directly under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_VM_EVENT=y`, `CONFIG_MEM_ACCESS=y`, `CONFIG_MEM_PAGING` unset, `CONFIG_MEM_SHARING` unset). The remaining 22 functions stay `D0` (20 built dom0-only functions and 2 `not-built` functions).

## Functions Moved to Class `G`

### 1. `vm_event_check_ring` (`xen/common/vm_event.c:513-516`) — `D0 -> G`
- **Attacker:** Compromised PV64 stub domain (`XSM_DM_PRIV`) targeting its HVM qube `d` (`current->domain->target == d`).
- **Path:**
  1. Stub domain issues `__HYPERVISOR_memory_op` (`cmd = XENMEM_access_op`) -> `do_memory_op()` (`xen/common/memory.c:1810-1811`).
  2. `mem_access_memop()` (`xen/common/mem_access.c:31-56`):
     - `copy_from_guest(&mao, arg, 1)` (line 39);
     - `rcu_lock_live_remote_domain_by_id(mao.domid, &d)` (line 42) succeeds for target HVM domain `d`;
     - `p2m_mem_access_sanity_check(d)` (line 47, defined at `xen/arch/x86/mm/mem_access.c:468-471`: `is_hvm_domain(d) && cpu_has_vmx && hap_enabled(d)`) returns `true` on Intel VMX Qubes hosts;
     - `xsm_mem_access(XSM_DM_PRIV, d)` (line 50, `xen/include/xsm/dummy.h:93-95, 583-586`) returns `0` because `current->domain->target == d`;
     - `if ( unlikely(!vm_event_check_ring(d->vm_event_monitor)) )` (line 55) directly calls `vm_event_check_ring()` (`xen/common/vm_event.c:513-516`).
- **Effect under Qubes defaults:** `d->vm_event_monitor` is always `NULL` under Qubes defaults (only dom0 can set it via `XEN_DOMCTL_vm_event_op`), so `vm_event_check_ring(NULL)` evaluates `ved && ved->ring_page` to `false` and `mem_access_memop()` returns `-ENODEV`.
- **Other guest-facing callers checked:**
  - `p2m_mem_access_check()` (`xen/arch/x86/mm/mem_access.c:174, 207`) called from `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1978`): unreachable under Qubes defaults because all HVM/PVH pages default to `p2m_access_rwx` (no access violation) unless a `vm_event_monitor` ring is enabled first.
  - `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:2073`): compiled out (`#ifdef CONFIG_MEM_SHARING`).

### 2. `vm_event_domctl` (`xen/common/vm_event.c:595-782`) — `D0 -> G`
- **Attacker:** Any unprivileged guest (HVM qube, PVH AppVM, PV64 stub domain, or driver domain).
- **Path:**
  1. Guest issues `__HYPERVISOR_domctl` (`xen/include/hypercall-defs.c:253`, enabled in `pv32`, `pv64`, `hvm32`, and `hvm64`) with `op->interface_version = XEN_DOMCTL_INTERFACE_VERSION`, `op->cmd = XEN_DOMCTL_vm_event_op`, and `op->u.vm_event_op.op = XEN_VM_EVENT_GET_VERSION`.
  2. `do_domctl()` (`xen/common/domctl.c:315-373`):
     - If `op->domain == DOMID_INVALID`, sets `d = NULL` (lines 355-360).
     - Otherwise, runs `d = rcu_lock_domain_by_id(op->domain)` (line 370), returning `-EPERM` if absent or holding an RCU lock on `d` if present.
  3. `do_domctl()` lockless pre-XSM switch (`xen/common/domctl.c:514-525`):
     - Checks `if ( op->u.vm_event_op.op == XEN_VM_EVENT_GET_VERSION )` with **no XSM check** (line 517 comment: `/* No XSM check (and potentially d == NULL) here. */`).
     - Directly calls `vm_event_domctl(d, &op->u.vm_event_op)` (`xen/common/vm_event.c:595-603`), which sets `vec->u.version = VM_EVENT_INTERFACE_VERSION` and returns `0`, triggering `copyback = true` in `do_domctl()`.
- **Effect under Qubes defaults:** Lines 595-603 execute directly for any unprivileged guest, and because `do_domctl()` resolves `op->domain` before calling `vm_event_domctl()` while `vm_event_domctl()` returns `0` even for non-`NULL` `d`, any unprivileged guest can distinguish existing from non-existing `domid`s (see `LEAD X44-0299-03`, cross-referencing `XF44-0018`, `XF43-0012`, and `V-017-05`).
- **Remaining sub-ops:** `XEN_VM_EVENT_ENABLE`, `XEN_VM_EVENT_DISABLE`, and `XEN_VM_EVENT_RESUME` fall through `domctl.c:525` to `xsm_domctl(XSM_PRIV, d, op)` (`domctl.c:550`, `xen/include/xsm/dummy.h:151-174`), which restricts them to `is_control_domain(current->domain)` (dom0 only) under Qubes defaults.

## Functions Remaining in Class `D0` (22)

- **Not built (2):** `mem_paging_notification` (`544-547`, `#ifdef CONFIG_MEM_PAGING`), `mem_sharing_notification` (`558-561`, `#ifdef CONFIG_MEM_SHARING`).
- **Dom0-only / requires dom0-enabled ring (20):** `vm_event_enable`, `vm_event_ring_available`, `vm_event_wake_blocked`, `vm_event_wake_queued`, `vm_event_wake`, `vm_event_disable`, `vm_event_release_slot`, `vm_event_mark_and_pause`, `vm_event_put_request`, `vm_event_get_response`, `vm_event_resume`, `vm_event_cancel_slot` (dead in built `r44`, sole caller `mem_paging.c:135` not built), `vm_event_grab_slot`, `vm_event_wait_try_grab`, `vm_event_wait_slot`, `__vm_event_claim_slot` (all built callers of `monitor_traps` are gated by `vm_event_is_enabled` or `d->monitor`/`d->arch.monitor` flags set only via dom0 domctls), `monitor_notification` (registered only by `vm_event_enable`), `vm_event_cleanup` (called only by dom0 `domain_kill`), `vm_event_vcpu_pause`, `vm_event_vcpu_unpause`.
