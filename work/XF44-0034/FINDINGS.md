# Findings: X44-0034 (`xen/arch/x86/hvm/hpet.c:1-789`)

## LEAD X44-0034-01 | xen/arch/x86/hvm/hpet.c:431 | AB-BA spinlock/rwlock deadlock between `hpet_write()` (`vhpet.lock -> irq_lock`) and `vioapic_write_redirent()` (`irq_lock -> vhpet.lock`) hangs host physical CPUs

- **Path from attacker to the line**:
  - **vCPU A (lock order `vhpet.lock -> d->arch.hvm.irq_lock`)**:
    1. HVM guest executes an MMIO write to `HPET_STATUS` (`0xfed00020`, `val` with bit `i` set while `h->hpet.isr` bit `i` is set from a level-triggered HPET timer firing).
    2. `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:299`) -> `hvm_process_io_intercept()` (`xen/arch/x86/hvm/intercept.c:191`) -> `hvm_mmio_write()` (`intercept.c:57`) -> `hpet_write()` (`xen/arch/x86/hvm/hpet.c:345`).
    3. `hpet_write()` acquires `write_lock(&h->lock)` (`hpet.c:369`, i.e., `d->arch.hvm.pl_time->vhpet.lock`).
    4. Under `case HPET_STATUS:` (`hpet.c:417-436`), when `active = __test_and_clear_bit(i, &h->hpet.isr)` is true (`hpet.c:428-429`), `hpet_write()` calls `hvm_ioapic_deassert(v->domain, timer_int_route(h, i))` (`hpet.c:431`).
    5. `hvm_ioapic_deassert()` (`xen/arch/x86/hvm/irq.c:59`) acquires `spin_lock(&d->arch.hvm.irq_lock)` (`irq.c:69`).
  - **vCPU B (reverse lock order `d->arch.hvm.irq_lock -> vhpet.lock`)**:
    1. HVM guest executes an MMIO write to the vIO-APIC indirect window (`0xfec00010`) targeting RTE 0 (`gsi == 0`, e.g., toggling `dest_id` or `mask` with `delivery_mode == dest_ExtINT` so `__vlapic_accept_pic_intr()` switches the selected `i8259_target` between vCPU 0 and vCPU 1).
    2. `hvm_mmio_write()` (`intercept.c:57`) -> `vioapic_write()` (`xen/arch/x86/hvm/vioapic.c:353`) -> `vioapic_write_indirect()` (`vioapic.c:311, 346`) -> `vioapic_write_redirent()` (`vioapic.c:214`).
    3. `vioapic_write_redirent()` acquires `spin_lock(&d->arch.hvm.irq_lock)` (`vioapic.c:233`).
    4. For `gsi == 0`, it calls `vlapic_adjust_i8259_target(d)` (`vioapic.c:256-259`) while still holding `d->arch.hvm.irq_lock` (unlocked only at `vioapic.c:272`).
    5. When `d->arch.hvm.i8259_target` changes (`vlapic.c:1327-1330`), `vlapic_adjust_i8259_target()` calls `pt_adjust_global_vcpu_target(v)` (`xen/arch/x86/hvm/vpt.c:611`).
    6. `pt_adjust_global_vcpu_target()` acquires `write_lock(&pl_time->vhpet.lock)` (`vpt.c:632`) — the exact same lock held by vCPU A.
- **What the attacker controls and what goes wrong**:
  - Any 2-vCPU HVM guest controls both MMIO streams (`0xfed00020` and `0xfec00000`/`0xfec00010`) and controls when `h->hpet.isr` bit `i` is set (by arming a level-triggered HPET timer with `delta = 0`) and when `d->arch.hvm.i8259_target` flips (by toggling vIO-APIC RTE 0 `dest_id` between vCPU 0 and vCPU 1 with `dest_ExtINT` unmasked).
  - Quoted code (`xen/arch/x86/hvm/hpet.c:369, 417-436`):
    ```c
    write_lock(&h->lock);
    ...
    case HPET_STATUS:
        /* Write 1 to clear. Therefore don't use new_val directly here. */
        new_val = val << ((addr & 7) * 8);
        while ( new_val )
        {
            bool active;

            i = ffsl(new_val) - 1;
            if ( i >= HPET_TIMER_NUM )
                break;
            __clear_bit(i, &new_val);
            active = __test_and_clear_bit(i, &h->hpet.isr);
            if ( active )
            {
                hvm_ioapic_deassert(v->domain, timer_int_route(h, i));
                if ( hpet_enabled(h) && timer_enabled(h, i) &&
                     timer_level(h, i) && timer_is_periodic(h, i) )
                    set_start_timer(i);
            }
        }
        break;
    ```
  - Quoted code (`xen/arch/x86/hvm/irq.c:69-71`):
    ```c
    spin_lock(&d->arch.hvm.irq_lock);
    hvm_irq->gsi_assert_count[gsi]--;
    spin_unlock(&d->arch.hvm.irq_lock);
    ```
  - Quoted code (`xen/arch/x86/hvm/vioapic.c:233, 256-259, 272`):
    ```c
    spin_lock(&d->arch.hvm.irq_lock);
    ...
    if ( gsi == 0 )
    {
        vlapic_adjust_i8259_target(d);
    }
    ...
    spin_unlock(&d->arch.hvm.irq_lock);
    ```
  - Quoted code (`xen/arch/x86/hvm/vpt.c:617-635`):
    ```c
    if ( !v || !has_vpit(v->domain) )
        return;
    ...
    write_lock(&pl_time->vhpet.lock);
    for ( i = 0; i < HPET_TIMER_NUM; i++ )
        pt_adjust_vcpu(&pl_time->vhpet.pt[i], v);
    write_unlock(&pl_time->vhpet.lock);
    ```
  - Consequences:
    - `shown`: Permanent AB-BA deadlock between the two non-preemptible hypervisor locks (`_spin_lock` calls `preempt_disable()` at `xen/common/spinlock.c:322` and spins forever at `spinlock.c:324-330`; `queue_write_lock_slowpath` spins forever at `xen/common/rwlock.c:89-110`). Both host physical CPUs running vCPU A and vCPU B hang permanently in Ring -1 hypervisor context.
    - `inferred`: Host-wide denial of service. If Xen's NMI watchdog is enabled, the host panics after `opt_watchdog_timeout` (5 s); if the watchdog is off, the two physical CPUs stay permanently wedged, stalling Xen RCU grace periods, SMP cross-calls/TLB shootdowns, and any `domain_pause()` / `xl destroy` of the guest (eventually wedging dom0 and the whole host; a guest with N vCPUs can also wedge additional pCPUs attempting `irq_lock` or `vhpet.lock`).
- **Preconditions under Qubes defaults**:
  - Domain type: any HVM qube with at least 2 vCPUs. Under Qubes defaults, every qube with an assigned PCI device (`sys-net`, `sys-usb`) defaults to `virt_mode == "hvm"` (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`) and `vcpus == 2` (`qubesvm.py:903`). All HVM guests get `has_vhpet(d) == true`, `has_vpit(d) == true`, `has_vpic(d) == true`, and `has_vioapic(d) == true` (`tools/libs/light/libxl_x86.c:10-14`). PVH AppVMs are not affected (`libxl_x86.c:16` sets only `XEN_X86_EMU_LAPIC`).
  - XSM: off by default (not involved; MMIO emulation is always available to an HVM guest's kernel/Ring 0).
  - What could not be established from source alone: whether Qubes dom0 boot defaults pass `watchdog` on the Xen command line (determines whether the AB-BA deadlock manifests as an immediate host panic vs. permanent pCPU lockup / host hang on SMP barriers and RCU).
- **Decisive observation for a lab test**:
  - Run an unprivileged 2-vCPU HVM guest in which vCPU 0 repeatedly arms and clears a level-triggered HPET timer (`HPET_STATUS` writes when `isr` bit 0 is set) while vCPU 1 toggles vIO-APIC RTE 0 `dest_id` (with `delivery_mode = ExtINT`, unmasked) between vCPU 0 and vCPU 1. Observe host pCPU lockup (both pCPUs stuck in `hvm_ioapic_deassert` / `pt_adjust_global_vcpu_target`, or NMI watchdog panic / Xen serial `d` keyhandler showing the exact AB-BA cycle between `hpet_write` and `vioapic_write_redirent`).
- **Duplicate search**:
  - Upstream `git log -L 417,438:xen/arch/x86/hvm/hpet.c` and `git log -L 256,260:xen/arch/x86/hvm/vioapic.c` in `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`, 4.23-unstable): unfixed; `hpet.c` and `vioapic.c` are unchanged from `RELEASE-4.22.0` at these lines. Commit `603ad88fe8` previously fixed a different `irq_lock` deadlock for PVH dom0 in `vioapic_write_redirent()`, leaving `vlapic_adjust_i8259_target(d)` inside `irq_lock`.
  - `xsa-history.tsv`: `XSA-261` (`14c3f68a5736`) does not mention this deadlock.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `vlapic_adjust_i8259_target`, `pt_adjust_global_vcpu_target`, or an `irq_lock`/`vhpet.lock` AB-BA deadlock.
- **Comparison with r43**:
  - Identical code in r43 (`xen/arch/x86/hvm/hpet.c` is byte-identical sha256 `031b940b...`; `vioapic.c:234,257-260,273`, `vlapic.c:1321-1339`, `vpt.c:612-637` have the exact same lock inversion).
- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/hpet.c:hpet_write` and `xenidx.py query --tree r44 "spin_lock irq_lock calling vlapic_adjust_i8259_target or hvm_ioapic_deassert while holding timer lock"`: top hits included `vlapic_adjust_i8259_target`, `hvm_ioapic_deassert`, `hvm_isa_irq_deassert`, `hvm_isa_irq_assert`.
  - **Confirmed sibling variant in `xen/arch/x86/hvm/rtc.c`**: `pt_adjust_global_vcpu_target()` (`vpt.c:628-630`) also acquires `spin_lock(&pl_time->vrtc.lock)` while `vioapic_write_redirent()` holds `d->arch.hvm.irq_lock` (`irq_lock -> vrtc.lock`). Conversely, `rtc.c` acquires `spin_lock(&s->lock)` (`vrtc.lock`) and calls `hvm_isa_irq_deassert()` / `hvm_isa_irq_assert()` (`rtc.c:77-78` in `rtc_update_irq()`, and `rtc.c:692` in `rtc_ioport_read()` on `RTC_REG_C`), which acquire `spin_lock(&d->arch.hvm.irq_lock)` (`vrtc.lock -> irq_lock`) — a second AB-BA deadlock from the exact same `vioapic_write_redirent()` call site! Checked `emul-i8254.c` (`vpit.lock`): `emul-i8254.c` does not call `hvm_isa_irq_*` or acquire `irq_lock` under `vpit.lock`, so PIT does not form this cycle.
- **Optional features / parameters and Qubes defaults**:
  - `HVM` virt mode (`XEN_X86_EMU_HPET`, `XEN_X86_EMU_PIT`, `XEN_X86_EMU_PIC`, `XEN_X86_EMU_IOAPIC`): enabled by default for all HVM domains in `libxl_x86.c:10-14`; Qubes defaults PCI driver domains (`sys-net`, `sys-usb`) to `hvm` (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`). Guest cannot change domain emulation flags.
  - `HVM_PARAM_HPET_ENABLED`: defaulted to `true` by `libxl_create.c:359` and `hpet_init()` (`hpet.c:746`); Qubes `templates/libvirt/xen.xml` does not disable HPET. Guest cannot change `HVM_PARAM_HPET_ENABLED` (`hvm_allow_set_param` at `hvm.c:4179-4181` returns `-EPERM` for self).
  - `vcpus >= 2`: default is `2` in `qubes-core-admin/qubes/vm/qubesvm.py:903`. Guest cannot add vCPUs.
  - Xen NMI `watchdog` boot option: `unknown` in this workspace (default in `xen/arch/x86/nmi.c:46` is `false`; Qubes GRUB config not inspected in this chunk). Deadlock freezes host pCPUs regardless of watchdog.
- **Ratings**:
  - `defect: high` — Clear, provable AB-BA lock inversion between two non-preemptible hypervisor locks (`vhpet.lock` and `d->arch.hvm.irq_lock`) in standard release builds (`CONFIG_DEBUG=n`).
  - `trigger under Qubes defaults: high` — Any default 2-vCPU HVM qube (including `sys-net` and `sys-usb`) has HPET, vPIC, vPIT, and vIO-APIC enabled and can drive both MMIO paths concurrently with zero special configuration.

---

## LEAD X44-0034-02 | xen/arch/x86/hvm/hpet.c:287 | Unsynchronized mutation of `h->pt[tn].source` in `hpet_set_timer()` races with unlocked read in `pt_update_irq()`, routing IO-APIC IRQ 20..23 into `PTSRC_isa` paths (incomplete XSA-261 fix)

- **Path from attacker to the line**:
  - **vCPU A (timer interrupt injection)**:
    1. HVM guest arms HPET timer `tn` (`0` or `1`) in non-legacy mode (`HPET_CFG_LEGACY == 0`, `HPET_TN_ROUTE` in `20..23`, `h->pt[tn].source = PTSRC_ioapic`, `h->pt[tn].irq = 20..23`) so `pt->pending_intr_nr > 0`.
    2. On VM-entry interrupt check on the target vCPU, `vmx_intr_assist()` (`xen/arch/x86/hvm/vmx/intr.c:252`) or `svm_intr_assist()` (`xen/arch/x86/hvm/svm/intr.c:143`) calls `pt_update_irq(v)` (`xen/arch/x86/hvm/vpt.c:316`).
    3. Under `pt_vcpu_lock(v)` (`vpt.c:324`), `pt_update_irq()` selects `earliest_pt = &h->pt[tn]`, latches `irq = earliest_pt->irq` (`20..23`) and `level = earliest_pt->level` (`vpt.c:359-360`), and **releases `pt_vcpu_lock(v)` at `vpt.c:362`**.
    4. At `vpt.c:364`, **without holding any lock**, `pt_update_irq()` reads `earliest_pt->source`.
  - **vCPU B (HPET MMIO write mutating `h->pt[tn].source`)**:
    1. Concurrently, another vCPU writes `HPET_CFG` with `HPET_CFG_LEGACY` (`0x2`) set, then writes `HPET_Tn_CMP(tn)` (or `HPET_Tn_CFG(tn)` to restart timer `tn`).
    2. `hvm_mmio_write()` -> `hpet_write()` (`hpet.c:345`) -> `hpet_set_timer()` (`hpet.c:228, 559`).
    3. `hpet_set_timer()` calls `destroy_periodic_time(&h->pt[tn])` (`hpet.c:280`), which removes `pt` from `tm_list` and kills the Xen timer, **but does not wait for or synchronize with `pt_update_irq()` already past `vpt.c:362`**.
    4. `hpet_set_timer()` immediately writes `h->pt[tn].source = PTSRC_isa` (`hpet.c:287`).
    5. vCPU A now executes `switch ( earliest_pt->source )` at `vpt.c:364`, observes `PTSRC_isa` with its already-latched `irq = 20..23`, and enters `case PTSRC_isa:` (`vpt.c:376-391`), calling `hvm_isa_irq_deassert(v->domain, 20..23)` and `hvm_isa_irq_assert(v->domain, 20..23, ...)` (`xen/arch/x86/hvm/irq.c:204, 228`).
- **What the attacker controls and what goes wrong**:
  - Guest controls `HPET_CFG_LEGACY` (`hpet.c:382-383`) and timer 0/1 comparator/config writes to flip `h->pt[tn].source` between `PTSRC_ioapic` (with `irq` 20..23) and `PTSRC_isa` (with `irq` 0 or 8) while vCPU A is in `pt_update_irq()`.
  - Quoted code (`xen/arch/x86/hvm/hpet.c:280-293`):
    ```c
    destroy_periodic_time(&h->pt[tn]);
    if ( timer_is_legacy(h, tn) )
    {
        /* if LegacyReplacementRoute bit is set, HPET specification requires
           timer0 be routed to IRQ0 in NON-APIC or IRQ2 in the I/O APIC,
           timer1 be routed to IRQ8 in NON-APIC or IRQ8 in the I/O APIC. */
        irq = (tn == 0) ? 0 : RTC_IRQ;
        h->pt[tn].source = PTSRC_isa;
    }
    else
    {
        irq = timer_int_route(h, tn);
        h->pt[tn].source = PTSRC_ioapic;
    }
    ```
  - Quoted code (`xen/arch/x86/hvm/vpt.c:358-391`):
    ```c
    earliest_pt->irq_issued = 1;
    irq = earliest_pt->irq;
    level = earliest_pt->level;

    pt_vcpu_unlock(v);

    switch ( earliest_pt->source )
    {
    ...
    case PTSRC_isa:
        hvm_isa_irq_deassert(v->domain, irq);
        if ( platform_legacy_irq(irq) && vlapic_accept_pic_intr(v) &&
             v->domain->arch.hvm.vpic[irq >> 3].int_output )
            hvm_isa_irq_assert(v->domain, irq, NULL);
        else
        {
            pt_vector = hvm_isa_irq_assert(v->domain, irq, vioapic_get_vector);
    ```
  - Quoted code (`xen/arch/x86/hvm/irq.c:212, 216-218, 234, 238-240` and `xen/arch/x86/hvm/vpic.c:515-520, 533-538`):
    ```c
    /* irq.c */
    ASSERT(isa_irq < NR_ISA_IRQS);
    ...
    if ( !__test_and_set_bit(isa_irq, &hvm_irq->isa_irq.i) &&
         (hvm_irq->gsi_assert_count[gsi]++ == 0) )
        assert_irq(d, gsi, isa_irq);

    /* vpic.c */
    struct hvm_hw_vpic *vpic = &d->arch.hvm.vpic[!!(irq & 8)];
    uint8_t mask = 1 << (irq & 7);
    ASSERT(irq < NR_ISA_IRQS);
    ```
  - Consequences:
    - `shown`: On `CONFIG_DEBUG=y` Xen builds, hits `ASSERT(isa_irq < NR_ISA_IRQS)` in `hvm_isa_irq_deassert()` (`irq.c:234`), `hvm_isa_irq_assert()` (`irq.c:212`), and `ASSERT(irq < NR_ISA_IRQS)` in `vpic_irq_positive_edge()` / `vpic_irq_negative_edge()` (`vpic.c:519, 537`), crashing the host.
    - `shown`: On `CONFIG_DEBUG=n` release builds (Qubes default): `vpt.c:378` guards `vpic[irq >> 3]` with `platform_legacy_irq(irq)` (`irq < 16`), so `vpic[2]` is not indexed at `vpt.c:379`, and `vpic.c:515,533` uses `!!(irq & 8)` (in-bounds `0` or `1`). Furthermore, `hvm_irq->isa_irq.i` is a 64-bit `unsigned long i[1]` (`public/arch-x86/hvm/save.h:432`), so `__test_and_set_bit(20..23, &hvm_irq->isa_irq.i)` modifies unused bits 20..23 within that 64-bit word rather than corrupting adjacent fields, and `gsi = hvm_isa_irq_to_gsi(20..23) = 20..23 < 48`. Thus on release builds it causes guest-local IRQ state corruption (spurious bits 20..23 stuck in `hvm_irq->isa_irq.i`, permanent `gsi_assert_count[20..23]` skew, and spurious vPIC IRR bits `(20..23) & 7` = IRQs 4..7 on master PIC), rather than out-of-bounds kernel memory corruption.
    - `shown` (reverse direction `PTSRC_isa -> PTSRC_ioapic`): if `irq` was latched as `0` or `8` and `source` flips to `PTSRC_ioapic`, `pt_update_irq()` calls `hvm_ioapic_assert(d, 0 or 8, false)` instead of ISA delivery (guest-local misdelivery).
- **Preconditions under Qubes defaults**:
  - Any 2-vCPU HVM guest (`sys-net`, `sys-usb`, HVM standalones); HPET and vPIC/vIO-APIC enabled by default (`libxl_x86.c:11`, `libxl_create.c:359`).
  - Host crash requires `CONFIG_DEBUG=y` (not Qubes release `CONFIG_DEBUG=n`). On Qubes release builds, impact is confined to the attacking guest's own `hvm_irq`/`vpic` state.
- **Decisive observation for a lab test**:
  - Run a 2-vCPU HVM guest where vCPU 0 repeatedly triggers HPET timer 0 in IO-APIC mode (`irq=20`) while vCPU 1 toggles `HPET_CFG_LEGACY` and writes `HPET_Tn_CMP(0)`. On `CONFIG_DEBUG=y`, observe `Assertion 'isa_irq < 16' failed at arch/x86/hvm/irq.c:234`; on `CONFIG_DEBUG=n`, observe bits 20..23 set in `hvm_irq->isa_irq.i` (via `xl debug-keys` or HVM save `ISA_IRQ` record) and `gsi_assert_count[20]` incremented without matching deassert.
- **Duplicate search**:
  - Upstream `git log -L 280,317:xen/arch/x86/hvm/hpet.c` and `git log --oneline -n 5 -- xen/arch/x86/hvm/vpt.c` in `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed; commit `ad987b59ba` ("x86/vpt: Validate timer object with generation number") only latched `generation` before `pt_vcpu_unlock(v)` and did not latch `earliest_pt->source`.
  - `xsa-history.tsv`: `XSA-261` (`14c3f68a5736`) introduced `PTSRC_ioapic` and added `destroy_periodic_time(&h->pt[tn])` before switching `h->pt[tn].source`, intending to prevent changing `source` while the timer is active, but missed the unlocked read of `earliest_pt->source` at `vpt.c:364`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior finding for `earliest_pt->source` race.
- **Comparison with r43**:
  - Identical code in r43 (`hpet.c:280-293` byte-identical; `vpt.c:359-395` identical unlocked `switch ( earliest_pt->source )`).
- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/hpet.c:hpet_set_timer` and `grep -rn 'PTSRC_' xen/arch/x86/`: HPET (`hpet.c:287, 292`) is the **only** timer device in Xen that dynamically mutates `pt->source` after initialization (PIT, RTC, and vLAPIC keep fixed `PTSRC_isa` or `PTSRC_lapic`).
- **Optional features / parameters and Qubes defaults**:
  - HVM `virt_mode` (`XEN_X86_EMU_HPET`), `HVM_PARAM_HPET_ENABLED=1`, `vcpus >= 2`: all default for HVM qubes (`sys-net`, `sys-usb`) via `libxl_x86.c:11`, `libxl_create.c:359`, `qubesvm.py:261-263,903`.
  - `CONFIG_DEBUG`: `n` in Qubes `xen/.config` (so the `ASSERT` crash is debug-build-only; state corruption occurs in release builds).
- **Ratings**:
  - `defect: high` — Real data race in `pt_update_irq()` / `hpet_set_timer()` directly breaking the XSA-261 invariant (`PTSRC_isa` never paired with `irq >= NR_ISA_IRQS`).
  - `trigger under Qubes defaults: medium` — Easily reachable from default 2-vCPU HVM qubes (`sys-net`, `sys-usb`), but because Qubes builds Xen with `CONFIG_DEBUG=n` and `isa_irq.i` is 64-bit / `vpic` uses `!!(irq & 8)`, the release-build consequence is guest-local IRQ corruption rather than host crash or OOB memory corruption.

---

## LEAD X44-0034-03 | xen/arch/x86/hvm/hpet.c:313 | Enabling `HPET_CFG_LEGACY` together with `HPET_TN_LEVEL` deterministically hits `ASSERT_UNREACHABLE()` in `create_periodic_time()` from a single-vCPU HVM guest

- **Path from attacker to the line**:
  1. Single-vCPU HVM guest performs two HPET MMIO writes:
     - Write `HPET_Tn_CFG(0)` (`0xfed00100`) with `HPET_TN_LEVEL | HPET_TN_ENABLE` (`0x6`). `hpet_write()` (`hpet.c:456-460`) stores `HPET_TN_LEVEL` (allowed in the writable mask).
     - Write `HPET_CFG` (`0xfed00010`) with `HPET_CFG_ENABLE | HPET_CFG_LEGACY` (`0x3`).
  2. `hpet_write()` (`hpet.c:382-405`) sets `h->hpet.config = 0x3` and marks timer 0 in `start_timers` (`hpet.c:404`), then calls `hpet_set_timer(h, 0, guest_time)` (`hpet.c:559`).
  3. `hpet_set_timer()` (`hpet.c:281-288`) sees `timer_is_legacy(h, 0)` is true, sets `irq = 0` and `h->pt[0].source = PTSRC_isa`.
  4. `hpet_set_timer()` calls `create_periodic_time(vhpet_vcpu(h), &h->pt[0], diff_ns, 0, 0, hpet_timer_fired, (void *)0, true)` (`hpet.c:313-316`), passing `level = true` (`timer_level(h, 0)`) with `pt->source == PTSRC_isa`.
  5. `create_periodic_time()` (`xen/arch/x86/hvm/vpt.c:493-501`) evaluates `(pt->source == PTSRC_ioapic ? irq >= nr_gsis : level)` -> `true` and executes `ASSERT_UNREACHABLE(); return;`.
- **What the attacker controls and what goes wrong**:
  - Any single-vCPU HVM guest directly controls `HPET_CFG_LEGACY` in `HPET_CFG` and `HPET_TN_LEVEL` in `HPET_Tn_CFG(0)` or `HPET_Tn_CFG(1)`. Nothing in `hpet_write()` or `hpet_set_timer()` rejects, masks, or forces edge-triggered mode when both `timer_is_legacy(h, tn)` and `timer_level(h, tn)` are set.
  - Quoted code (`xen/arch/x86/hvm/hpet.c:281-316`):
    ```c
    if ( timer_is_legacy(h, tn) )
    {
        irq = (tn == 0) ? 0 : RTC_IRQ;
        h->pt[tn].source = PTSRC_isa;
    }
    ...
    create_periodic_time(vhpet_vcpu(h), &h->pt[tn], diff_ns, period_ns,
                         irq, timer_level(h, tn) ? hpet_timer_fired : NULL,
                         timer_level(h, tn) ? (void *)(unsigned long)tn : NULL,
                         timer_level(h, tn));
    ```
  - Quoted code (`xen/arch/x86/hvm/vpt.c:493-501`):
    ```c
    if ( !pt->source ||
         (irq >= NR_ISA_IRQS && pt->source == PTSRC_isa) ||
         (level && period) ||
         (pt->source == PTSRC_ioapic ? irq >= hvm_domain_irq(v->domain)->nr_gsis
                                     : level) )
    {
        ASSERT_UNREACHABLE();
        return;
    }
    ```
  - Consequences:
    - `shown`: On `CONFIG_DEBUG=y` Xen builds, deterministic single-vCPU host crash (`Assertion 'unreachable' failed at arch/x86/hvm/vpt.c:499`) triggered in two MMIO writes with no timing/race needed.
    - `shown`: On `CONFIG_DEBUG=n` release builds (Qubes default), `ASSERT_UNREACHABLE()` is a no-op and `create_periodic_time()` returns early, silently failing to start the guest's HPET timer (no host impact).
- **Preconditions under Qubes defaults**:
  - Any HVM guest (even 1 vCPU) reaches `vpt.c:499` under default Qubes HVM config (`HVM_PARAM_HPET_ENABLED=1`, `has_vhpet(d)=true`).
  - Host crash requires `CONFIG_DEBUG=y`; Qubes ships `CONFIG_DEBUG=n` (`xen/.config`).
- **Decisive observation for a lab test**:
  - From an unprivileged HVM guest, write `0x6` (`HPET_TN_LEVEL | HPET_TN_ENABLE`) to `0xfed00100` (`HPET_Tn_CFG(0)`) and `0x3` (`HPET_CFG_ENABLE | HPET_CFG_LEGACY`) to `0xfed00010` (`HPET_CFG`). On `CONFIG_DEBUG=y`, Xen immediately panics at `Assertion 'unreachable' failed at arch/x86/hvm/vpt.c:499` (backtrace through `hpet_set_timer` -> `hpet_write`).
- **Duplicate search**:
  - Upstream `git log -L 280,317:xen/arch/x86/hvm/hpet.c` in `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed since commit `be07023be1` ("x86/vhpet: add support for level triggered interrupts").
  - `xsa-history.tsv`: not covered by XSA-261.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior report of `HPET_CFG_LEGACY | HPET_TN_LEVEL` triggering `vpt.c:499`.
- **Comparison with r43**:
  - Identical code in r43 (`hpet.c:281-316` byte-identical; `vpt.c:494-501` identical).
- **Variants**:
  - Checked all other callers of `create_periodic_time()` via grep (`rtc.c:158`, `vlapic.c:761,1236,1250,1510`, `emul-i8254.c:132,139`): all other callers hardcode `level = false`. Only `hpet_set_timer()` passes a non-constant `level` argument (`timer_level(h, tn)`).
- **Optional features / parameters and Qubes defaults**:
  - HVM `virt_mode` (`XEN_X86_EMU_HPET`) and `HVM_PARAM_HPET_ENABLED=1`: default for HVM qubes (`libxl_x86.c:11`, `libxl_create.c:359`, `qubesvm.py:261-263`).
  - `CONFIG_DEBUG`: `n` in Qubes `xen/.config` (so host crash does not trigger on Qubes release builds).
- **Ratings**:
  - `defect: high` — Deterministic violation of `create_periodic_time()`'s `ASSERT_UNREACHABLE()` invariant from unprivileged guest MMIO writes.
  - `trigger under Qubes defaults: low` — Code path is unconditionally reached from default HVM qubes, but `CONFIG_DEBUG=n` in Qubes compiles `ASSERT_UNREACHABLE()` out, leaving only guest-self timer drop on release builds.

---

## LEAD X44-0034-04 | xen/arch/x86/hvm/hpet.c:431 | `HPET_STATUS` write deasserts current `timer_int_route(h, i)` instead of the asserted GSI, allowing arbitrary guest `gsi_assert_count[0..31]` underflow and leak

- **Path from attacker to the line**:
  1. HVM guest configures timer `i` (`0` or `1`) as level-triggered (`HPET_TN_LEVEL | HPET_TN_ENABLE`) with `HPET_TN_ROUTE = 20` (`GSI 20`) and lets it fire, incrementing `hvm_irq->gsi_assert_count[20]` (`0 -> 1`) and setting `h->hpet.isr` bit `i`.
  2. Before writing `HPET_STATUS`, the guest changes `HPET_TN_ROUTE` for timer `i`:
     - Either to another valid route (`21..23`) via `HPET_Tn_CFG(i)` (`hpet.c:456-462`), OR
     - After enabling `HPET_CFG_LEGACY` (`0x2`) in `HPET_CFG` (`hpet.c:382-383`), writes **any** 5-bit route `0..31` to `HPET_Tn_CFG(i)` (`hpet.c:456-462`): because commit `fb0e37df71` makes `timer_int_route_valid(h, i)` return true whenever `timer_is_legacy(h, i)` is true (`hpet.c:59-61`), `timer_sanitize_int_route()` (`hpet.c:329-330`) leaves the arbitrary `0..31` value untouched in `timers[i].config`!
     - Also, even without legacy mode, changing `HPET_Tn_CFG(i)` to disable the timer (`HPET_TN_ENABLE = 0`) with an invalid route causes `timer_sanitize_int_route()` (`hpet.c:332-334`) to clear `HPET_TN_ROUTE` to `0`.
  3. The guest writes `1 << i` to `HPET_STATUS` (`0xfed00020`).
  4. `hpet_write()` (`hpet.c:428-431`) clears `h->hpet.isr` bit `i` and calls `hvm_ioapic_deassert(v->domain, timer_int_route(h, i))`, decrementing `hvm_irq->gsi_assert_count[new_gsi]` (which can be **any GSI in `0..31`**, including GSIs used by passthrough PCI INTx devices or ISA IRQs) while leaving `hvm_irq->gsi_assert_count[20]` permanently leaked at `+1`.
- **What the attacker controls and what goes wrong**:
  - Guest controls both the asserted GSI (`20..23`) and the deasserted GSI (`0..31`) in `hvm_irq->gsi_assert_count[]`, and can repeat this arbitrarily many times to increment `gsi_assert_count[20..23]` and decrement `gsi_assert_count[0..31]` (`u8`, wrapping `0 -> 255`, or decrementing a live GSI to `0`).
  - Quoted code (`xen/arch/x86/hvm/hpet.c:428-435`):
    ```c
    active = __test_and_clear_bit(i, &h->hpet.isr);
    if ( active )
    {
        hvm_ioapic_deassert(v->domain, timer_int_route(h, i));
        if ( hpet_enabled(h) && timer_enabled(h, i) &&
             timer_level(h, i) && timer_is_periodic(h, i) )
            set_start_timer(i);
    }
    ```
  - Quoted code (`xen/arch/x86/hvm/irq.c:59-72`):
    ```c
    void hvm_ioapic_deassert(struct domain *d, unsigned int gsi)
    {
        struct hvm_irq *hvm_irq = hvm_domain_irq(d);

        if ( gsi >= hvm_irq->nr_gsis )
        {
            ASSERT_UNREACHABLE();
            return;
        }

        spin_lock(&d->arch.hvm.irq_lock);
        hvm_irq->gsi_assert_count[gsi]--;
        spin_unlock(&d->arch.hvm.irq_lock);
    }
    ```
  - Quoted code (`xen/arch/x86/hvm/hpet.c:59-61, 327-335`):
    ```c
    #define timer_int_route_valid(h, n) \
        (timer_is_legacy(h, n) || \
         ((1u << timer_int_route(h, n)) & timer_int_route_cap(h, n)))
    ...
    static void timer_sanitize_int_route(HPETState *h, unsigned int tn)
    {
        if ( timer_int_route_valid(h, tn) )
            return;

        timer_config(h, tn) &= ~HPET_TN_ROUTE;
        if ( !timer_enabled(h, tn) )
            return;
    ```
  - Consequences:
    - `shown`: `hvm_irq->gsi_assert_count[gsi]` (type `u8`, array size `nr_gsis == 48` for domU) is leaked on the originally asserted GSI (`20..23`) and underflowed (`0 -> 255`) or prematurely decremented on any guest-chosen GSI in `0..31` (since `HPET_TN_ROUTE` is 5 bits, `0..31 < 48`, it does not exceed `nr_gsis` for domU).
    - `shown`: On `hpet_reset()` (`hpet.c:773-780` via `hvm_s3_suspend`), `hpet_set()` zeroes `h->hpet.isr` without deasserting any pending level-triggered HPET GSIs, also leaking `gsi_assert_count[20..23]`.
    - `inferred`: Impact is confined to the attacking HVM domain's own virtual interrupt controller state (stuck level IRQs or suppressed/corrupted virtual GSI counts inside the guest); no cross-domain or host memory corruption or crash was established (because `31 < NR_HVM_DOMU_IRQS (48)`).
- **Preconditions under Qubes defaults**:
  - Any HVM guest (single vCPU, default HPET enabled). No host/cross-domain security boundary break identified; functional/integrity defect in virtual interrupt accounting.
- **Decisive observation for a lab test**:
  - From an HVM guest, trigger level-triggered HPET timer 0 on GSI 20, write `HPET_CFG` with `HPET_CFG_LEGACY` (or disable timer 0 with route 0 / change route to 21), then write `1` to `HPET_STATUS`. Dump guest IRQ state (`xl debug-keys` or HVM context / subsequent level IRQ test on GSI 20 and GSI 0/21) and observe `gsi_assert_count[20] == 1` (leaked) and `gsi_assert_count[target] == 255` (underflowed `u8`).
- **Duplicate search**:
  - Upstream `git log -L 417,438:xen/arch/x86/hvm/hpet.c` in `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed; `fb0e37df71` (Nov 2025) relaxed `timer_int_route_valid()` in legacy mode without tracking which GSI was asserted when `h->hpet.isr` bit `i` was set.
  - `xsa-history.tsv`: not covered by XSA-261.
  - Tracker grep (`/srv/qubes-lab/tracker`): `EXP-U4-xen-e2e` addressed `gsi_assert_count` leaks from the `hpet_timer_fired` race, not the `HPET_TN_ROUTE`/`HPET_CFG_LEGACY` change before `HPET_STATUS` write.
- **Comparison with r43**:
  - Identical code in r43 (`hpet.c:417-436` and `hpet.c:59-61,327-343` are byte-identical).
- **Variants**:
  - `xenidx.py query --tree r44 "level triggered ioapic interrupt assert and deassert gsi_assert_count"`: checked `hvm_ioapic_assert`, `hvm_ioapic_deassert`, `hvm_gsi_assert`, `hvm_gsi_deassert`, `__hvm_pci_intx_assert/deassert`, `hvm_isa_irq_assert/deassert` (`irq.c`). `hpet.c:431` is the **only** caller of `hvm_ioapic_deassert()` in the entire Xen tree.
- **Optional features / parameters and Qubes defaults**:
  - HVM `virt_mode` and `HVM_PARAM_HPET_ENABLED=1`: default for HVM qubes (`libxl_x86.c:11`, `libxl_create.c:359`).
- **Ratings**:
  - `defect: medium` — Clear virtual GSI reference-count leak/underflow in `hpet_write()`, though bounded to `gsi <= 31 < 48` (no out-of-bounds access in domU).
  - `trigger under Qubes defaults: low` — Trivially triggerable from any HVM qube, but impact is guest-self IRQ accounting corruption with no host crash or cross-domain impact.

---

## LEAD X44-0034-05 | xen/arch/x86/hvm/hpet.c:220 | 2-vCPU race between `pt_irq_fired()` and `HPET_Tn_CMP` write hits `ASSERT_UNREACHABLE()` in `hpet_timer_fired()` (DUPLICATE of prior audit `EXP-U4-03` / xen-devel RFC `msg00936`)

- **Path from attacker to the line**:
  1. vCPU A enters `pt_update_irq()` (`xen/arch/x86/hvm/vpt.c:393-424`) or `pt_intr_post()` (`vpt.c:447-474`) for a fired level-triggered HPET timer (`PTSRC_ioapic`, `level == true`), calls `pt_irq_fired()` under `pt_vcpu_lock(v)`, releases `pt_vcpu_lock(v)` (`vpt.c:419` / `470`), and is about to invoke `cb(v, cb_priv)` (`hpet_timer_fired()` at `hpet.c:213`).
  2. Before `hpet_timer_fired()` acquires `write_lock(&h->lock)` (`hpet.c:218`), vCPU B writes `HPET_Tn_CMP(tn)` (`hpet_write()` -> `hpet_set_timer()` at `hpet.c:246-248`), observes `test_bit(tn, &h->hpet.isr) == 0`, and re-arms the same level-triggered timer with `delta = 0`.
  3. The first `hpet_timer_fired()` sets `h->hpet.isr` bit `tn` to `1`. When the re-armed timer immediately fires, its `hpet_timer_fired()` call executes `__test_and_set_bit(tn, &h->hpet.isr)` which returns `1` and hits `ASSERT_UNREACHABLE()` (`hpet.c:220`).
- **What the attacker controls and what goes wrong**:
  - Quoted code (`xen/arch/x86/hvm/hpet.c:213-222`):
    ```c
    static void cf_check hpet_timer_fired(struct vcpu *v, void *data)
    {
        unsigned int tn = (unsigned long)data;
        HPETState *h = vcpu_vhpet(v);

        write_lock(&h->lock);
        if ( __test_and_set_bit(tn, &h->hpet.isr) )
            ASSERT_UNREACHABLE();
        write_unlock(&h->lock);
    }
    ```
  - Consequences:
    - `shown`: On `CONFIG_DEBUG=y` Xen builds, hits `ASSERT_UNREACHABLE()` and panics the host (verified live in earlier lane `EXP-U4-xen-e2e`).
    - `shown`: On `CONFIG_DEBUG=n` release builds (Qubes default), `ASSERT_UNREACHABLE()` compiles out, leaving `hvm_irq->gsi_assert_count[irq]` incremented twice for one `isr` bit (guest-local GSI count leak).
- **Preconditions under Qubes defaults**:
  - Default 2-vCPU HVM qube reaches the race, but Qubes ships `CONFIG_DEBUG=n` (`xen/.config`), so host crash does not occur under Qubes defaults.
- **Decisive observation for a lab test**:
  - Already verified live in `EXP-U4-xen-e2e`: 3-vCPU HVM guest racing `HPET_Tn_CMP` writes against level-triggered HPET delivery panics `CONFIG_DEBUG=y` Xen at `Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:220`.
- **Duplicate search**:
  - **DUPLICATE**: Previously reported and verified in tracker `proofs/xenproject__xen__hpet-isr-race/README.md` (`EXP-U4-03` / `EXP-U4-xen-e2e`), sent to `xen-devel` on 2026-12-13 (`[RFC PATCH] x86/vhpet: handle concurrent re-arming of level-triggered timers`, `2026-12/msg00936`).
  - Upstream `git log -L 213,222:xen/arch/x86/hvm/hpet.c` in `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): still unmerged upstream.
- **Comparison with r43**:
  - Identical code in r43 (`hpet.c:213-222`).
- **Variants**:
  - `xenidx.py similar r44:xen/arch/x86/hvm/hpet.c:hpet_timer_fired`: checked `rtc_pf_callback`, `vlapic_pt_cb`, `vlapic_tdt_pt_cb`, `pit_time_fired`; none has an equivalent `ASSERT_UNREACHABLE()` on double-fire.
- **Optional features / parameters and Qubes defaults**:
  - HVM `virt_mode`, `HVM_PARAM_HPET_ENABLED=1`, `vcpus >= 2`: default for HVM qubes (`libxl_x86.c:11`, `libxl_create.c:359`, `qubesvm.py:261-263,903`).
  - `CONFIG_DEBUG`: `n` in Qubes `xen/.config`.
- **Ratings**:
  - `defect: high` — Confirmed race condition crashing `CONFIG_DEBUG=y` Xen builds and leaking `gsi_assert_count` on release builds (duplicate of `EXP-U4-03`).
  - `trigger under Qubes defaults: low` — Release `CONFIG_DEBUG=n` in Qubes compiles out `ASSERT_UNREACHABLE()`, limiting release impact to guest-local `gsi_assert_count` leak.

---

## LEAD X44-0034-06 | xen/arch/x86/hvm/hpet.c:425 | Missing `array_index_nospec()` on guest-controlled bit index `i` in `hpet_write()` `HPET_STATUS` handler

- **Path from attacker to the line**:
  1. HVM guest executes an MMIO write to `HPET_STATUS` (`0xfed00020`, `length = 1..8`, arbitrary 64-bit `val`).
  2. `hvm_mmio_write()` -> `hpet_write()` (`xen/arch/x86/hvm/hpet.c:345`).
  3. Under `case HPET_STATUS:` (`hpet.c:417-436`), `new_val = val << ((addr & 7) * 8)` (`hpet.c:419`), then `i = ffsl(new_val) - 1` (`hpet.c:424`), giving a guest-controlled integer `i` in `0..63`.
  4. `if ( i >= HPET_TIMER_NUM ) break;` (`hpet.c:425-426`) is a conditional branch without `array_index_nospec()` or `evaluate_nospec()`.
  5. Under branch misprediction (Spectre v1), execution continues past line 426 with `i` in `3..63` into `__test_and_clear_bit(i, &h->hpet.isr)` (`hpet.c:428`) and, if speculative `active` is true (e.g. trained taken), into `timer_int_route(h, i)` (`hpet.c:431`), `timer_enabled(h, i)`, `timer_level(h, i)`, and `timer_is_periodic(h, i)` (`hpet.c:432-433`), which all read `h->hpet.timers[i].config` (stride 24 bytes, up to `+1512` bytes past `timers[0]`) and pass a 5-bit value extracted from that speculative read as the array index `gsi` into `hvm_irq->gsi_assert_count[gsi]` (`irq.c:70`).
- **What the attacker controls and what goes wrong**:
  - Guest directly controls `i` (`0..63`) via the lowest set bit of `val << ((addr & 7) * 8)` in an MMIO write to `0xfed00020..0xfed00027`.
  - Quoted code (`xen/arch/x86/hvm/hpet.c:417-436`):
    ```c
    case HPET_STATUS:
        /* Write 1 to clear. Therefore don't use new_val directly here. */
        new_val = val << ((addr & 7) * 8);
        while ( new_val )
        {
            bool active;

            i = ffsl(new_val) - 1;
            if ( i >= HPET_TIMER_NUM )
                break;
            __clear_bit(i, &new_val);
            active = __test_and_clear_bit(i, &h->hpet.isr);
            if ( active )
            {
                hvm_ioapic_deassert(v->domain, timer_int_route(h, i));
                if ( hpet_enabled(h) && timer_enabled(h, i) &&
                     timer_level(h, i) && timer_is_periodic(h, i) )
                    set_start_timer(i);
            }
        }
        break;
    ```
  - By contrast, commit `73e1fb1aec` ("x86/hvm/hpet: block speculative out-of-bound accesses") wrapped every other guest-controlled `h->hpet.timers[]` index in `hpet.c` (`hpet_read64` lines 121, 126, 132; `hpet_write` lines 454, 496, 539) with `array_index_nospec()` / `array_access_nospec()`, but `case HPET_STATUS:` was added later in commit `be07023be1` without `array_index_nospec()`.
  - Consequences:
    - `shown`: Missing Spectre-v1 array index hardening (`CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in Qubes `xen/.config`) on a guest-controlled index `i` (`0..63`) into `h->hpet.timers[3]` (`sizeof(struct pl_time)` / adjacent Xen heap memory within `+1512` bytes of `h->hpet.timers[0]`).
    - `inferred`: Under Spectre-v1 branch misprediction of `if ( i >= HPET_TIMER_NUM )` and `if ( active )` (where `__test_and_clear_bit(i, &h->hpet.isr)` checks bit `i` of `uint64_t isr`, which is always 0 for `i >= 3` architecturally unless also mispredicted), `timer_int_route(h, i)` reads 5 bits from `((uint64_t *)((char *)&h->hpet.timers[0].config + 24 * i))` and uses them to index `hvm_irq->gsi_assert_count[gsi]`, forming a speculative disclosure gadget (though gated behind two branches and `spin_lock(&d->arch.hvm.irq_lock)` inside `hvm_ioapic_deassert`, which includes a speculation barrier in `CONFIG_SPECULATIVE_HARDEN_LOCK=y`, leaving only the `h->hpet.timers[i].config` load and `hpet_write`'s own `timer_enabled`/`timer_level` loads before the lock barrier).
- **Preconditions under Qubes defaults**:
  - Any HVM guest (`sys-net`, `sys-usb`, HVM standalones); `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_LOCK=y` are both enabled in Qubes `xen/.config`.
  - Practical exploitability is heavily constrained because (a) `h->hpet.isr` bits `3..63` are 0 so `if ( active )` must also mispredict, and (b) `spin_lock(&d->arch.hvm.irq_lock)` in `hvm_ioapic_deassert()` issues an `lfence` via `CONFIG_SPECULATIVE_HARDEN_LOCK=y` before indexing `gsi_assert_count[gsi]`.
- **Decisive observation for a lab test**:
  - Inspect disassembled `hpet_write` in `xen-syms` for `case HPET_STATUS:` to verify absence of the `sbb` / `and` mask (`array_index_nospec`) between `bsf`/`tzcnt` (`ffsl`), `cmp $3`, and the load of `h->hpet.timers[i].config`.
- **Duplicate search**:
  - Upstream `git log -L 417,438:xen/arch/x86/hvm/hpet.c` in `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`): unfixed; `73e1fb1aec` hardened the other 6 `h->hpet.timers[]` sites before `be07023be1` added `HPET_STATUS`.
  - `xsa-history.tsv`: not covered by XSA-261.
  - Tracker grep (`/srv/qubes-lab/tracker`): no prior report for missing `array_index_nospec` in `HPET_STATUS`.
- **Comparison with r43**:
  - Identical code in r43 (`hpet.c:417-436` byte-identical).
- **Variants**:
  - `xenidx.py query --tree r44 "guest write bitmask find first set bit ffsl indexing device timer or irq array"` and `grep -rn 'ffsl\|__ffs\|ffs(' xen/arch/x86/hvm/`: checked all other `ffsl`/`ffs` sites in `xen/arch/x86/hvm/` (`hpet.c:341,550,557`, `dom0_build.c:143`); none of those uses a guest-controlled bitmask directly.
- **Optional features / parameters and Qubes defaults**:
  - HVM `virt_mode` (`XEN_X86_EMU_HPET`) and `HVM_PARAM_HPET_ENABLED=1`: default for HVM qubes (`libxl_x86.c:11`, `libxl_create.c:359`).
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`, `CONFIG_SPECULATIVE_HARDEN_LOCK=y`: both `y` in Qubes `xen/.config`.
- **Ratings**:
  - `defect: medium` — Inconsistent Spectre-v1 hardening: all other 6 guest-indexed `h->hpet.timers[]` accesses in `hpet.c` use `array_index_nospec()`, while `HPET_STATUS` omits it.
  - `trigger under Qubes defaults: low` — Reachable from default HVM qubes, but speculative exploitation is heavily mitigated by `active == 0` for `i >= 3` and `CONFIG_SPECULATIVE_HARDEN_LOCK=y` inside `hvm_ioapic_deassert()`.
