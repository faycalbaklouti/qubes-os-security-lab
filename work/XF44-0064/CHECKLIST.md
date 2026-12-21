# Bug-Class Checklist — X44-0064

Chunk: `X44-0064` (`r44`, `xen/arch/x86/hvm/vpic.c:1-576`, `xen/arch/x86/hvm/vpt.c:1-673`, 44 functions).

## Scope.tsv Reachability Check

`scope.tsv` notes both `xen/arch/x86/hvm/vpic.c` and `xen/arch/x86/hvm/vpt.c` as "reached by every HVM or PVH qube". Checking against `tools/libs/light/libxl_x86.c:11,16` and the `has_vpic`/`has_vpit`/`has_vrtc`/`has_vhpet` guards in the code:

- `xen/arch/x86/hvm/vpic.c`: PVH qubes are created with `emulation_flags = XEN_X86_EMU_LAPIC` (`has_vpic(d) == false`), so `vpic_init()` (`vpic.c:502`) registers no port I/O handlers, `vlapic_accept_pic_intr()` (`vlapic.c:1301`) returns 0, `hvm_set_callback_via()` (`irq.c:431`) refuses non-vector callbacks without `has_vpic(d)`, and `vpic_reset()` (`vpic.c:486`) returns immediately. Only HVM qubes (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`) and their PV stub domains reach `vpic.c`.
- `xen/arch/x86/hvm/vpt.c`: PVH qubes reach only the `PTSRC_lapic` vLAPIC timer paths (`create_periodic_time`, `destroy_periodic_time`, `pt_save_timer`, `pt_restore_timer`, `pt_timer_fn`, `pt_irq_fired`, `pt_update_irq`, `is_pt_irq`, `pt_intr_post`, `pt_migrate`, `pt_resume`, `pt_may_unmask_irq`) and guest-time helpers (`hvm_get_guest_time_fixed`, `hvm_set_guest_time`). All `PTSRC_isa` / `PTSRC_ioapic` (PIT/RTC/HPET) and `pt_adjust_global_vcpu_target` (`has_vpit(d)`) paths are HVM-only.

## Per-Class Review

### (a) Sizes, counts and indices from a guest
- Checked every array index, bit shift, division, and counter in `vpic.c`:
  - `vpic.c:59`: `ror8(mask, vpic->priority_add)` with `mask != 0`; all guest-writable paths (`vpic.c:153,208,276,284`) mask `priority_add` with `& 7`, keeping the rotate count in `0..7`. (Dom0-only note: `vpic_check()` at `vpic.c:446-452` omits checking `s->priority_add <= 7` and `s->int_output` consistency against `vpic_get_highest_priority_irq`, which only dom0 can reach via `XEN_DOMCTL_sethvmcontext`.)
  - `vpic.c:127,134`: `(--vpic)` in `vpic_update_int_output()` assumes `vpic[0].is_master == 1`; violated when `vpic_reset()` clears `vpic[0].is_master` without `irq_lock` -> `LEAD X44-0064-02`.
  - `vpic.c:141,516,534`: `1 << irq` / `1 << (irq & 7)` bounded to `0..7`; `vpic[!!(port & 0x80)]` (`vpic.c:359`), `vpic[port & 1]` (`vpic.c:377`, with `bytes <= 2 - (port & 1)` enforced by `hvm_portio_accept` at `intercept.c:74`), `vpic[!!(irq & 8)]` (`vpic.c:515,533`), `vpic[irq >> 3]` (`vpic.c:566` for `irq` in `0..15`).
  - `vpic.c:222,301,308,311,319`: 4-bit `init_state` transitions (`1 -> 2 -> 3 -> 0`) never overflow bits `0..1` into bits `2..3`.
- Checked every array index, division, and counter in `vpt.c`:
  - `vpt.c:80`: `v->domain->arch.hvm.vpic[isa_irq >> 3].irq_base` in `pt_irq_vector()` is not guarded against `pt->source == PTSRC_ioapic` (`pt->irq` in `20..23` from HPET `HPET_TN_INT_ROUTE_CAP_VAL = 0x00f00000`), indexing `vpic[2]` out of bounds into `d->arch.hvm.vioapic` -> `LEAD X44-0064-03`.
  - `vpt.c:114`: `v->domain->arch.hvm.vpic[pt->irq >> 3].imr` in `pt_irq_masked()` is under `case PTSRC_isa:` (`irq < NR_ISA_IRQS` checked at `vpt.c:494`), except if `h->pt[tn]` is resurrected onto `tm_list` mid-`hpet_set_timer()` source switch via `LEAD X44-0064-05`.
  - `vpt.c:364,377,383`: `pt_update_irq()` reads `earliest_pt->source` after releasing `tm_lock`, allowing `irq` in `20..23` from a `PTSRC_ioapic` HPET timer to enter `case PTSRC_isa:` -> `LEAD X44-0064-06`.
  - `vpt.c:198`: `missed_ticks / (s_time_t) pt->period + 1` in `pt_process_missed_ticks()` returns early when `pt->one_shot` (`!period`), `create_periodic_time()` clamps non-zero `period >= 100000` (`vpt.c:512-517`), and all callers (`emul-i8254.c`, `rtc.c`, `vlapic.c`, `hpet.c:41-43,509-510`) keep `period < 2^54 << INT64_MAX`, preventing divide-by-zero or negative divisor.
  - `vpt.c:303`: `--pt->pending_intr_nr` in `pt_irq_fired()` can underflow `0 -> 0xffffffff` when `pt_update_irq()` lines `411-418` call `pt_irq_fired()` on a re-armed periodic timer -> `LEAD X44-0064-07`.
  - `vpt.c:526,532`: `NOW() + delta` and `align_timer(pt->scheduled, pt->period)` (`timer.c:543`) operate with `period >= 100000` when `!one_shot`.
- Leads produced: `LEAD X44-0064-02`, `LEAD X44-0064-03`, `LEAD X44-0064-05`, `LEAD X44-0064-06`, `LEAD X44-0064-07`.

### (b) Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing sites in `vpic.c` (`vpic.c:359,377,417,467,515,533,566`) and `vpt.c` (`vpt.c:80,114,379,634,667`):
  - `vpic.c:359` (`!!(port & 0x80)`), `vpic.c:377` (`port & 1`), `vpic.c:515,533` (`!!(irq & 8)`): 1-bit masked/boolean indices always in `{0, 1}`.
  - `vpic.c:566` (`vpic[irq >> 3]`): `irq` returned by `vpic_intack()` is in `0..15`.
  - `vpt.c:80` (`vpic[isa_irq >> 3]`): architecturally out of bounds (`isa_irq` in `20..23`) rather than merely speculative -> `LEAD X44-0064-03`.
  - `vpt.c:378-379` (`if ( platform_legacy_irq(irq) ... && vpic[irq >> 3].int_output )`): `irq` is only `>= 16` via `LEAD X44-0064-06` (missing `source` snapshot); with `source` fixed, `PTSRC_isa` always has `irq < 16`.
  - `vpt.c:634,667`: loop index `i` bounded by compile-time constant `HPET_TIMER_NUM` (3).
- Leads produced: `LEAD X44-0064-03`, `LEAD X44-0064-06`.

### (c) Guest memory read twice (double fetch) or unchecked guest handles
- Checked all functions in `vpic.c` and `vpt.c` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`.
- Neither file accesses guest memory directly or handles guest pointers; all guest values enter by value via port I/O intercept callbacks (`vpic_intercept_pic_io`, `vpic_intercept_elcr_io`), `HVMOP_set_param`, or emulated timer helpers (`emul-i8254.c`, `rtc.c`, `hpet.c`, `vlapic.c`).
- Leads produced: none.

### (d) Locking, lock ordering, RCU, teardown races, use-after-free
- Checked every lock in `vpic.c` (`d->arch.hvm.irq_lock` via `vpic_lock`/`vpic_unlock`) and `vpt.c` (`pl_time_lock`, `pl_time->pt_migrate`, `v->arch.hvm.tm_lock`, `vpit->lock`, `vrtc.lock`, `vhpet.lock`, plus caller locks `d->arch.hvm.irq_lock` and `domain_lock`):
  - `vpic.c:335-339` (`vpic_ioport_read`): tests and writes bitfield `vpic->poll = 0` without `vpic_lock(vpic)`, racing on byte 5 with `vpic_ioport_write()` writing `special_mask_mode` / `special_fully_nested_mode` -> `LEAD X44-0064-01`.
  - `vpic.c:386` (`vpic_intercept_elcr_io`): writes standalone `uint8_t elcr` without `vpic_lock(vpic)`; `elcr` does not share a storage byte with bitfields and does not feed `vpic_get_highest_priority_irq()` or `int_output`.
  - `vpic.c:482-498` (`vpic_reset`): called from `hvm_s3_suspend()` (`hvm.c:4064`) under `domain_pause(d)` + `domain_lock(d)` without `d->arch.hvm.irq_lock`, and before `pit_reset`/`rtc_reset`/`pmtimer_reset`/`hpet_reset`, racing with concurrent IRQ assertions (`pmtimer`/`rtc` timers, `dpci` softirqs, `evtchn` callbacks, DMOPs) -> `LEAD X44-0064-02`.
  - `vpt.c:36-46` (`hvm_get_guest_time_fixed`): `pl_time_lock` is a pure leaf lock (only `get_s_time_fixed` inside).
  - `vpt.c:171-185` (`pt_lock`/`pt_unlock`): `_read_lock(&pl_time->pt_migrate)` has a full memory barrier (`atomic_add_return`) preventing compiler hoisting of `pt->vcpu` before `spin_lock(&pt->vcpu->arch.hvm.tm_lock)`; `pt_unlock` releases in reverse order while `pt->vcpu` is still stabilized.
  - `vpt.c:611-636` (`pt_adjust_global_vcpu_target`): called from `vioapic_write_redirent()` (`vioapic.c:258`) while holding `d->arch.hvm.irq_lock`, then acquires `vpit->lock`, `pl_time->vrtc.lock` (`vpt.c:628`), and `pl_time->vhpet.lock` (`vpt.c:632`), inverting `rtc_ioport_read()`/`rtc_update_irq()` (`vrtc.lock` -> `irq_lock`) and `hpet_write()` (`vhpet.lock` -> `irq_lock`) -> `LEAD X44-0064-04`.
  - `vpt.c:266-279`, `489-558`, `560-578`, `639-652` (`pt_timer_fn`, `create_periodic_time`, `destroy_periodic_time`, `pt_resume`): `destroy_periodic_time` drops `pt_lock` before `kill_timer`, `pt_timer_fn` increments `pending_intr_nr` without checking `on_list`, `pt_may_unmask_irq` -> `pt_resume` runs without device locks and re-links `pt` onto `tm_list`, and `create_periodic_time` calls `destroy_periodic_time` outside `write_lock(&pt_migrate)` and calls `list_add` unconditionally -> `LEAD X44-0064-05`.
  - `vpt.c:364` (`pt_update_irq`): reads `earliest_pt->source` after `pt_vcpu_unlock(v)` -> `LEAD X44-0064-06`.
  - `vpt.c:409-419` (`pt_update_irq`): re-acquires `pt_vcpu_lock(v)` and matches `pt == earliest_pt` without generation/state validation -> `LEAD X44-0064-07`.
- Leads produced: `LEAD X44-0064-01`, `LEAD X44-0064-02`, `LEAD X44-0064-04`, `LEAD X44-0064-05`, `LEAD X44-0064-06`, `LEAD X44-0064-07`.

### (e) Reference counts
- Checked all 44 functions in `vpic.c` and `vpt.c` for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant map references.
- Neither file acquires or releases page, domain, RCU, or grant reference counts; all `struct domain *` and `struct vcpu *` pointers are owned by callers or derived from embedded domain/vCPU members valid for the domain lifetime.
- Leads produced: none.

### (f) Error paths leaving state half-updated
- Checked all error returns in `vpic.c`: `vpic_intercept_pic_io` (`vpic.c:352-357`), `vpic_save` (`vpic.c:418-419`), `vpic_check` (`vpic.c:430-452`), `vpic_load` (`vpic.c:462-471`), `vpic_ack_pending_irq` (`vpic.c:559-564`).
- Checked all error paths in `vpt.c`: `pt_irq_vector` (`vpt.c:86-92`), `pt_irq_masked` (`vpt.c:127-134`), `pt_update_irq` (`vpt.c:352-356,388-389,395-424`), `create_periodic_time` (`vpt.c:493-501`).
- On `pt_update_irq` lines `395-424`, if a level timer is destroyed/replaced between `hvm_ioapic_assert` and the `pt_vcpu_lock` re-check, `hvm_ioapic_deassert` is not called (known `EXP-U4-03` GSI assert-count leak; related to `LEAD X44-0064-07`).
- Leads produced: `LEAD X44-0064-07`.

### (g) Hypercall continuations and preemption
- Checked all loops in `vpic.c` (`vpic.c:231` over 8-bit `pending`, `vpic.c:379` at most 2 bytes, `vpic.c:415` 2 iterations) and `vpt.c` (`vpt.c:236,252,328,411,437,483` over `v->arch.hvm.tm_list`, `vpt.c:633,666` over `HPET_TIMER_NUM = 3`).
- Under normal operation every loop is tightly bounded (at most 6 periodic timers per vCPU).
- Under `LEAD X44-0064-05`, duplicate `list_add(&pt->list, &v->arch.hvm.tm_list)` turns `tm_list` into a cycle (`pt->list.next == &pt->list`), making every `list_for_each_entry` traversal over `tm_list` an unbounded non-preemptible infinite loop while holding `tm_lock`.
- Leads produced: `LEAD X44-0064-05`.

### (h) `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- `vpic.c:168,175`: `BUG_ON(irq < 0)` in `vpic_intack()` (active in release builds) — reachable via `LEAD X44-0064-01` (line 168) and `LEAD X44-0064-02` (lines 168 and 175).
- `vpic.c:375`: `BUG_ON(bytes > 2 - (port & 1))` in `vpic_intercept_elcr_io()` — guarded by `hvm_portio_accept()` (`intercept.c:74`, `addr >= 0x4d0 && addr + size <= 0x4d2`).
- `vpic.c:50,68,98,143,466,518-520,536-538,554`: `ASSERT()` only (compiled out in Qubes release builds `# CONFIG_DEBUG is not set`; `vpic.c:519,537` reachable in debug builds via `LEAD X44-0064-06`).
- `vpt.c:34,83,140,499,582`: `ASSERT()` / `ASSERT_UNREACHABLE()` only.
- `vpt.c:90,132`: `domain_crash(v->domain)` on `vioapic_get_vector`/`vioapic_get_mask` `< 0`; only affects the caller's own domain and unreachable under standard HVM IOAPIC configuration (`nr_gsis == vioapic->nr_pins`).
- Leads produced: `LEAD X44-0064-01`, `LEAD X44-0064-02`, `LEAD X44-0064-06`.

### (i) Uninitialized data copied to a guest
- `vpic.c:355,364` (`vpic_intercept_pic_io`): initializes `*val = ~0` on invalid access size (`bytes != 1`) and `(uint8_t)vpic_ioport_read(...)` on 1-byte reads.
- `vpic.c:391-396` (`vpic_intercept_elcr_io`): assigns `*val = data` on `shift == 0`, then `|= data << 8` on the second byte; zero-extended, no stack leak.
- `vpic.c:418` (`vpic_save`): dom0-only; `vpic_reset()` zeroes the whole 8-byte struct including the 1 unused padding bit in byte 5.
- `vpt.c:80` (`pt_irq_vector`): out-of-bounds read of `vpic[2].irq_base` reads byte 3 (bits 24..31) of the adjacent Xen heap pointer `d->arch.hvm.vioapic`, observable to the guest via `pt_intr_post()` delivery oracle -> `LEAD X44-0064-03`.
- Leads produced: `LEAD X44-0064-03`.

### (j) 32-bit compat translation; PV/HVM/PVH differences; other vCPUs
- No 32-bit compat layers exist in `vpic.c` or `vpt.c`.
- Checked PV, HVM, and PVH reachability: PV domains never invoke `vpic.c`/`vpt.c` for themselves, but a PV stub domain invokes `vpic_reset()` via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)` (`LEAD X44-0064-02`) and `vpic_irq_{positive,negative}_edge()` via DMOPs. PVH domains (`XEN_X86_EMU_LAPIC`) cannot reach `vpic.c` and reach only `PTSRC_lapic` and guest-time helpers in `vpt.c`.
- Multi-vCPU concurrent accesses on shared per-domain `vpic[]`, `vhpet`, `vrtc`, `vpit`, and `tm_list` state drive `LEAD X44-0064-01`, `04`, `05`, `06`, and `07`.
- Leads produced: `LEAD X44-0064-01`, `LEAD X44-0064-02`, `LEAD X44-0064-04`, `LEAD X44-0064-05`, `LEAD X44-0064-06`, `LEAD X44-0064-07`.

### (k) XSM checks for stub domains and driver domains
- Checked XSM checks on all entry paths reaching `vpic.c` and `vpt.c` under Qubes default (`CONFIG_XSM` not set -> `xen/include/xsm/dummy.h`):
  - `XEN_DOMCTL_gethvmcontext`, `XEN_DOMCTL_gethvmcontext_partial`, `XEN_DOMCTL_sethvmcontext`, `XEN_DOMCTL_createdomain` (`vpic_save`, `vpic_check`, `vpic_load`, `vpic_init`, `hvm_init_guest_time`): `xsm_domctl(XSM_PRIV)` at `domctl.c:550` -> dom0 only.
  - `HVMOP_set_param` (`HVM_PARAM_ACPI_S_STATE`, `hvm.c:4137,4177,4275`): `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` falls through to `XSM_DM_PRIV` (`src->target == target`), and `hvm_allow_set_param()` only rejects `d == current->domain`, allowing a compromised stub domain to repeatedly trigger `hvm_s3_suspend()` -> `vpic_reset()` and `hvm_s3_resume()` -> `LEAD X44-0064-02`.
  - `XEN_DMOP_set_isa_irq_level` / `set_pci_intx_level` / `set_pci_link_route`: `XSM_DM_PRIV`, bounds-checked in `dm.c:72,93` and `irq.c:331`.
- Leads produced: `LEAD X44-0064-02`.

### (l) Chunk's own XSA history
- **XSA-121** (`c9e57594e1ba`, `vpic.c:355` `*val = ~0` on wrong-sized I/O reads): verified both `vpic_intercept_pic_io` (`vpic.c:352-366`) and `vpic_intercept_elcr_io` (`vpic.c:389-396`) always initialize `*val` on every read path; fix is complete.
- **XSA-261** (`14c3f68a5736`, `vpt.c` `PTSRC_ioapic` HPET out-of-bounds `vpic[]` access): checked every site in `vpt.c` that handles `pt->source` / `pt->irq`. The fix updated `pt_irq_masked`, `pt_update_irq`, and `create_periodic_time`, but **missed** `pt_irq_vector` (`vpt.c:79-81`) and `is_pt_irq` (`vpt.c:439-440`), leaving an unconditional OOB read of `vpic[2].irq_base` (`d->arch.hvm.vioapic` byte 3) -> `LEAD X44-0064-03`, and left `earliest_pt->source` read unlocked in `pt_update_irq` (`vpt.c:364`) -> `LEAD X44-0064-06`.
- **XSA-336** (`8e76aef72820`, `vpt.c` `pt_migrate` rwlock for `pt->vcpu` migration): checked `pt_lock`, `pt_unlock`, `pt_adjust_vcpu`, `create_periodic_time`, `destroy_periodic_time`, `pt_adjust_global_vcpu_target`, and `pt_resume`. The `pt->vcpu` migration lock itself prevents lock/unlock vCPU mismatch, but `pt_adjust_global_vcpu_target` still creates an AB-BA deadlock with `irq_lock` via `vioapic_write_redirent` (`LEAD X44-0064-04`), and `destroy_periodic_time` + `pt_timer_fn` + `pt_resume` + `create_periodic_time` still allows duplicate `list_add` onto `tm_list` (`LEAD X44-0064-05`).
- **XSA-453** (`197ecd838a2a`, `vpt.c:152,171` `always_inline` on `pt_vcpu_lock` and `pt_lock`): verified both wrappers remain `static always_inline` and `_read_lock` in `pt_lock` is immediately followed by `spin_lock` (speculation barrier); fix is complete.
- Leads produced: `LEAD X44-0064-03`, `LEAD X44-0064-04`, `LEAD X44-0064-05`, `LEAD X44-0064-06`.
