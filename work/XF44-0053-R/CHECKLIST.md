# Bug-Class Checklist — X44-0053 (`xen/arch/x86/hvm/vlapic.c:1-1479`, r44)

a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked vector bitmap helpers (`vlapic_find_highest_vector:72-82`, `vlapic_test_and_set_irr:88-91`, `vlapic_clear_irr:93-96`, `vlapic_test_irq:137-147`, `vlapic_set_irq:149-171`, `vlapic_ack_pending_irq:1383-1416`): `word_offset` loops over 8 words (`0..7`); vectors are `uint8_t` or validated via `APIC_VECTOR_VALID` (`>= 16`).
- Checked MMIO/MSR offsets (`vlapic_mmio_read:621-653`, `guest_rdmsr_x2apic:655-695`, `vlapic_mmio_write:917-964`, `vlapic_apicv_write:966-983`, `guest_wrmsr_x2apic:985-1069`, `vlapic_range:1071-1079`): offsets stay within `APIC_TDCR` (`0x3e0`) or the 4 KiB `regs_page`; sub-dword shifts stay within 32 bits (`alignment + len <= 4`).
- Checked timer math (`vlapic_get_tmcct:557-581`, `vlapic_set_tdcr:583-595`, `vlapic_update_timer:717-788`, `vlapic_tdt_msr_set:1209-1269`): `timer_divisor` is always `1..128` (non-zero); `TMICT * 10 * 128` fits comfortably in 64 bits; `vlapic_tdt_msr_set` clamps `gtsc_to_gtime()` output with `max_t(int64_t, delta, 0)`.
- Leads: none.

b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked existing nospec sites: `guest_rdmsr_x2apic:684` (`readable`), `vlapic_reg_write:879` (`vlapic_lvt_mask`), `guest_wrmsr_x2apic:1066` (`offset`).
- Checked MMIO paths (`vlapic_mmio_read:636-638`, `vlapic_mmio_write:938-942`, `vlapic_apicv_write:969`): `vlapic_range` bounds architectural `offset < PAGE_SIZE`, `vlapic->regs` is a dedicated zeroed 4 KiB page (`vlapic_init:1695-1706`), and `vlapic_mmio_read` performs a single register load with no secret-dependent follow-up memory indexing.
- Leads: none.

c. Guest memory double fetch and unchecked guest handles
- Checked the entire chunk for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: none are used. The only guest-shared read is the single-byte `vcpu_info(v, evtchn_upcall_pending)` check in `vlapic_reg_write:845`.
- Leads: none.

d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `vlapic_adjust_i8259_target` (`vlapic.c:1313-1331`) and its callers (`vioapic_write_redirent` at `vioapic.c:233,258`, `vlapic_reg_write` at `vlapic.c:883`, `lapic_load_regs` at `vlapic.c:1671`): `vioapic_write_redirent` holds `d->arch.hvm.irq_lock` across `vlapic_adjust_i8259_target` -> `pt_adjust_global_vcpu_target` (`vpt.c:622-635`), which acquires `vpit->lock`, `pl_time->vrtc.lock`, and `pl_time->vhpet.lock`. Both `rtc.c` (`rtc_ioport_read:657,692`, `rtc_ioport_write:478,553`, `rtc_update_timer2:237,242`, `rtc_alarm_cb:462,466`) and `hpet.c` (`hpet_write:369,431`) take `vrtc.lock` or `vhpet.lock` before calling `hvm_isa_irq_*` / `hvm_ioapic_deassert` (`irq.c:69,214,236`), which acquire `d->arch.hvm.irq_lock`. In addition, `vlapic_reg_write:883` calls `vlapic_adjust_i8259_target` without `irq_lock`, racing on `redirtbl[0]` and `i8259_target`.
- Checked `vlapic_init_sipi_one:272-311` and `vlapic_init_sipi_action:313-334`: `vcpu_pause` precedes `domain_lock`; `vlapic_do_init:1462` calls `destroy_periodic_time` under `domain_lock` (`domain_lock -> pt_migrate -> tm_lock`), and timer callbacks never take `domain_lock`; `vlapic_destroy:1725` kills the tasklet before freeing `regs_page`.
- Checked `vlapic_lowest_prio:385-414` -> `vlapic_get_ppr:178-197` -> `vlapic_find_highest_vector:72-82`: lockless double-read of ISR word can produce a stale PPR during concurrent EOI, affecting only guest-internal routing priority.
- Leads: `X44-0053R-01`.

e. Reference counts (pages, domains, grants)
- Checked lines 1-1479 for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, and grant operations: none occur in this range (`regs_page` lifecycle is in `vlapic_init`/`vlapic_destroy` outside the chunk).
- Leads: none.

f. Error paths leaving state half-updated
- Checked `guest_wrmsr_apic_base:1109-1199` and `guest_wrmsr_x2apic:985-1069`: all `X86EMUL_EXCEPTION` returns occur before mutating `apic_base_msr`, `hw.disabled`, `APIC_ICR2`, or calling `vlapic_reg_write`.
- Checked `vlapic_init_sipi_one:289-295`: `arch_vcpu_reset` always returns `0` for HVM vCPUs.
- Leads: none.

g. Hypercall continuations, preemption, and unbounded loops
- Checked every loop in the chunk: `vlapic_find_highest_vector:78` (max 8), `vlapic_EOI_set:430-458` (max 2), `vlapic_reg_write:833` and `vlapic_do_init:1434,1455` (max 8/6), and `for_each_vcpu` / circular vCPU loops in `vlapic_init_sipi_action:325`, `vlapic_lowest_prio:397`, `vlapic_ipi:544`, and `vlapic_adjust_i8259_target:1320` (all bounded by `HVM_MAX_VCPUS = 128`).
- Leads: none.

h. `ASSERT()`, `BUG()`, `BUG_ON()`, `WARN()`, `domain_crash()`, and `panic()` paths
- Checked `vlapic_init_sipi_one:292` (`ASSERT(!rc)`: HVM `arch_vcpu_reset` returns 0) and `:305` (`BUG()`: only INIT/STARTUP stored in `init_sipi.icr`).
- Checked `vlapic_accept_irq:375` (`BUG()`: INIT/STARTUP handled in `vlapic_ipi:507-518`) and `:380` (`domain_crash(v->domain)` on `APIC_DM_EXTINT`: affects caller's own domain only).
- Checked `vlapic_ipi:511` (`WARN()` if `init_sipi.icr != 0`: prevented by `vcpu_pause_nosync` before tasklet completion).
- Checked `guest_rdmsr_x2apic:678` and `guest_wrmsr_x2apic:991` (`ASSERT(v == current)`: enforced in `msr.c:257,567`) and `__vlapic_accept_pic_intr:1278` (`ASSERT(has_vpic(d))`: guarded by both callers at `vlapic.c:1301,1317`).
- Leads: none.

i. Uninitialized data copied to a guest
- Checked `vlapic_mmio_read:627,651` (`result = 0`), `guest_rdmsr_x2apic:670,692` (`high = 0`), `vlapic_tdt_msr_get:1203-1206`, and `vlapic_init:1706` (`clear_page(vlapic->regs)`).
- Leads: none.

j. 32-bit compat, PV vs HVM vs PVH differences, and cross-vCPU state
- Checked domain-type gating: PV domains cannot invoke vLAPIC handlers (`is_hvm_domain(d)` / `has_vlapic(d)`); PVH domUs have `X86_EMU_LAPIC` only and bail out of PIC paths via `has_vpic(d)`; HVM domUs have `X86_EMU_ALL & ~X86_EMU_VPCI` and reach `vlapic_adjust_i8259_target`.
- Checked cross-vCPU state updates in `vlapic_ipi`, `vlapic_init_sipi_action`, `vlapic_lowest_prio`, and `vlapic_adjust_i8259_target` (cross-vCPU lock inversion and unlocked `i8259_target` update).
- Leads: `X44-0053R-01`.

k. XSM checks for stub or driver domains
- Checked all 46 functions: none perform cross-domain or privileged operations; all operate on `current` or the caller's own domain, and PV stub domains do not execute HVM vLAPIC paths.
- Leads: none.

l. Chunk XSA history (XSA-45, XSA-108, XSA-462)
- XSA-45 (`4939f9a6dee4`): HVM `arch_vcpu_reset` returns 0 without page-table teardown, so `vlapic_init_sipi_one:291-292` cannot observe `-ERESTART`.
- XSA-108 (`8d0a20587e4e`): `guest_rdmsr_x2apic:657-686` and `guest_wrmsr_x2apic:996-1064` enforce strict whitelists and bounds with `array_index_nospec` across the x2APIC MSR range (`0x800..0x8ff`); no out-of-bounds read past `regs_page`.
- XSA-462 (`c42d9ec61f6d`): `vlapic_error:114-134` is now lockless (`test_and_set_bit` on `pending_esr`) and gates `vlapic_set_irq` with `APIC_VECTOR_VALID(lvterr)` to prevent recursion.
- Leads: none.
