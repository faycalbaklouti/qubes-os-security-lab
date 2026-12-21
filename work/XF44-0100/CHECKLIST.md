# Bug-Class Checklist - X44-0100 (`xen/arch/x86/include/asm/event.h:1-55`)

Chunk reviewed: `/srv/lanes/xenwave/trees/r44/xen/arch/x86/include/asm/event.h:1-55` (5 inline functions: `vcpu_event_delivery_is_enabled`, `local_events_need_delivery`, `local_event_delivery_disable`, `local_event_delivery_enable`, `arch_get_virq_type`; prototypes `vcpu_mark_events_pending` at line 14 and `hvm_local_events_need_delivery` at line 21; `#ifdef CONFIG_PV_SHIM` macro `arch_evtchn_is_special` at lines 49-53).

## Check of `scope.tsv` reachability note

`scope.tsv` lists `xen/arch/x86/include/asm/event.h` as class `G` with reachability note `"event channel hypercalls and the 2-level and FIFO ABIs, used by every qube"`.

- Class `G` matches the code: every guest type (HVM, PVH, PV64 stubdom, driver domain) reaches `local_events_need_delivery()`, `local_event_delivery_enable()`, and `arch_get_virq_type()`.
- The reachability note is imprecise in three ways:
  1. None of the functions in `asm/event.h` implement the 2-level or FIFO event-channel ABIs (`event_2l.c`, `event_fifo.c`). Only `arch_get_virq_type()` is reached from event-channel hypercalls (`xen/common/event_channel.c:144`).
  2. `local_events_need_delivery()` and `local_event_delivery_enable()` are reached via scheduler hypercalls (`SCHEDOP_block`, `SCHEDOP_poll`), HVM/PVH `HLT` VMEXITs (`xen/arch/x86/hvm/hvm.c:1749`), hypercall/general preemption macros (`xen/include/xen/sched.h:956,966`), and `x86_emulate()` gather/scatter loops (`xen/arch/x86/x86_emulate/x86_emulate.c:6411,6537,6707`).
  3. `vcpu_event_delivery_is_enabled()` is only called from dom0-only `dump_domains()` (`xen/common/keyhandler.c:339`, class `D0`), `local_event_delivery_disable()` has zero callers in `r44` (`built=no`), and `arch_evtchn_is_special()` is gated on `CONFIG_PV_SHIM` which is unset in Qubes' `xen/.config`.

## Per-class checks

### a. Sizes, counts, and indices from a guest
- Checked all five functions (`asm/event.h:16-47`) and the `arch_evtchn_is_special` macro (`asm/event.h:49-53`).
- `vcpu_event_delivery_is_enabled()` (lines 16-19), `local_events_need_delivery()` (lines 22-31), `local_event_delivery_disable()` (lines 33-36), and `local_event_delivery_enable()` (lines 38-41) perform no arithmetic, size computations, or indexing.
- `arch_get_virq_type(unsigned int virq)` (lines 44-47) does not use `virq` and returns constant `VIRQ_GLOBAL`; caller `evtchn_bind_virq()` (`xen/common/event_channel.c:484`) bounds-checks `0 <= virq < ARRAY_SIZE(v->virq_to_evtchn)` (`NR_VIRQS == 24`) before calling `get_virq_type()`.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all expressions in `asm/event.h:1-55` and the expanded `vcpu_info()` / `__vcpu_info()` macros in `xen/include/xen/shared.h:29-32,47-48`.
- No array indexing occurs in `asm/event.h`. `vcpu_info(v, field)` dereferences `v->vcpu_info_area.map` directly.
- Checked caller `evtchn_bind_virq()` (`xen/common/event_channel.c:491`), which applies `virq = array_index_nospec(virq, ARRAY_SIZE(v->virq_to_evtchn))` before `get_virq_type(virq)` -> `arch_get_virq_type(virq)`.
- Leads: none.

### c. Guest memory read twice (double fetch) and `copy_from_guest` / `copy_to_guest`
- Checked all memory accesses in `asm/event.h:1-55`. No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in this file.
- `local_events_need_delivery()` (lines 29-30) reads two separate `uint8_t` fields (`evtchn_upcall_pending` and `evtchn_upcall_mask`) once each on PV vCPUs; `vcpu_event_delivery_is_enabled()` (line 18) reads `evtchn_upcall_mask` once; `local_event_delivery_enable()` (line 40) writes `evtchn_upcall_mask` once. No validated guest value is re-fetched.
- Leads: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked the lifecycle of `v->vcpu_info_area.map` across `vcpu_create()` (`xen/common/domain.c:498`), `vcpu_info_reset()` (`domain.c:314-322`), `map_guest_area()` (`domain.c:1848-1958`), and `unmap_guest_area()` (`domain.c:1965-1989`).
- `local_events_need_delivery()` and `local_event_delivery_enable()` access only `current`'s `vcpu_info_area.map` while `current` is executing; `unmap_guest_area()` requires `v` or `d` to be paused when `v != current` (`domain.c:1971-1972`) and resets `v->vcpu_info_area.map` via `vcpu_info_reset(v)` under `domain_lock(d)` before `unmap_domain_page_global()`.
- Checked `local_event_delivery_enable()` (line 40) when an HVM/PVH vCPU with `vcpu_id >= XEN_LEGACY_MAX_VCPUS` (32) has not called `VCPUOP_register_vcpu_info` (`v->vcpu_info_area.map == &dummy_vcpu_info`): it stores `0` to `dummy_vcpu_info.evtchn_upcall_mask` without locking. Grepped all writes to `evtchn_upcall_mask` across `xen/` (`arch/x86/domain.c:1908,1944`, `arch/x86/pv/emul-priv-op.c:1283`, `arch/x86/pv/dom0_build.c:822`, `arch/x86/pv/iret.c:97,220`, `common/domain.c:2124`): none can write a non-zero value into `dummy_vcpu_info.evtchn_upcall_mask` because PV vCPUs cannot initialize on `dummy_vcpu_info` (`domain.c:2160`), HVM ignores `evtchn_upcall_mask` (`hvm/irq.c:255`), and `vcpu_info_populate()` zeroes the newly registered page when `map == &dummy_vcpu_info` (`domain.c:2120-2125`). (The separate cross-domain mutation of `dummy_vcpu_info.evtchn_upcall_pending` occurs in `vcpu_mark_events_pending()` at `xen/arch/x86/domain.c:2646`, outside this chunk.)
- Checked `vcpu_event_delivery_is_enabled(v)` caller `dump_domains()` (`xen/common/keyhandler.c:269,339`): `dump_domains()` holds `rcu_read_lock(&domlist_read_lock)` without `domain_lock(d)` while `domain_kill()` (`xen/common/domain.c:1340`) calls `unmap_guest_area()` -> `unmap_domain_page_global()` before `d` leaves `domain_list`. Both `dump_domains()` and `domain_kill()` are dom0-only operations and live outside this chunk.
- Leads: none.

### e. Reference counts
- Checked all five functions (`asm/event.h:16-47`): none acquire, transfer, or drop domain, page, RCU, or grant references.
- Checked `map_guest_area()` (`xen/common/domain.c:1875-1890`) to confirm registered `vcpu_info` pages hold a `PGT_writable_page` ref while mapped in `v->vcpu_info_area.map`.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked all five functions (`asm/event.h:16-47`): none have error paths or multi-step mutations.
- Leads: none.

### g. Hypercall continuations and preemption
- Checked `local_events_need_delivery()` as invoked by `hypercall_preempt_check()` (`xen/include/xen/sched.h:954-957`), `general_preempt_check()` (`xen/include/xen/sched.h:964-967`), and `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:6411,6537,6707`).
- `local_events_need_delivery()` executes in O(1) time with no loops or guest-controlled counters. On PV guests, setting `evtchn_upcall_pending = 1` and `evtchn_upcall_mask = 0` only causes preemption/upcall delivery for `current`'s own hypercall or `X86EMUL_RETRY` after partial progress.
- Checked `vcpu_block()` (`xen/common/sched/core.c:1432`) and `do_poll()` (`core.c:1487`): `local_events_need_delivery()` itself only returns a boolean (any failure to undo `arch_vcpu_block()` on abort resides in `sched/core.c`, outside this chunk).
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked line 26: `ASSERT(!is_idle_vcpu(v));` in `local_events_need_delivery()`. Because `vcpu_create()` skips `vcpu_info_reset(v)` for `is_idle_domain(d)` (`xen/common/domain.c:482-486`), calling `local_events_need_delivery()` on an idle vCPU in a release build (`CONFIG_DEBUG` unset) would dereference `NULL` `v->vcpu_info_area.map`.
- Checked all callers: `general_preempt_check()` guards with `!is_idle_vcpu(current)` (`xen/include/xen/sched.h:966`); `vcpu_block()`, `do_poll()`, `x86_emulate()`, and all 71 `hypercall_preempt_check()` sites execute in non-idle vCPU context.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls exist in `asm/event.h`.
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked all five functions (`asm/event.h:16-47`): none copy structures to guest memory. `local_event_delivery_enable()` writes a single constant byte (`0`) to `evtchn_upcall_mask`.
- Leads: none.

### j. 32-bit compat translation; PV vs HVM vs PVH; state of other vCPUs
- Checked `CONFIG_COMPAT=y` (enabled in Qubes `xen/.config`, while `CONFIG_PV32` is unset) and `vcpu_info()` (`xen/include/xen/shared.h:23-32,47-48`): dispatches on `has_32bit_shinfo(v->domain)` between `struct vcpu_info` and `struct compat_vcpu_info`. Both `evtchn_upcall_pending` (offset 0) and `evtchn_upcall_mask` (offset 1) are `uint8_t` in both layouts (`xen/arch/x86/x86_64/asm-offsets.c:139-140,146`, `xen/arch/x86/setup.c:1887`).
- Checked PV vs HVM/PVH paths: `local_events_need_delivery()` dispatches `is_hvm_vcpu(v)` (both HVM and PVH) to `hvm_local_events_need_delivery(v)` (`xen/arch/x86/hvm/irq.c:580`) and PV to `evtchn_upcall_pending && !evtchn_upcall_mask`. `local_event_delivery_enable()` clears `evtchn_upcall_mask` on `SCHEDOP_block` and `hvm_hlt()`; on HVM/PVH Xen does not check `evtchn_upcall_mask` (`xen/arch/x86/hvm/irq.c:255`).
- Checked access to other vCPUs: only `vcpu_event_delivery_is_enabled(v)` takes a `struct vcpu *` parameter other than `current`, and its only x86 caller is dom0-only `dump_domains()` (`xen/common/keyhandler.c:339`).
- Leads: none.

### k. XSM checks
- Checked all five functions (`asm/event.h:16-47`): none perform privileged operations.
- Checked caller authorization for `vcpu_event_delivery_is_enabled()` (`xsm_sysctl(XSM_PRIV, op)` at `xen/common/sysctl.c:45`) and `arch_get_virq_type()` (returns `VIRQ_GLOBAL`, which enforces `get_global_virq_handler(virq) == d` at `xen/common/event_channel.c:502`, defaulting to `hardware_domain` / dom0; global VIRQ reassignment requires dom0-only `XEN_DOMCTL_set_virq_handler`).
- Leads: none.

### l. Chunk XSA history (`XSA-343`)
- Checked `xsa-history.tsv`: `XSA-343` (`e045199c7c9c`, "evtchn: address races with evtchn_reset()") added `#ifdef CONFIG_PV_SHIM` / `arch_evtchn_is_special(chn)` at lines 49-53 of `xen/arch/x86/include/asm/event.h`, consumed by `evtchn_usable()` at `xen/include/xen/event.h:178-181`.
- Verified `CONFIG_PV_SHIM` is not set in `/srv/lanes/xenwave/trees/r44/xen/.config`, so lines 49-53 are compiled out in Qubes Xen. Even with `CONFIG_PV_SHIM` enabled, `arch_evtchn_is_special(chn)` is gated on runtime `pv_shim`, non-zero port, and `ECS_RESERVED`, and cannot bypass `evtchn->xen_consumer` rejection at `xen/include/xen/event.h:175`.
- Checked all remaining lines of `asm/event.h` for `evtchn_port_ops`, `max_evtchns`, or `evtchn_reset` race patterns: none exist in this header.
- Leads: none.
