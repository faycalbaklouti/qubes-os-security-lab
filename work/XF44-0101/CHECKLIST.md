# Bug-Class Checklist: X44-0101 (`xen/common/event_2l.c:1-124`)

Tree: `r44` (`/srv/lanes/xenwave/trees/r44/xen/common/event_2l.c`)  
Reachability note check (`scope.tsv`): `scope.tsv` labels `xen/common/event_2l.c` class `G` with note `"event channel hypercalls and the 2-level and FIFO ABIs, used by every qube"`. Class `G` is accurate: 5 of the 7 functions (`evtchn_2l_set_pending`, `evtchn_2l_clear_pending`, `evtchn_2l_unmask`, `evtchn_2l_is_pending`, `evtchn_2l_init`) are directly guest-reachable by HVM, PVH, PV64 stubdom, and driver domains under Qubes OS defaults, and `evtchn_2l_is_masked` is reachable by PV64 stubdoms via `PHYSDEVOP_IRQ_UNMASK_NOTIFY` (blocked for HVM/PVH by `hvm_physdev_op()` in `xen/arch/x86/hvm/hypercall.c:95-96`). Precision notes on the text: this file implements only the 2-level ABI (not hypercall dispatch or FIFO), and `evtchn_2l_print_state` is dom0/console-only (`'e'` debug keyhandler).

---

### a. Sizes, counts and indices from a guest
- Checked `evtchn->port` and `port / BITS_PER_EVTCHN_WORD(d)` bit indices in `evtchn_2l_set_pending` (lines 23, 32, 35-37), `evtchn_2l_clear_pending` (line 48), `evtchn_2l_unmask` (lines 55, 61-64), `evtchn_2l_is_pending` (lines 73-78), `evtchn_2l_is_masked` (lines 84-89), and `evtchn_2l_print_state` (line 97).
- Checked `d->vcpu[evtchn->notify_vcpu_id]` indexing in `evtchn_2l_unmask` (line 54) and `evtchn_2l_print_state` (line 95), and caller-supplied `d->vcpu[vcpu_id]` in `evtchn_port_set_pending` (`xen/include/xen/event.h:253`). `notify_vcpu_id` is initialized to `0` (`evtchn_free` / `xzalloc_array`) and only modified after `domain_vcpu(d, vcpu_id)` validation (`xen/common/event_channel.c:1198`).
- Checked port upper bounds across `evtchn_allocate_port()` (`xen/common/event_channel.c:202`: `port > d->max_evtchn_port || port >= max_evtchns(d)`), `max_evtchns(d)` (`xen/common/event_channel.h:8-12`: `4096` for 64-bit 2-level, `1024` for 32-bit 2-level), and `evtchn_reset()` (`xen/common/event_channel.c:1323-1329`: requires `d->active_evtchns <= d->xen_evtchns` before switching FIFO back to 2-level; `evtchn_usable()` returns false for `xen_consumer != 0`).
- Checked x86 bitop operand signedness (`int nr` in `xen/arch/x86/include/asm/bitops.h:33,74,159,205,281`): `evtchn_port_t` is `uint32_t` and `d->max_evtchn_port` is clamped to `INT_MAX` (`event_channel.c:1629`), while 2-level allocated ports are `< 4096` (`0..4095`), so `port` never becomes negative as `int nr`.
- Checked dynamic `has_32bit_shinfo` shrinkage via `hvm_latch_shinfo_size()` (`xen/arch/x86/hvm/hvm.c:3937`): if an HVM/PVH domain allocates ports in `[1024, 4095]` while 64-bit (`max_evtchns(d) == 4096`) and then flips `has_32bit_shinfo` to `true`, `max_ports` drops to `1024` while those ports remain active. In `evtchn_2l_set_pending`, `evtchn_2l_clear_pending`, `evtchn_2l_unmask`, and `evtchn_2l_print_state` there is no `port < max_ports` check, so bitops step past `compat.evtchn_pending[32]` (`0x800..0x87f`), `compat.evtchn_mask[32]` (`0x880..0x8ff`), and `compat.evtchn_pending_sel` (offset `4`, 4 bytes) up to `0x9ff`/`0xa7f` (inside the 4096-byte guest-owned `shared_info` page) and offset `19` (inside the 64-byte `vcpu_info_t`). In `evtchn_2l_is_pending` (line 76) and `evtchn_2l_is_masked` (line 87), `ASSERT(port < max_ports)` fails in debug builds.
- Leads produced: **X44-0101-02**.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked every guest-derived index and conditional branch before memory access in `xen/common/event_2l.c`:
  - `evtchn_2l_set_pending` (lines 32-37), `evtchn_2l_clear_pending` (line 48), `evtchn_2l_unmask` (lines 61-64): x86 `guest_test_and_set_bit` / `guest_clear_bit` / `guest_test_and_clear_bit` emit `lock btsl` / `lock btrl` (`xen/arch/x86/include/asm/bitops.h:76,163,209`), which are serializing on x86; furthermore, `evtchn_from_port()` uses `array_index_nospec` / `array_access_nospec` (`xen/include/xen/event.h:117,165`) and callers hold `evtchn_read_lock()` (`atomic_add_return` full barrier).
  - `evtchn_2l_is_pending` (lines 77-78) and `evtchn_2l_is_masked` (lines 88-89): both use an unhardened branch `port < max_ports && guest_test_bit(...)` / `port >= max_ports || guest_test_bit(...)` with no `array_index_nospec(port, max_ports)` or `evaluate_nospec(port < max_ports)`, where `guest_test_bit` compiles to non-locking `btl %[nr], %[addr]` (`xen/arch/x86/include/asm/bitops.h:285`). Under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_BRANCH=y` (both enabled in Qubes `xen/.config`), if a domain has `valid_evtchns > 4096` (after switching FIFO -> 2-level via `EVTCHNOP_reset` on a domain with `max_evtchn_port > 4095`), `SCHEDOP_poll` passes a guest-supplied `port` in `[4096, valid_evtchns - 1]` through `port_is_valid()` -> `evtchn_read_lock()` -> unhardened `evtchn_usable()` (false for `ECS_FREE`) -> speculative call to `evtchn_2l_is_pending()`, where speculative `btl` with `port >= 16384` reads past the 4096-byte `shared_info` page into adjacent xenheap memory. In `evtchn_fifo.c:74`, Xen applies `array_index_nospec()` for the equivalent port index.
  - `evtchn_2l_print_state` (line 97): unreachable by guests (dom0/console keyhandler `'e'`).
- Leads produced: **X44-0101-03**.

### c. Guest memory double fetch / unchecked guest handles
- Checked all functions in `xen/common/event_2l.c`: none calls `copy_from_guest`, `copy_to_guest`, `__copy_*`, or uses guest handles directly.
- All guest-memory accesses go through `d->shared_info` (Xen-allocated xenheap page mapped read/write into guest, freed only on domain destruction) and `v->vcpu_info_area.map` (either inside `d->shared_info`, a guest page mapped via `map_guest_area()` with a `PGT_writable_page` ref held until `unmap_guest_area()` with vCPU paused/dying, or global `&dummy_vcpu_info`).
- Checked double reads of guest-writable bits in `evtchn_2l_set_pending` (lines 32, 35, 36-37) and `evtchn_2l_unmask` (lines 61, 62, 63-64): the guest can race and mutate `evtchn_pending`, `evtchn_mask`, and `evtchn_pending_sel` concurrently; doing so can only cause missed or spurious upcalls to the guest itself (no hypervisor memory corruption, crash, or cross-domain impact for valid per-domain `vcpu_info`), except when `v->vcpu_info_area.map == &dummy_vcpu_info`, where writing `evtchn_pending_sel` mutates global cross-domain state (covered in `d`/`j`, Lead X44-0101-01).
- Leads produced: none specific to double-fetch or guest handles (global `dummy_vcpu_info` write tracked under **X44-0101-01**).

### d. Locking, RCU, races with vCPU/domain teardown, use-after-free
- Checked locking requirements stated in `xen/include/xen/event.h:220-224` across all callers of every hook in `evtchn_port_ops_2l`:
  - `evtchn_2l_set_pending`: called under `evtchn_read_lock(lchn)` (`evtchn_send` line 860, `notify_via_xen_event_channel` line 1590), `double_evtchn_lock(lchn, rchn)` + `write_lock(&event_lock)` (`evtchn_bind_interdomain` line 442), or `evtchn_read_trylock(chn)` (`send_guest_vcpu_virq` line 934, `send_guest_domain_virq` line 967, `send_guest_pirq` line 996, `pv_shim_inject_evtchn` line 648). Holding the per-channel lock prevents `evtchn_close()`/`evtchn_reset()` from transitioning the domain out of 2-level mode or tearing down the channel.
  - `evtchn_2l_clear_pending`: called from `evtchn_free()` under `write_lock(&d->event_lock)` and `evtchn_write_lock(chn)` (or `double_evtchn_lock`).
  - `evtchn_2l_unmask`: called from `evtchn_unmask()` under `evtchn_read_lock(evtchn)` (`event_channel.c:1259`).
  - `evtchn_2l_is_pending`: called from `evtchn_port_poll()` under `evtchn_read_lock(evtchn)` (`event.h:298`), `dump_irqs()` under `evtchn_read_trylock(evtchn)` (`arch/x86/irq.c:2580`), and `domain_dump_evtchn_info()` under `read_lock(&d->event_lock)` (`event_channel.c:1742`).
  - `evtchn_2l_is_masked`: called from `evtchn_port_is_masked()` under `evtchn_read_lock(evtchn)` (`event.h:280`), `dump_irqs()` under `evtchn_read_trylock`, and `domain_dump_evtchn_info()` under `read_lock(&d->event_lock)`.
  - `evtchn_2l_print_state`: called from `domain_dump_evtchn_info()` under `read_lock(&d->event_lock)`.
  - `evtchn_2l_init`: called during `evtchn_init()` (domain creation, pre-live) and `evtchn_reset()` under `write_lock(&d->event_lock)` (`event_channel.c:1319-1332`) after `evtchn_fifo_destroy(d)` and after verifying `d->active_evtchns <= d->xen_evtchns`.
- Checked lifetime of `d->shared_info` and `v->vcpu_info_area.map` against teardown: `domain_kill()` (`xen/common/domain.c:1330-1342`) completes `evtchn_destroy(d)` (closing all channels) before calling `unmap_guest_area(v, &v->vcpu_info_area)`, and `d->shared_info` is freed only in `arch_domain_destroy()` after RCU domain destruction. During `map_guest_area()` (`common/domain.c:1902-1916`), a remote `v` is paused and `v->vcpu_info_area.map` is swapped under `domain_lock(d)` while `vcpu_info_area.pg` is unmapped only on `vcpu_info_area` replacement (which is forbidden once `area->pg` is set, line 1910) or domain teardown/soft-reset (after `evtchn_destroy()`/`evtchn_reset()`).
- Checked lockless race on `d->arch.has_32bit_shinfo`: `hvm_latch_shinfo_size()` (`xen/arch/x86/hvm/hvm.c:3937`) mutates `d->arch.has_32bit_shinfo` without taking `d->event_lock` or pausing vCPUs; concurrent `evtchn_2l_set_pending()` / `evtchn_2l_unmask()` / `evtchn_2l_is_pending()` / `evtchn_2l_is_masked()` read `has_32bit_shinfo(d)` multiple times (`shared_info()` and `BITS_PER_EVTCHN_WORD(d)` and `vcpu_info()`). Because both `shared_info` and `vcpu_info` remain within the guest's own pages for all 2-level ports `< 4096`, tearing only affects the guest's own shared_info/vcpu_info fields or trips debug `ASSERT(port < max_ports)` (Lead X44-0101-02).
- Checked cross-domain shared `dummy_vcpu_info`: `evtchn_2l_set_pending` (lines 36-39) and `evtchn_2l_unmask` (lines 63-66) write `vcpu_info(v, evtchn_pending_sel)` and call `vcpu_mark_events_pending(v)` without verifying `v->vcpu_info_area.map != &dummy_vcpu_info`. For any domain with `max_vcpus > 32` (`XEN_LEGACY_MAX_VCPUS`), any vCPU with `vcpu_id >= 32` starts with `v->vcpu_info_area.map == &dummy_vcpu_info` (`xen/common/domain.c:318-321`), a single global static object shared across all domains in Xen (`xen/common/domain.c:137`). Sending or unmasking an event targeted at such a vCPU mutates global `dummy_vcpu_info.evtchn_pending_sel` (and via `vcpu_mark_events_pending`, `dummy_vcpu_info.evtchn_upcall_pending`), polluting cross-domain state.
- Leads produced: **X44-0101-01**, **X44-0101-02**.

### e. Reference counts
- Checked all 7 functions in `xen/common/event_2l.c`: none acquires or releases page, domain, RCU, or grant reference counts.
- Verified callers hold domain RCU / event locks across every call into `event_2l.c`.
- Leads produced: none.

### f. Error paths leaving state half-updated
- Checked all 7 functions: all return `void` or `bool` and have no allocation or multi-step rollback paths.
- Checked partial-update ordering in `evtchn_2l_set_pending` (lines 32-42) and `evtchn_2l_unmask` (lines 61-67): bitops occur in strict order with x86 `lock btsl`/`lock btrl` full memory barriers; if `evtchn_pending` was already set in `evtchn_2l_set_pending`, returning early at line 33 matches the 2-level edge-triggered ABI.
- Checked `evtchn_2l_init` (lines 111-114): single pointer store `d->evtchn_port_ops = &evtchn_port_ops_2l`.
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked all 7 functions: none loops, none uses guest-controlled iteration counts, and none creates or interacts with hypercall continuations. All 7 functions execute in O(1) time (1 to 3 bitops plus `vcpu_mark_events_pending` / `evtchn_check_pollers` or `printk`).
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Found two `ASSERT()` statements in the chunk:
  - `evtchn_2l_is_pending`: `ASSERT(port < max_ports);` at `xen/common/event_2l.c:76`.
  - `evtchn_2l_is_masked`: `ASSERT(port < max_ports);` at `xen/common/event_2l.c:87`.
- No `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` in `xen/common/event_2l.c`.
- Both `ASSERT(port < max_ports)` sites can be tripped by an HVM/PVH guest on a debug build (`CONFIG_DEBUG=y`, not enabled in Qubes release builds) if the domain is allowed `max_evtchn_port >= 1024` (not the case under Qubes/libxl default `event_channels = 1023`): allocate a 2-level port `>= 1024` in 64-bit mode, switch `has_32bit_shinfo` to `true` via 32-bit `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)` or hypercall-page `WRMSR`, then poll the port (`SCHEDOP_poll` -> line 76) or wait for dom0 debug keys `'e'`/`'i'` (lines 76, 87).
- Leads produced: **X44-0101-02**.

### i. Uninitialised data copied to a guest
- Checked all 7 functions: none copies stack or heap structures to a guest. Only single-bit atomic operations on `shared_info` and `vcpu_info` are performed.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked `CONFIG_COMPAT=y` (enabled in Qubes `xen/.config`) with `shared_info(d, ...)` and `vcpu_info(v, ...)` macros (`xen/include/xen/shared.h:18-48`) and `BITS_PER_EVTCHN_WORD(d)` (`xen/include/xen/sched.h:66`):
  - Native 64-bit: `evtchn_pending` at `shared_info + 0x800` (512 B, 4096 bits), `evtchn_mask` at `0xa00` (512 B, 4096 bits), `evtchn_pending_sel` at `vcpu_info + 0x8` (8 B, 64 bits).
  - Compat 32-bit: `evtchn_pending` at `shared_info + 0x800` (128 B, 1024 bits), `evtchn_mask` at `0x880` (128 B, 1024 bits), `evtchn_pending_sel` at `vcpu_info + 0x4` (4 B, 32 bits).
  - In `evtchn_2l_set_pending`, `evtchn_2l_clear_pending`, `evtchn_2l_unmask`, `evtchn_2l_is_pending`, `evtchn_2l_is_masked`, and `evtchn_2l_print_state`, `has_32bit_shinfo(d)` can be flipped at runtime by an HVM/PVH guest (not by PV64 guests, where `PV32` is disabled in Qubes) via `hvm_latch_shinfo_size()`, creating a mismatch with already-allocated ports `>= 1024` (Lead X44-0101-02).
  - Checked state of other vCPUs: `evtchn_2l_set_pending(v, evtchn)` and `evtchn_2l_unmask(d, evtchn)` operate on `v = d->vcpu[evtchn->notify_vcpu_id]`, which can be a vCPU other than `current`—including an uninitialized / unregistered vCPU with `vcpu_id >= 32` whose `vcpu_info_area.map == &dummy_vcpu_info`. For PV guests `VCPUOP_initialise` refuses `vcpu_info_area.map == &dummy_vcpu_info` (`common/domain.c:2160`), whereas for HVM/PVH guests vCPUs `>= 32` can be targeted by `EVTCHNOP_bind_ipi` / `EVTCHNOP_bind_vcpu` even before `VCPUOP_register_vcpu_info` (Lead X44-0101-01).
  - Checked PV vs HVM/PVH reachability of `evtchn_2l_is_masked`: `PHYSDEVOP_IRQ_UNMASK_NOTIFY` reaches `pirq_guest_unmask()` -> `evtchn_port_is_masked()` -> `evtchn_2l_is_masked()` for PV domains only; `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:95-96`) returns `-ENOSYS` for HVM/PVH domains.
- Leads produced: **X44-0101-01**, **X44-0101-02**.

### k. XSM checks for stub domains and driver domains
- Checked `xen/common/event_2l.c` and its callers under Qubes defaults (`# CONFIG_XSM is not set`, dummy policy in `xen/include/xsm/dummy.h`):
  - `evtchn_2l.c` functions are low-level per-port operations invoked only after callers perform XSM checks (`xsm_evtchn_send`, `xsm_evtchn_interdomain`, `xsm_evtchn_reset` with `XSM_TARGET`, `xsm_evtchn_unbound`).
  - `EVTCHNOP_reset` checks `xsm_evtchn_reset(XSM_TARGET, current->domain, d)` (`event_channel.c:1470`): a stub domain holds `XSM_TARGET` authority over its target HVM domain (`d->target`), and `evtchn_reset()` also checks `if ( d != current->domain && !d->controller_pause_count ) return -EINVAL` (`event_channel.c:1286`), preventing a stub domain from resetting a running target domain's event channels.
  - `evtchn_2l_print_state` is reachable only via dom0 `SYSCTL_debug_keys` or serial console.
- Leads produced: none.

### l. Chunk's own XSA history (`xsa-history.tsv`)
`xsa-history.tsv` lists four XSAs touching `xen/common/event_2l.c`:
1. **XSA-221 (`e7719a0dfac7`) — NULL deref / missing bounds check on `evtchn_2l_is_pending` and `evtchn_2l_is_masked`**:
   - Added `max_ports = BITS_PER_EVTCHN_WORD(d) * BITS_PER_EVTCHN_WORD(d)`, `ASSERT(port < max_ports)`, and runtime `port < max_ports` / `port >= max_ports` guards to `evtchn_2l_is_pending` and `evtchn_2l_is_masked`.
   - Re-check: Fix prevents architectural OOB reads in `is_pending`/`is_masked`, but (i) `ASSERT(port < max_ports)` itself remains guest-trippable on debug builds after a 64-to-32-bit `has_32bit_shinfo` flip (Lead X44-0101-02), and (ii) the runtime `port < max_ports` / `port >= max_ports` bounds check was never hardened with `array_index_nospec()` / `evaluate_nospec()` against speculative OOB `btl` reads (Lead X44-0101-03).
2. **XSA-295 (`4b0c004beb22`) — Guest atomics on shared memory**:
   - Converted `test_and_set_bit`, `test_bit`, `clear_bit`, and `test_and_clear_bit` in `evtchn_2l_set_pending`, `evtchn_2l_clear_pending`, `evtchn_2l_unmask`, `evtchn_2l_is_pending`, and `evtchn_2l_is_masked` to `guest_*` helpers.
   - Re-check: `evtchn_2l_print_state` (line 97) still uses plain `test_bit()` instead of `guest_test_bit()` on `&vcpu_info(v, evtchn_pending_sel)`. On x86 (`xen/arch/x86/include/asm/guest_atomics.h:13`) `guest_test_bit` expands directly to `test_bit`, and `evtchn_2l_print_state` is dom0/console-only (`unreachable` by untrusted guests), so this has zero security impact on x86/Qubes.
3. **XSA-342 (`62bcdc4edbf6`) — Dynamic 32-bit upper limit for 2-level event channels**:
   - Removed stale `d->max_evtchns` assignment from `evtchn_2l_init()` and switched `evtchn_allocate_port()` to dynamic `max_evtchns(d)`.
   - Re-check: Because `hvm_latch_shinfo_size()` still allows flipping `has_32bit_shinfo` from `false` to `true` after ports `>= 1024` are already allocated, the invariant assumed by `evtchn_2l.c` (`port < max_ports` for every active 2-level port) is still breakable when `max_evtchn_port >= 1024` (Lead X44-0101-02).
4. **XSA-343 (`e045199c7c`, grouped under `62bcdc4edbf6(+11)` in `xsa-history.tsv`) — Races with `evtchn_reset()`**:
   - Changed `evtchn_2l_is_pending` and `evtchn_2l_is_masked` to take `const struct evtchn *evtchn` and required callers (`evtchn_port_poll`, `evtchn_port_is_masked`, `evtchn_port_set_pending`, `evtchn_port_clear_pending`, `evtchn_port_unmask`) to check `evtchn_usable(evtchn)` under lock.
   - Re-check: Locking and `evtchn_usable()` checks are present at every call site into `event_2l.c`, preventing architectural FIFO/2L switch races. However, `evtchn_port_poll()` does not barrier speculation after `evtchn_usable()`, leaving speculative entry to `evtchn_2l_is_pending()` with `port >= 4096` after a FIFO-to-2L reset (Lead X44-0101-03).
- Leads produced: **X44-0101-02**, **X44-0101-03**.
