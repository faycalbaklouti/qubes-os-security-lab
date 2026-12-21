# Bug-Class Checklist: X44-0001 (`xen/arch/x86/compat.c:1-81`)

Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue; `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32` off, `CONFIG_PV_SHIM` off, `CONFIG_TRACEBUFFER` off, `CONFIG_XSM` off, `CONFIG_DEBUG` off).
Lines reviewed: `xen/arch/x86/compat.c:1-81` (includes/typedefs at 1-16, `do_physdev_op_compat` at 18-26, `#ifndef COMPAT` guard at 28/81, `do_sched_op_compat` at 31-50, `do_event_channel_op_compat` at 53-79).

## Scope and Reachability Cross-Check (`scope.tsv`)

Checked `scope.tsv` entry for `r44 xen/arch/x86/compat.c` (class `G`) against `xen/arch/x86/Makefile:21`, `xen/include/hypercall-defs.c:237,248,251`, `xen/arch/x86/pv/hypercall.c:47,110`, and `xen/arch/x86/hvm/hypercall.c:163,175,206,213`:
- `xen/arch/x86/compat.c` is compiled via `obj-$(CONFIG_PV) += compat.o`. All three functions are present only in `call_handlers_pv64` (`__HYPERVISOR_sched_op_compat` #6, `__HYPERVISOR_event_channel_op_compat` #16, `__HYPERVISOR_physdev_op_compat` #19) and are `-` in `hvm32` and `hvm64`.
- Under Qubes defaults, HVM and PVH qubes (including HVM driver domains such as `sys-net` and `sys-usb`) do not reach any function in this file; only PV64 domains (PV64 Linux stub domains and dom0) reach it. Because PV64 stub domains are in the Qubes threat model, class `G` matches the code, though the generic G01 reachability note in `scope.tsv` lists broader hypercall groups (`vcpu_op`, `xen_version`, `domctl`, guest-memory copy helpers) that are not implemented in this file.

## Bug-Class Pass

### a. Sizes, counts and indices from a guest
- Checked `do_physdev_op_compat` (`xen/arch/x86/compat.c:18-26`): `copy_from_guest(&op, uop, 1)` copies a constant count of 1 (`sizeof(struct physdev_op)`). `op.cmd` (`uint32_t`, `xen/include/public/physdev.h:216`) converts to `int` for `do_physdev_op(int cmd, ...)`, which switches only on positive `PHYSDEVOP_*` constants (`xen/arch/x86/physdev.c:197`, `xen/drivers/pci/physdev.c:15`) with no indexing or negative-value bypass. Pointer addition `&uop.p->u` (`compat.c:25`) adds constant `offsetof(struct physdev_op, u)` and is re-checked by `copy_from_guest()` in `do_physdev_op()`.
- Checked `do_sched_op_compat` (`xen/arch/x86/compat.c:31-50`): `cmd` (`int`) matches only `SCHEDOP_yield`, `SCHEDOP_block`, and `SCHEDOP_shutdown` (default `-ENOSYS`). `arg` (`unsigned long`) is truncated to `u8` at line 42 (`domain_shutdown(current->domain, (u8)arg)`) and to `uint32_t` inside `TRACE_TIME` at line 40-41 (`xen/include/xen/trace.h:81`, compiled out since `CONFIG_TRACEBUFFER` is off). `u8` matches `XEN_DOMINF_shutdownmask` (`255`, `xen/include/public/domctl.h:167`) and matches `do_sched_op` (`xen/common/sched/core.c:1935`).
- Checked `do_event_channel_op_compat` (`xen/arch/x86/compat.c:53-79`): `copy_from_guest(&op, uop, 1)` copies constant count 1 (`sizeof(struct evtchn_op)`). `op.cmd` (`uint32_t`, `xen/include/public/event_channel.h:308`) is checked against 10 exact non-negative `EVTCHNOP_*` constants before forwarding to `do_event_channel_op(int cmd, ...)`. Pointer `&uop.p->u` (`compat.c:74`) adds constant `offsetof(struct evtchn_op, u)` and is re-checked by `copy_from_guest()` in `do_event_channel_op()`.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all lines `xen/arch/x86/compat.c:1-81`: no array subscripting occurs anywhere in the chunk.
- Checked guest pointer masking for `copy_from_guest` at lines 22 and 58: PV64 path executes `copy_from_guest_pv()` -> `copy_from_guest_ll()` (`xen/arch/x86/lib/copy-guest.c:44,135`), which emits `guest_access_mask_ptr` (`CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`).
- Checked `switch` statements at lines 33 and 61: `do_sched_op_compat` has 3 cases; `do_event_channel_op_compat` maps all 10 contiguous allow-listed cases to one target (`do_event_channel_op`), and `CONFIG_INDIRECT_THUNK=y` / `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` are enabled.
- Leads: none.

### c. Guest memory double fetches and unchecked guest copies
- Checked `do_physdev_op_compat` (`xen/arch/x86/compat.c:22,25`): `copy_from_guest(&op, uop, 1)` copies `struct physdev_op` (both `op.cmd` and `op.u`), then forwards `&uop.p->u` to `do_physdev_op()`, which reads the union payload from guest memory via `copy_from_guest()` again. Because `op.u` is never inspected or validated in `do_physdev_op_compat` and `op.cmd` is passed by value from the private stack struct `op`, there is no check-then-use double fetch.
- Checked `do_event_channel_op_compat` (`xen/arch/x86/compat.c:58,73-74`): same pattern; `copy_from_guest(&op, uop, 1)` reads `struct evtchn_op`, only `op.cmd` is switched on and passed by value, and `do_event_channel_op()` reads `&uop.p->u` with `copy_from_guest()` in every allow-listed branch (`xen/common/event_channel.c:1368-1452`).
- Checked `do_sched_op_compat` (`xen/arch/x86/compat.c:31-50`): performs no guest memory access; `guest_handle_from_ptr(NULL, void)` at line 37 is passed only to `SCHEDOP_yield` and `SCHEDOP_block`, which do not dereference `arg` (`xen/common/sched/core.c:1913-1923`).
- Checked for `__copy_*` and `guest_handle_okay`: none used in `xen/arch/x86/compat.c`. Verified that every `__copy_to_guest(arg, ...)` in `do_physdev_op` (`xen/arch/x86/physdev.c:313,358,391,428,636`) and `do_event_channel_op` (`xen/common/event_channel.c:1371,1381,1391,1401,1411,1437`) is preceded by `copy_from_guest(..., arg, 1)` of the exact same type and size.
- Leads: none.

### d. Locking, RCU, teardown races and use after free
- Checked all lines `xen/arch/x86/compat.c:1-81`: no locks or RCU read-side critical sections are taken or dropped in this file, and no domain/vCPU pointers other than `current` and `current->domain` are accessed.
- Checked `do_sched_op_compat` (`compat.c:42`) calling `domain_shutdown(current->domain, (u8)arg)`: `domain_shutdown()` acquires and releases `d->shutdown_lock` (`xen/common/domain.c:1390-1423`) while `current->domain` is pinned by the executing vCPU.
- Leads: none.

### e. Reference counts
- Checked all lines `xen/arch/x86/compat.c:1-81`: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, or grant references are acquired or released in this chunk.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `do_physdev_op_compat` (`compat.c:22-23`): returns `-EFAULT` before any state change; otherwise tail-returns `do_physdev_op()`.
- Checked `do_sched_op_compat` (`compat.c:33-49`): `default` returns `-ENOSYS` with no state change; `SCHEDOP_yield` and `SCHEDOP_block` tail-return `do_sched_op()`; `SCHEDOP_shutdown` calls `domain_shutdown(current->domain, (u8)arg)` and ignores its `int` return value, returning `0`. Checked `domain_shutdown()` (`xen/common/domain.c:1381-1426`): it only returns a non-zero value when `pv_shim` is true (`pv_shim_shutdown()`), and `CONFIG_PV_SHIM` is not enabled in Qubes `r44/xen/.config` (so `domain_shutdown()` unconditionally returns `0`).
- Checked `do_event_channel_op_compat` (`compat.c:58-59,76-78`): returns `-EFAULT` or `-ENOSYS` before any state change; otherwise tail-returns `do_event_channel_op()`.
- Leads: none.

### g. Hypercall continuations and preemption
- Checked all lines `xen/arch/x86/compat.c:1-81`: no loops, no guest-controlled iteration counts, and no `hypercall_create_continuation()` calls.
- Checked direct callees for continuations that could interact with the legacy hypercall number or `uop` pointer:
  - `do_physdev_op()` (`xen/arch/x86/physdev.c`) and `pci_physdev_op()` (`xen/drivers/pci/physdev.c`) contain no `hypercall_create_continuation()` calls.
  - `do_sched_op(SCHEDOP_yield|SCHEDOP_block)` and `domain_shutdown()` (with `CONFIG_PV_SHIM` off) create no continuations.
  - `do_event_channel_op()` creates a continuation only in `EVTCHNOP_reset` / `EVTCHNOP_reset_cont` (`xen/common/event_channel.c:1458-1480`), which `do_event_channel_op_compat` rejects at lines 61-78 with `-ENOSYS`.
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()` and `panic()`
- Checked all lines `xen/arch/x86/compat.c:1-81`: none of these macros appear in the file (`CONFIG_DEBUG` is unset in `r44/xen/.config`).
- Checked direct call `domain_shutdown()` -> `__domain_finalise_shutdown()` (`xen/common/domain.c:279`): `BUG_ON(!spin_is_locked(&d->shutdown_lock))` is always satisfied because `domain_shutdown()` acquires `d->shutdown_lock` at line 1390 before calling it at line 1421.
- Leads: none.

### i. Uninitialised data copied to a guest
- Checked all lines `xen/arch/x86/compat.c:1-81`: none of the three functions calls `copy_to_guest`, `__copy_to_guest`, or `put_guest`. The stack variables `struct physdev_op op` (line 20) and `struct evtchn_op op` (line 56) are populated by `copy_from_guest` and never copied back to guest memory.
- Leads: none.

### j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `#ifndef COMPAT` guards at `xen/arch/x86/compat.c:13,28,81` and `xen/arch/x86/x86_64/compat.c:1-21`: `x86_64/compat.c` (which defines `COMPAT` and includes `../compat.c` to build `compat_physdev_op_compat`) is governed by `obj-$(CONFIG_PV32) += x86_64/compat.o` (`xen/arch/x86/Makefile:22`) and is not built under Qubes defaults (`CONFIG_PV32` is not set).
- Checked PV vs HVM/PVH dispatch (`xen/include/hypercall-defs.c:237,248,251`, `xen/arch/x86/pv/hypercall.c:47,110`, `xen/arch/x86/hvm/hypercall.c:163,175,206,213`): all three legacy hypercalls exist only in the PV64 table (and PV32 when built), never in `hvm32` or `hvm64`.
- Checked effect on other vCPUs: `do_sched_op_compat(SCHEDOP_shutdown, arg)` pauses every vCPU of `current->domain` inside `domain_shutdown()` (`xen/common/domain.c:1409-1417`) under `d->shutdown_lock`, scoped exclusively to the caller's own domain.
- Leads: none.

### k. XSM checks for stub domains and driver domains
- Checked `r44/xen/.config`: `CONFIG_XSM` is not set (dummy policy in `xen/include/xsm/dummy.h`).
- Checked `do_physdev_op_compat` (`compat.c:18-26`) and `do_event_channel_op_compat` (`compat.c:53-79`): PV64 callers (stub domains and dom0) already have direct access to `do_physdev_op` (hypercall #33) and `do_event_channel_op` (hypercall #32) in `xen/include/hypercall-defs.c:269-270`; forwarding through the compat wrappers enforces the exact same downstream XSM checks (`xsm_map_domain_pirq`, `xsm_apic`, `xsm_resource_setup_pci`, `xsm_evtchn_*`) and adds no privileged entry points.
- Checked `do_sched_op_compat` (`compat.c:31-50`): only allows `SCHEDOP_yield`, `SCHEDOP_block`, and `SCHEDOP_shutdown` (all self-domain operations); privileged/cross-domain sub-ops (`SCHEDOP_remote_shutdown`, `SCHEDOP_pin_override`) are rejected with `-ENOSYS`.
- Leads: none.

### l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `xen/arch/x86/compat.c` has no historical XSAs (`-`).
- Checked `/srv/lanes/xenwave/earlier-reviews.tsv`: lists `EXP-U26` references (`EXP-U26/covered-clean.md:149,160`, `EXP-U26/notes/05-compat-dispatch.md:3,14`).
- Leads: none.
