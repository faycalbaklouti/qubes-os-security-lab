# Bug-Class Checklist — Chunk X44-0040

Chunk: `X44-0040` (`r44`, class `G`, 931 lines, 40 functions)
Files: `xen/arch/x86/hvm/irq.c:1-808`, `xen/arch/x86/hvm/mmio.c:1-123`

## Scope and Reachability Check (`scope.tsv`)

- `xen/arch/x86/hvm/irq.c`: `scope.tsv` describes this file as reached by every HVM or PVH qube. That holds for the event-channel callback and interrupt-delivery paths (`hvm_set_callback_via`, `hvm_maybe_deassert_evtchn_irq`, `hvm_assert_evtchn_irq`, `hvm_vcpu_has_pending_irq`, `hvm_vcpu_ack_pending_irq`, `hvm_local_events_need_delivery`). In addition, PV64 stub domains reach `hvm_pci_intx_{assert,deassert}`, `hvm_isa_irq_{assert,deassert}`, `hvm_set_pci_link_route`, and `hvm_inject_msi` via `dm_op`, and driver-domain stub domains reach `__hvm_pci_intx_{assert,deassert}` via `XEN_DOMCTL_bind_pt_irq` (`hvm_dirq_assist`, `__hvm_dpci_eoi`, `_hvm_dpci_isairq_eoi`). Conversely, `hvm_gsi_{assert,deassert}` are PVH hardware-domain (dom0) only, `irq_dump`/`dump_irq_info*` are dom0 debug-key/boot-only, and `irq_{save,check,load}_*`/`__hvm_register_*` are dom0 `XSM_PRIV` save/restore or boot-only.
- `xen/arch/x86/hvm/mmio.c`: `scope.tsv` states this file is reached by every HVM or PVH qube. That is inaccurate under Qubes OS defaults: `register_subpage_ro_handler()` is called at `xen/arch/x86/hvm/hvm.c:708-709` only when `subpage_ro_active()` is true, and the sole caller of `subpage_mmio_ro_add()` in `r44` is `xen/drivers/char/xhci-dbc.c:1226` (opt-in Xen boot parameter `dbgp=xhci`). Under Qubes defaults `dbgp=xhci` is not set, so `subpage_mmio_ops` is never registered and none of the four functions in `mmio.c` is reached by any domain. Even when `dbgp=xhci` is enabled, `subpage_mmio_accept` matches only `p2m_mmio_direct` MFNs in `subpage_ro_ranges`, requiring `share=yes` (`XHCI_SHARE_ANY`) passthrough of the DbC xHCI controller to a driver domain.

## Per-Class Review

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `hvm_ioapic_assert` (`irq.c:44,51`) and `hvm_ioapic_deassert` (`irq.c:63,70`): `gsi >= hvm_irq->nr_gsis` checked before indexing `gsi_assert_count[gsi]`; `hpet.c:327` sanitizes `timer_int_route` to `20..23 < 48`. Note: `u8 gsi_assert_count[gsi]--` at `irq.c:70` has no zero check and can underflow `0 -> 255` (and `gsi_assert_count[gsi]++` at `irq.c:51` can wrap `255 -> 0`) if an HVM guest modifies `HPET_TN_ROUTE` while `h->hpet.isr` is set before clearing `HPET_STATUS`; every reader of `gsi_assert_count[]` tests zero vs non-zero only for that domain's own virtual IOAPIC/pirq state.
- Checked `__hvm_pci_intx_assert` (`irq.c:96-114`) and `__hvm_pci_intx_deassert` (`irq.c:131-148`): missing runtime upper-bound check on `device <= 31` and `intx <= 3` (only `ASSERT`), allowing unvalidated `uint8_t` `device`/`intx` from stubdom `XEN_DOMCTL_bind_pt_irq` (`xen/drivers/passthrough/x86/hvm.c:442-443`) to compute `device*4 + intx` up to `1275` (byte offset `159`) past 16-byte `hvm_irq->pci_intx.i`, corrupting `struct hvm_irq` (`pci_link.route[]`, `dpci`, `nr_gsis`, `gsi_assert_count[]`) and adjacent Xen heap memory.
  - Leads: `LEAD X44-0040-01`.
- Checked `hvm_gsi_assert`/`hvm_gsi_deassert` (`irq.c:164,193`): `gsi >= hvm_irq->nr_gsis` checked; dom0-only.
- Checked `hvm_isa_irq_assert`/`hvm_isa_irq_deassert` (`irq.c:209,212,232,234`): all callers validate `isa_irq < NR_ISA_IRQS` (`dm.c:93`, `vpt.c:497`, or constants `SCI_IRQ`/`RTC_IRQ`); `isa_irq.i` bitmap guards against `gsi_assert_count` overflow/underflow.
- Checked `hvm_set_pci_link_route` (`irq.c:331`): validates `(link > 3) || (isa_irq >= NR_ISA_IRQS)` (`u8` unsigned).
- Checked `hvm_inject_msi` (`irq.c:387-400`): `unsigned int pirq = ((addr >> 32) & 0xffffff00U) | dest`, `pirq > 0`, passed to `map_domain_emuirq_pirq(d, pirq, IRQ_MSI_EMU)` which validates `pirq < 0 || pirq >= d->nr_pirqs` (`xen/arch/x86/irq.c:2818`), catching signed-negative conversion for `pirq >= 0x80000000U`.
- Checked `hvm_set_callback_via` (`irq.c:425-428,461-462,473-474,479`): `(uint8_t)MASK_EXTR(...) + 1` wraps `0xff -> 0` (`HVMIRQ_callback_none`); `gsi = (uint8_t)via` checked `== 0 || >= nr_gsis`; `pdev` masked `& 31`, `pintx` masked `& 3`; `vector` truncated to `uint8_t`.
- Checked save/restore handlers (`irq.c:713-731,747-749,763-774,790-798`): fixed bounds `4`, `32`, `NR_ISA_IRQS`, `nr_gsis`; `irq_check_link` enforces `route[link] < NR_ISA_IRQS` and `pad0 == 0`.
- Checked `subpage_mmio_read`/`subpage_mmio_write` (`mmio.c:39,84`): `!len || len > 8 || (len & (len - 1)) || !IS_ALIGNED(addr, len)` strictly limits accesses to `{1,2,4,8}` bytes naturally aligned inside one 8-byte `MMIO_RO_SUBPAGE_GRAN` slot and within the 4 KiB page.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `hvm_set_callback_via` (`irq.c:461-466`): direct guest-controlled `gsi = (uint8_t)via` (`0..255`) is checked against `hvm_irq->nr_gsis` (48) and immediately used in the `else if` branch to index `hvm_irq->gsi_assert_count[gsi]` with no `array_index_nospec()` and no intervening lock (unlike `hpet.c`, `vioapic.c:229`, and `dm.c:382,671`).
  - Leads: `LEAD X44-0040-04`.
- Checked `hvm_set_pci_link_route` (`irq.c:331-359`): `link` and `isa_irq` bounds check at line 331 is separated from array indexing (`pci_link.route[link]`, `gsi_assert_count[isa_irq]`) by `spin_lock(&d->arch.hvm.irq_lock)`.
- Checked `hvm_ioapic_assert`/`hvm_ioapic_deassert` (`irq.c:44-51,63-70`): `gsi` is pre-sanitized to `20..23` in `hpet.c` before storage, and `spin_lock` separates the `nr_gsis` check from `gsi_assert_count[gsi]`.
- Checked `__hvm_pci_intx_{assert,deassert}` (`irq.c:101,110,136,144`): `gsi` and `link` are bitwise masked (`& 31`, `& 3`); `device*4 + intx` has an architectural missing bounds check (`LEAD X44-0040-01`).
- Checked `mmio.c:70,98`: `PAGE_OFFSET(addr)` is masked `& 0xfff`, and `offset / MMIO_RO_SUBPAGE_GRAN` is bounded `0..511` within `entry->ro_elems`.

### c. Guest memory double fetch, use after check without private copy, and guest handle copies
- Checked the entire chunk for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: none are used in `irq.c` or `mmio.c`.
- Checked guest shared-memory reads (`vcpu_info(..., evtchn_upcall_pending)`): read once into a local `asserted` in `hvm_set_callback_irq_level` (`irq.c:256`), once as an unlocked hint in `hvm_maybe_deassert_evtchn_irq` (`irq.c:300`, re-read under `irq_lock`), and once in `hvm_vcpu_has_pending_irq` (`irq.c:532`). No double-fetch defect.
- Checked `mmio.c:16,46,91`: `subpage_mmio_accept` does an unlocked P2M query, and `subpage_mmio_read`/`subpage_mmio_write` re-verify `mfn != INVALID_MFN && t == p2m_mmio_direct` under `get_gfn_query`, returning `X86EMUL_RETRY` if changed.
- Leads: none.

### d. Locking, lock order, RCU, teardown races, and use after free
- Checked `hvm_set_pci_link_route` (`irq.c:334-351`): reads and writes `hvm_irq->dpci` (`clear_bit`/`set_bit` on `isairq_map`, reads `link_cnt[i]`) holding only `d->arch.hvm.irq_lock`, without `d->event_lock` (the documented lock protecting `struct hvm_irq_dpci`). Because `dm_op` (`dm.c:355`) uses `rcu_lock_remote_domain_by_id` (allowing dying domains) and `arch_pci_clean_pirqs` (`xen/drivers/passthrough/x86/hvm.c:1048-1063`) sets `dpci = NULL` and calls `xfree(dpci)` without RCU under only `d->event_lock`, concurrent `XEN_DMOP_set_pci_link_route` and `domain_kill` causes a UAF write or NULL dereference.
  - Leads: `LEAD X44-0040-02`.
- Checked `hvm_set_callback_via` (`irq.c:418-485`) together with `assert_gsi` (`irq.c:26-37`), `hvm_set_callback_irq_level` (`irq.c:245-292`), and `hvm_assert_evtchn_irq` (`irq.c:304-323`): `hvm_set_callback_via` allows leaving `HVMIRQ_callback_vector` after `PHYSDEVOP_map_pirq` has mapped emulated GSIs to pirqs, breaking the invariant in `xen/arch/x86/physdev.c:103-107` and allowing `assert_gsi` (holding `d->arch.hvm.irq_lock`) -> `send_guest_pirq` -> `hvm_assert_evtchn_irq` -> `hvm_set_callback_irq_level` to recursively acquire `d->arch.hvm.irq_lock`.
  - Leads: `LEAD X44-0040-03`.
- Checked `assert_gsi` (`irq.c:28-35`), `deassert_irq` (`irq.c:83-87`), and `hvm_inject_msi` (`irq.c:391-409`): `radix_tree_lookup` on `emuirq_pirq` and `pirq_tree` is RCU-safe (`radix_tree_node_free` and `free_pirq_struct` use `call_rcu`) under `irq_lock` or `dm_op`'s `rcu_lock_remote_domain_by_id`.
- Checked `hvm_assert_evtchn_irq` (`irq.c:308`): `v->arch.hvm.assert_evtchn_irq_tasklet` is killed in `hvm_vcpu_destroy` (`hvm.c:1702`) after `evtchn_destroy`.
- Checked `hvm_vcpu_has_pending_irq` (`irq.c:531-533`): lockless read of `callback_via_type` and `callback_via.vector` racing with `hvm_set_callback_via` only affects which 8-bit vector is injected to the guest itself.
- Checked `mmio.c:46-72,91-100`: `get_gfn_query` (`MM_LOCK_ORDER_p2m = 16`) -> `subpage_mmio_map_page` (`ioremap` -> `heap_lock` `MM_LOCK_ORDER_page_alloc = 56`, `subpage_ro_lock`) respects Xen's mm lock order; `subpage_ro_ranges` is `LIST_HEAD_RO_AFTER_INIT` and never mutated after boot.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU domain locks, `get_gfn`/`put_gfn`, grant map counts)
- Checked `irq.c`: no page, domain, gfn, or grant reference-count acquisitions/releases.
- Checked `mmio.c:46-73` (`subpage_mmio_read`): `get_gfn_query` at line 46 is paired with `put_gfn` on all four exit paths (lines 49, 56, 63, 72).
- Checked `mmio.c:91-101` (`subpage_mmio_write`): `get_gfn_query` at line 91 is paired with `put_gfn` on both exit paths (lines 94, 100).
- Checked `mmio.c:16` (`subpage_mmio_accept`): uses `get_gfn_query_unlocked` (no lock/ref acquired).
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `__hvm_pci_intx_assert` (`irq.c:98-106`) and `__hvm_pci_intx_deassert` (`irq.c:133-141`): mutates `pci_intx.i` before checking `gsi >= hvm_irq->nr_gsis`; for domU `hvm_pci_intx_gsi` is `16..47 < 48` (`nr_gsis`), so the early return is only reachable if `nr_gsis` was corrupted (covered as a consequence of `LEAD X44-0040-01`).
- Checked `hvm_set_callback_via` (`irq.c:437-484`): invalid new GSI resets `callback_via_type = HVMIRQ_callback_none` after tearing down old callback while preserving `callback_via_asserted` so a later valid setup stays balanced.
- Checked `hvm_inject_msi` (`irq.c:398-408`): checks `map_domain_emuirq_pirq` return code and non-NULL `pirq_info` before `send_guest_pirq`.
- Checked `mmio.c:47-68,92-96`: early error paths release `put_gfn`, leave `*data = ~0UL` on read errors, and make no partial state updates.
- Leads: none (secondary effect of `nr_gsis` corruption covered under `LEAD X44-0040-01`).

### g. Hypercall continuations and preemption
- Checked all loops in `irq.c` (`347`, `487`, `601`, `616`, `713`, `717`, `721-722`, `747`, `763`, `767`, `790`) and `mmio.c` (`subpage_mmio_find_page` over boot-time `subpage_ro_ranges`): no hypercall continuations and no guest-controlled unbounded loops (`for_each_vcpu` in `hvm_set_callback_via` is bounded by `d->max_vcpus`; `nr_gsis` is 48 for domU).
- Leads: none.

### h. `ASSERT()`-only checks, and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked all `ASSERT`/`ASSERT_UNREACHABLE` sites in `irq.c`:
  - `irq.c:96,131` (`__hvm_pci_intx_assert`, `__hvm_pci_intx_deassert`): `ASSERT((device <= 31) && (intx <= 3))` is the sole bounds check on `device`/`intx` from stubdom `XEN_DOMCTL_bind_pt_irq` (panics debug builds, OOB bitops in release builds).
    - Leads: `LEAD X44-0040-01`.
  - `irq.c:46,65` (`hvm_ioapic_{assert,deassert}`): `ASSERT_UNREACHABLE()` behind `gsi >= nr_gsis` check; caller `hpet.c` bounds route to `20..23 < 48`.
  - `irq.c:104,139`: `ASSERT_UNREACHABLE()` behind `gsi >= nr_gsis`; `hvm_pci_intx_gsi` is `16..47 < 48` for domU.
  - `irq.c:166,195`: `hvm_gsi_{assert,deassert}` are dom0-only (`unreachable`).
  - `irq.c:212,234` (`hvm_isa_irq_{assert,deassert}`): `ASSERT(isa_irq < NR_ISA_IRQS)`; all callers enforce `isa_irq < 16`.
  - `irq.c:251` (`hvm_set_callback_irq_level`): `ASSERT(v->vcpu_id == 0)`; both callers guarantee vCPU 0 (`irq.c:301,321`).
- Checked `mmio.c`: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.

### i. Uninitialised data copied to a guest (padding, partial structures)
- Checked `subpage_mmio_read` (`mmio.c:37,70`): `*data` is initialised to `~0UL` before any error return, and `read_mmio` zero-extends 1/2/4/8-byte loads.
- Checked `irq_save_pci`, `irq_save_isa`, `irq_save_link` (`irq.c:652-701`, dom0-only): `hvm_hw_pci_irqs` and `hvm_hw_isa_irqs` union `i[]` with full-width `pad[]`, and `hvm_hw_pci_link.pad0[4]` is zero-allocated in `hvm_domain_initialise` and never dirtied.
- Leads: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked `xen/.config`: `CONFIG_PV32` is off. `compat_dm_op` (`dm.c:657`) translates `dm_op_buf` before calling `dm_op`.
- Checked PVH (`XEN_X86_EMU_LAPIC`, `!has_vpic`, `!has_vioapic`, `!has_pirq`) vs HVM (`XEN_X86_EMU_ALL & ~VPCI`): `hvm_set_callback_via` (`irq.c:430-432`) blocks non-vector callback modes whenever `!has_vlapic(d) || !has_vioapic(d) || !has_vpic(d)`, preventing PVH domains from reaching `vpic_irq_positive_edge` (where uninitialised `vpic[0].is_master == 0` would otherwise cause backwards OOB recursion in `vpic_update_int_output`).
- Checked `hvm_set_callback_via` (`irq.c:487-489`) cross-vCPU loop and `hvm_vcpu_has_pending_irq` (`irq.c:531-533`) lockless read of `callback_via`: safe.
- Leads: none.

### k. XSM checks (privileged operations reachable by stubdom or driver domain)
- Checked every external entry point into `irq.c`:
  - `dm_op` sub-ops (`dm.c:363`): `xsm_dm_op(XSM_DM_PRIV, d)` — intentionally reachable by stub domains targeting their HVM domain, but `dm_op` lacks a `d->is_dying` check (enabling `LEAD X44-0040-02`).
  - `XEN_DOMCTL_bind_pt_irq` (`arch/x86/domctl.c:624,634`): `xsm_bind_pt_irq(XSM_DM_PRIV, d, bind)` and `irq_access_permitted(currd, irq)` — intentionally reachable by driver-domain stubdoms, exposing unvalidated `u.pci.{device,intx}` (`LEAD X44-0040-01`).
  - `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)` (`hvm.c:4137,4144`): `xsm_hvm_param(XSM_TARGET, d, ...)` — intentionally self-callable by HVM/PVH guests (exposing `LEAD X44-0040-03` and `LEAD X44-0040-04`).
  - `XEN_DOMCTL_{get,set}hvmcontext[_partial]` (`common/domctl.c:550`): `xsm_domctl(XSM_PRIV, d, op)` — dom0-only.
  - Debug key `'I'`: `xsm_sysctl(XSM_PRIV)` — dom0-only.
  - Note: in `r44`/`r43`, `hvm_inject_msi` (`irq.c:385`) lacks the `has_pirq(d)` gate later added upstream in commit `e4956d5e6b`, allowing a stubdom to enter the `vector == 0` PIRQ path when `!has_pirq(d)` (still bounded by `map_domain_emuirq_pirq`'s `pirq < d->nr_pirqs` check; functional/ESR quirk only).
- Leads: none beyond `LEAD X44-0040-01` and `LEAD X44-0040-02`.

### l. Chunk's own XSA history (`XSA-96`, `XSA-169`, `XSA-261`)
- `XSA-96` (`6f4cc0ac4162`, `hvm_inject_msi` NULL dereference of `pirq_info()` and un-ratelimited `printk`): fix at `irq.c:391-409` is complete; checked all other `pirq_info()` callers (`irq.c:29,84` both null-checked via `hvm_domain_use_pirq`).
- `XSA-169` (`5c1048565ba5`, guest-triggerable log spam in `hvm_set_callback_via`): fix (`#ifndef NDEBUG` at `irq.c:491-508`) is complete; all remaining guest-reachable logs in `irq.c` and `mmio.c` use `dprintk`/`gprintk`.
- `XSA-261` (`14c3f68a5736`, release-build OOB memory corruption via `ASSERT()`-only IRQ range check on `hvm_isa_irq_assert` -> `vpic`): fixed the HPET/ISA path by introducing `hvm_ioapic_assert` with a runtime `gsi >= nr_gsis` check, **but left the exact same `ASSERT()`-only bounds-check bug class in `__hvm_pci_intx_assert` (`irq.c:96`) and `__hvm_pci_intx_deassert` (`irq.c:131`)**, reachable with arbitrary `uint8_t` `device`/`intx` via stubdom `XEN_DOMCTL_bind_pt_irq`.
  - Leads: `LEAD X44-0040-01`.
- `mmio.c`: no XSAs in `xsa-history.tsv`. (The earlier Qubes R4.3 downstream backport bug `C-01` in `subpage_mmio_write_emulate()` missing `+ offset` is in `xen/arch/x86/mm.c` and is already fixed in `r44` at `xen/arch/x86/mm.c:5201`.)
