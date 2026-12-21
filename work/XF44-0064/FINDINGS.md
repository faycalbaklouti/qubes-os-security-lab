# Findings — X44-0064

Chunk: `X44-0064` (`r44`, `xen/arch/x86/hvm/vpic.c:1-576`, `xen/arch/x86/hvm/vpt.c:1-673`).

---

## LEAD X44-0064-01 | xen/arch/x86/hvm/vpic.c:337 | Unlocked vpic->poll bitfield write races with vpic_ioport_write and hits BUG_ON(irq < 0)

- **Path from attacker to the line:**
  - Entry point: 1-byte `IN` instruction by an HVM guest vCPU on I/O port `0x20`, `0x21`, `0xa0`, or `0xa1` (concurrent with 1-byte `OUT` by another vCPU of the same HVM guest on port `0x20`/`0xa0`).
  - `hvm_io_intercept()` (`xen/arch/x86/hvm/intercept.c:239`) -> `hvm_process_io_intercept()` (`intercept.c:109`) -> `hvm_portio_read()` (`intercept.c:77`) -> `vpic_intercept_pic_io()` (`xen/arch/x86/hvm/vpic.c:347,364`) -> `vpic_ioport_read()` (`xen/arch/x86/hvm/vpic.c:333,335-338`) -> `vpic_intack()` (`xen/arch/x86/hvm/vpic.c:158,167-168`).
  - Concurrent writer path: `hvm_portio_write()` (`intercept.c:92`) -> `vpic_intercept_pic_io()` (`vpic.c:362`) -> `vpic_ioport_write()` (`vpic.c:185,236-245,325`) -> `vpic_update_int_output()` (`vpic.c:94,109`).

- **What the attacker controls and what goes wrong:**
  - The guest controls both PIC I/O port streams on two vCPUs (`irr`/`imr`/`isr` via PIC commands and IRQs, `poll` via OCW3 bit 2, `special_mask_mode` via OCW3 bits 6:5, and `special_fully_nested_mode` via ICW4 bit 4).
  - In `xen/include/public/arch-x86/hvm/save.h:315-333`, seven 1-bit bitfields share byte 5 of `struct hvm_hw_vpic`:
    ```c
    uint8_t readsel_isr:1;
    uint8_t poll:1;
    uint8_t auto_eoi:1;
    uint8_t rotate_on_auto_eoi:1;
    uint8_t special_fully_nested_mode:1;
    uint8_t special_mask_mode:1;
    uint8_t is_master:1;
    ```
  - `vpic_ioport_read()` (`xen/arch/x86/hvm/vpic.c:333-345`) checks and clears `vpic->poll` without holding `vpic_lock(vpic)` (`d->arch.hvm.irq_lock`):
    ```c
    static uint32_t vpic_ioport_read(struct hvm_hw_vpic *vpic, uint32_t addr)
    {
        if ( vpic->poll )
        {
            vpic->poll = 0;
            return vpic_intack(vpic);
        }
    ```
  - Clearing `vpic->poll = 0` performs a non-atomic read-modify-write on byte 5 while another vCPU inside `vpic_ioport_write()` holds `vpic_lock(vpic)`, sets `vpic->special_mask_mode = 1` (`vpic.c:244`) or `vpic->special_fully_nested_mode = 1` (`vpic.c:317`), and runs `vpic_update_int_output(vpic)` (`vpic.c:325`) which sets `vpic->int_output = 1` based on that new mode.
  - Consequences:
    - `shown`: When the unlocked RMW store of `vpic->poll = 0` commits after `vpic_ioport_write()`, it restores the stale value `special_mask_mode = 0` (or `special_fully_nested_mode = 0`) while `vpic->int_output` remains `1`. The immediately following `vpic_intack(vpic)` (`vpic.c:338` -> `vpic.c:164-168`) sees `vpic->int_output == 1`, recomputes `irq = vpic_get_highest_priority_irq(vpic)` as `-1` (because an in-service higher-priority masked IRQ now blocks the lower-priority pending IRQ), and executes `BUG_ON(irq < 0);` (`vpic.c:168`), crashing the entire Xen host in release builds.
    - `shown`: Two vCPUs can also both observe `vpic->poll == 1` concurrently and both invoke `vpic_intack(vpic)`.

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with at least 2 vCPUs (e.g. `sys-net`, `sys-usb`, standalone HVM; PVH qubes have `has_vpic(d) == false` and cannot reach `vpic.c`).
  - Config: `CONFIG_HVM=y`; `BUG_ON()` is compiled into Qubes release builds (`# CONFIG_DEBUG is not set`).
  - XSM: none required (direct HVM guest I/O port intercept).
  - Could not establish: exact race hit rate on bare-metal Xen 4.22 without running a live test (the race window is a single RMW instruction pair on byte 5).

- **Decisive observation for a lab test:**
  - On a stock Qubes release Xen build, running concurrent PIC OCW3 poll-enable + port reads on one vCPU and OCW3 `special_mask_mode` toggles on a second vCPU (with a higher-priority IRQ in `isr`+`imr` and a lower-priority IRQ pending in `irr`) panics Xen at `BUG_ON(irq < 0)` in `vpic_intack()` (`arch/x86/hvm/vpic.c:168`). After taking `vpic_lock(vpic)` around the `vpic->poll` check/clear in `vpic_ioport_read()`, the panic no longer occurs.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 334,346:xen/arch/x86/hvm/vpic.c` shows the function is unchanged since commits `00a70f44a6` and `7a04b0ca7e`; **still unfixed upstream**.
  - `xsa-history.tsv`: lists only `XSA-121` (`c9e57594e1ba`) for `vpic.c` (unrelated wrong-sized I/O read initialization).
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of existing tracker finding** — already recorded in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md` (patch `0001`), `work/H3-xen-boundary/kits/01-vpic-poll-lock/`, `work/XK-e2e2/kits/01-vpic-poll-lock/`, and `work/XEN-KITS-PUBLIC/VERDICTS.md`.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpic.c:339-351`) has the exact same unlocked `vpic_ioport_read()` and `BUG_ON(irq < 0)` in `vpic_intack()`.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpic.c:vpic_ioport_read -k 10`: checked `vioapic_read` (`vioapic.c:137`), `vioapic_read_indirect` (`vioapic.c:90`), `vpic_intercept_pic_io` (`vpic.c:347`), `vpic_intercept_elcr_io` (`vpic.c:369`), `pit_ioport_read` (`emul-i8254.c:336`), `vpci_portio_read` (`io.c:289`). `pit_ioport_read` takes `spin_lock(&pit->lock)` (`emul-i8254.c:344`) before clearing `status_latched`/`count_latched`; `vioapic_read` is read-only; `vpic_intercept_elcr_io` writes standalone `uint8_t elcr` without bitfield neighbors or `int_output` coupling.
  - `xenidx.py query --tree r44 "unlocked write to bitfield during emulated device port read" -k 8`: returned `guest_io_read`, `vpci_portio_read`, `ioport_access_check`, `hvmemul_read_io`, `pit_ioport_read`; none performs an unlocked bitfield RMW on read.

- **Optional features/modes/parameters:**
  - `vcpus >= 2`: Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`: `default=default_with_template("vcpus", 2, active=False)`); guest cannot change it.
  - `has_vpic(d)` (`XEN_X86_EMU_PIC`): enabled for all HVM domains (`tools/libs/light/libxl_x86.c:11`: `XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`); disabled for PVH (`libxl_x86.c:16`: `XEN_X86_EMU_LAPIC`); guest cannot change it.

- **Ratings:**
  - `defect: high` — Unlocked RMW write to a bitfield sharing a byte with lock-protected mode bits directly violates the `BUG_ON(irq < 0)` invariant in `vpic_intack()`.
  - `trigger under Qubes defaults: high` — Reachable by any default 2-vCPU HVM qube (`sys-net`, `sys-usb`, standalone HVMs) with standard PIC port I/O; already verified on Xen builds in tracker work (`XEN-KITS-PUBLIC`).

---

## LEAD X44-0064-02 | xen/arch/x86/hvm/vpic.c:491 | Lockless vpic_reset during hvm_s3_suspend races with IRQ assertions, corrupting d->arch.hvm.irq or hitting BUG_ON(irq < 0)

- **Path from attacker to the line:**
  - Entry point (reset side): compromised PV stub domain invokes hypercall `HYPERVISOR_hvm_op(HVMOP_set_param)` with `index = HVM_PARAM_ACPI_S_STATE`, `value = 3` (and `value = 0` to resume and repeat).
  - `do_hvm_op()` (`xen/arch/x86/hvm/hvm.c:5099`) -> `hvmop_set_param()` (`hvm.c:4386,4405`) -> `hvm_set_param()` (`hvm.c:4211,4273-4276`) -> `hvm_allow_set_param()` (`hvm.c:4130,4137,4177-4182`, passes `xsm_hvm_param(XSM_TARGET, d, ...)` via `XSM_DM_PRIV` because `stubdom->target == d` and `d != current->domain`) -> `hvm_s3_suspend()` (`hvm.c:4040,4064`) -> `vpic_reset()` (`xen/arch/x86/hvm/vpic.c:482,490-497`).
  - Concurrent IRQ assertion side (not blocked by `domain_pause(d)` or `domain_lock(d)`, runs on another pCPU while holding `d->arch.hvm.irq_lock`):
    - Xen `pmtimer` softirq (`pmt_timer_callback` -> `pmt_update_sci` -> `hvm_isa_irq_assert(d, SCI_IRQ=9, NULL)` at `pmtimer.c:54`, since `pmtimer_reset()` is at `hvm.c:4068` after `vpic_reset()` and does not even stop `vpmt.timer`);
    - Xen `rtc` softirq (`rtc_alarm_cb`/`rtc_update_timer2` -> `rtc_update_irq` -> `hvm_isa_irq_assert(d, RTC_IRQ=8, NULL)` at `rtc.c:78`, since `rtc_reset()` is at `hvm.c:4067` after `vpic_reset()` and does not stop `alarm_timer`/`update_timer2`);
    - Passthrough PCI device IRQ (`hvm_dirq_assist` softirq -> `hvm_pci_intx_assert()` at `drivers/passthrough/x86/hvm.c:867` -> `assert_irq()` -> `vpic_irq_positive_edge()` at `irq.c:77`);
    - Event channel notification to `d` when `callback_via_type` is GSI `< 16` or PCI INTx (`hvm_assert_evtchn_irq()` -> `hvm_set_callback_irq_level()` -> `vpic_irq_positive_edge()` at `irq.c:270`).

- **What the attacker controls and what goes wrong:**
  - The stub domain controls when `hvm_s3_suspend(d)` and `hvm_s3_resume(d)` run, and can cycle S3 suspend/resume repeatedly while asynchronous IRQ assertions (`rtc`/`pmtimer` softirqs, passthrough `dpci` IRQs on `sys-net`/`sys-usb`, or interdomain event channels) run on other pCPUs.
  - `hvm_s3_suspend()` (`xen/arch/x86/hvm/hvm.c:4044-4069`) takes `domain_pause(d)` and `domain_lock(d)` — **not** `d->arch.hvm.irq_lock` — and calls `vpic_reset(d)` before resetting the timer devices:
    ```c
    void vpic_reset(struct domain *d)
    {
        struct hvm_hw_vpic *vpic;

        if ( !has_vpic(d) )
            return;

        /* Master PIC. */
        vpic = &d->arch.hvm.vpic[0];
        memset(vpic, 0, sizeof(*vpic));
        vpic->is_master = 1;
        vpic->elcr      = 1 << 2;

        /* Slave PIC. */
        vpic++;
        memset(vpic, 0, sizeof(*vpic));
    }
    ```
  - Testing the exact `vpic_reset()` code under `gcc -O2` emits:
    ```asm
    movl    $1088, %eax
    movq    $0, (%rdi)       ; zeroes vpic[0] including vpic[0].is_master = 0
    movq    $0, 8(%rdi)      ; zeroes vpic[1] BEFORE restoring vpic[0].is_master
    movw    %ax, 5(%rdi)     ; restores vpic[0].is_master = 1, elcr = 4
    ```
  - Meanwhile, `struct hvm_domain` (`xen/arch/x86/include/asm/hvm/domain.h:70-72`) places `d->arch.hvm.irq` immediately before `vpic[0]`:
    ```c
    spinlock_t             irq_lock;
    struct hvm_irq        *irq;
    struct hvm_hw_vpic     vpic[2]; /* 0=master; 1=slave */
    ```
  - And `vpic_update_int_output()` (`vpic.c:113-136`) branches on `vpic->is_master` and decrements `vpic` when `!vpic->is_master`:
    ```c
        if ( vpic->is_master )
        {
            ...
        }
        else
        {
            /* Assert slave line in master PIC. */
            (--vpic)->irr |= 1 << 2;
            vpic_update_int_output(vpic);
        }
    ```
  - Consequences:
    - `shown`: If a concurrent `vpic_irq_positive_edge()` (either master IRQ or slave IRQ cascading into `vpic[0]`) enters `vpic_update_int_output(&d->arch.hvm.vpic[0])` during the window where `vpic[0].is_master == 0`, `vpic->is_master` is false, so `(--vpic)->irr |= 1 << 2` writes out of bounds into `&d->arch.hvm.vpic[-1]` — i.e., `d->arch.hvm.irq`, setting bit 2 of the `struct hvm_irq *` xenheap pointer. The recursive `vpic_update_int_output(&vpic[-1])` sees byte 7 of the canonical x86-64 pointer (`0xff`) in `int_output` (`0xff != 0 && 0xff != 1`), overwrites byte 7 of `d->arch.hvm.irq` with `0x00` (`vpic.c:109`), sees bit 6 of byte 5 (`0x83`) is `0` (`!is_master`), and executes `(--vpic)->irr &= ~(1 << 2)` into `d->arch.hvm.irq_lock`, walking backwards through `struct hvm_domain` (`irq_lock`, `io_handler_count`, `io_handler`, `pl_time`, ...) and corrupting hypervisor pointers/locks until a slot terminates recursion. The next dereference of `d->arch.hvm.irq` faults in Ring -1 (`#GP` on non-canonical `0x00ff83...` pointer), crashing the host (or corrupting `struct hvm_domain`).
    - `shown`: Even if `is_master` is never observed as `0`, zeroing `vpic[1]` after `vpic_update_int_output(&vpic[1])` sets `vpic[0].irr |= (1 << 2)` and `vpic[0].int_output = 1` leaves master cascade IRQ 2 pending with an all-zero slave PIC; after `hvm_s3_resume()`, `vpic_intack(&vpic[0])` hits `BUG_ON(irq < 0)` at `vpic.c:175` (host crash). Similarly, zeroing `vpic[0]` between `vpic_get_highest_priority_irq(&vpic[0])` and `vpic[0].int_output = 1` leaves `int_output == 1` with `irr == 0`, hitting `BUG_ON(irq < 0)` at `vpic.c:168` (host crash).
    - `inferred`: Because `d->arch.hvm.irq` bit 2 is corrupted and `struct hvm_domain` fields preceding `vpic[0]` are mutated before crashing, if recursion stops before corrupting byte 7 (unlikely for canonical `0xffff...` pointers, which always have byte 7 = `0xff`), `d->arch.hvm.irq` could remain a misaligned canonical pointer (`+4` bytes) causing type-confused reads/writes in `struct hvm_irq`.

- **Preconditions under Qubes defaults:**
  - Domain type: a compromised PV Linux stub domain controlling an HVM qube (`sys-net`, `sys-usb`, standalone HVM). Works even with a single-vCPU stub domain (`dm_config->b_info.max_vcpus = 1` at `libxl_dm.c:2082`) because `rtc`/`pmtimer` softirqs, passthrough `hvm_dirq_assist` softirqs, and interdomain event channel callbacks run independently on other pCPUs.
  - Config: `CONFIG_HVM=y`, `has_vpic(d) == true`, `XSM` off (`dummy.h` grants `XSM_DM_PRIV` to `src->target == target`).
  - Could not establish: exact gcc 14.3.1 instruction sequence inside the Fedora 41 Qubes `xen-syms` binary (we tested GCC 13.3 `-O2` locally, which confirmed the separate `movq $0` + reordered `movw` stores; the `BUG_ON(irq < 0)` consequence holds regardless of store fusion).

- **Decisive observation for a lab test:**
  - Repeatedly invoking `HVMOP_set_param(target, HVM_PARAM_ACPI_S_STATE, 3)` and `0` from a stub domain while the target HVM qube receives periodic RTC/PMTIMER/dpci/evtchn ISA IRQs triggers either a Ring -1 `#GP` / page fault on corrupted `d->arch.hvm.irq` (or `struct hvm_domain` corruption) or `BUG_ON(irq < 0)` at `vpic.c:168` or `vpic.c:175` after resume. Taking `spin_lock(&d->arch.hvm.irq_lock)` across `vpic_reset()` (and resetting timer sources before PIC/IOAPIC) eliminates both failures.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 483,499:xen/arch/x86/hvm/vpic.c` shows `vpic_reset()` has not changed in locking since `509529e991` (virtual S3); **still unfixed upstream**.
  - `xsa-history.tsv`: no XSA covers `vpic_reset()`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **0 hits** for `vpic_reset`; **novel finding**.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpic.c:488-504`) has identical lockless `vpic_reset()` code.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpic.c:vpic_reset -k 10`: checked `vioapic_reset` (`vioapic.c:636-671`), `vlapic_reset` (`vlapic.c:1466`), `vpic_load` (`vpic.c:457`). **Sibling variant found outside this chunk**: `vioapic_reset()` (`vioapic.c:636-671`), called immediately after `vpic_reset()` in `hvm_s3_suspend()` (`hvm.c:4065`) without `d->arch.hvm.irq_lock`, executes `memset(vioapic, 0, offsetof(typeof(*vioapic), redirtbl))` (`vioapic.c:652`), zeroing `vioapic->domain = NULL` and `vioapic->nr_pins = 0` across a 48-iteration `redirtbl` loop before restoring `vioapic->domain = d` at line 669; a concurrent `vioapic_irq_positive_edge()` -> `vioapic_deliver()` -> `vioapic_domain(vioapic)` can dereference `NULL`.
  - `xenidx.py query --tree r44 "reset emulated interrupt controller or timer state without acquiring irq_lock" -k 8`: checked `pit_reset` (`emul-i8254.c:607`, takes `pit->lock`), `rtc_reset` (`rtc.c:810`, does not stop `alarm_timer`/`update_timer2` and runs without `s->lock`), `pmtimer_reset` (`pmtimer.c:373`, does not stop `vpmt.timer` and runs without `s->lock`), `hpet_reset` (`hpet.c:773`, `hpet_deinit` takes `h->lock`, but `hpet_set` runs unlocked).

- **Optional features/modes/parameters:**
  - Linux stub domain (`device_model_stubdomain`): enabled by default for all HVM qubes in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196-197`, `linux-stubdom` defaults `True`); `dm_restrict` defaults `false` (`libxl_create.c:262`). Guest cannot change it.
  - `HVM_PARAM_ACPI_S_STATE`: always handled in `hvm_set_param()` (`hvm.c:4273`) for HVM domains regardless of `acpi_s3` ACPI table flag; `acpi_s3` also defaults `true` in `libxl_create.c:323`.
  - `has_vpic(d)`: enabled by default for all HVM domains (`libxl_x86.c:11`).

- **Ratings:**
  - `defect: high` — Unsynchronized `memset` of `vpic[0..1]` during S3 suspend transiently clears `is_master` (triggering out-of-bounds `(--vpic)` write into `d->arch.hvm.irq` and `struct hvm_domain`) and desynchronizes master/slave state (`BUG_ON(irq < 0)`).
  - `trigger under Qubes defaults: medium` — Requires a compromised HVM stub domain (part of the threat model for every HVM qube such as `sys-net` and `sys-usb`) and hitting the narrow `vpic_reset` race window across repeated S3 suspend/resume cycles while asynchronous IRQs fire.

---

## LEAD X44-0064-03 | xen/arch/x86/hvm/vpt.c:80 | pt_irq_vector reads vpic[2].irq_base out of bounds (d->arch.hvm.vioapic byte 3) for PTSRC_ioapic HPET timers on PIC ack

- **Path from attacker to the line:**
  - Entry point: single-vCPU HVM guest programs HPET timer 0..2 in non-legacy (`HPET_CFG_LEGACY=0`), edge-triggered (`HPET_TN_LEVEL=0`) mode routed to IO-APIC GSI 20, 21, 22, or 23 (`hpet_write` -> `hpet_set_timer` at `hpet.c:291-292,313`), leaves IO-APIC RTE 20..23 unmasked with a non-matching `dest_id` (so `pt_irq_masked()` returns 0 and `pt_update_irq()` marks `irq_issued = 1` without injecting into vCPU 0's vLAPIC), and has a pending PIC interrupt with `vlapic_accept_pic_intr(v) == true` and guest-chosen `vpic[0].irq_base`.
  - On VM entry: `vmx_intr_assist()` (`xen/arch/x86/hvm/vmx/intr.c:393`) or `svm_intr_assist()` (`xen/arch/x86/hvm/svm/intr.c:229`) -> `pt_intr_post(v, intack)` (`xen/arch/x86/hvm/vpt.c:447,458`, with `intack.source == hvm_intsrc_pic`) -> `is_pt_irq(v, intack)` (`vpt.c:431,440`) -> `pt_irq_vector(pt, hvm_intsrc_pic)` (`vpt.c:68,79-81`).

- **What the attacker controls and what goes wrong:**
  - The guest controls `pt->source = PTSRC_ioapic` and `pt->irq` in `{20, 21, 22, 23}` (permitted by `HPET_TN_INT_ROUTE_CAP_VAL = MASK_INSR(0x00f00000, HPET_TN_INT_ROUTE_CAP)` at `hpet.c:36` and accepted by `create_periodic_time()` at `vpt.c:496`), and controls `intack.vector` across `0..255` via PIC ICW2 `irq_base` plus pin number `0..7`.
  - `is_pt_irq()` (`vpt.c:437-442`) does not check whether `pt->source` matches `intack.source`:
    ```c
    list_for_each_entry ( pt, head, list )
    {
        if ( pt->pending_intr_nr && pt->irq_issued &&
             (intack.vector == pt_irq_vector(pt, intack.source)) )
            return pt;
    }
    ```
  - `pt_irq_vector()` (`vpt.c:74-81`) indexes `v->domain->arch.hvm.vpic[isa_irq >> 3]` whenever `src == hvm_intsrc_pic` and `pt->source != PTSRC_lapic`:
    ```c
    if ( pt->source == PTSRC_lapic )
        return pt->irq;

    isa_irq = pt->irq;

    if ( src == hvm_intsrc_pic )
        return (v->domain->arch.hvm.vpic[isa_irq >> 3].irq_base
                + (isa_irq & 7));
    ```
  - Because `d->arch.hvm.vpic` has only 2 elements (`struct hvm_hw_vpic vpic[2]` at `asm/hvm/domain.h:72`, 8 bytes each), `isa_irq` in `20..23` gives `isa_irq >> 3 == 2`, reading **out of bounds** at `offsetof(struct hvm_hw_vpic, irq_base) == 3` into the field immediately following `vpic[2]` in `struct hvm_domain` (`asm/hvm/domain.h:73`): `struct hvm_vioapic **vioapic` (an 8-byte Xen heap pointer).
  - Consequences:
    - `shown`: Unconditional out-of-bounds array read `vpic[2].irq_base` (UBSan array-index-out-of-bounds) reading byte 3 (bits 24..31) of the Xen hypervisor heap pointer `d->arch.hvm.vioapic`.
    - `shown`: Information leak oracle inside Xen: when the guest's chosen PIC `intack.vector` equals `((uint8_t *)&d->arch.hvm.vioapic)[3] + (isa_irq & 7)`, `is_pt_irq()` returns `pt` and `pt_intr_post()` calls `pt_irq_fired(v, pt)`, consuming `pt->pending_intr_nr` and delisting the one-shot HPET timer. Subsequent redirection of IO-APIC RTE `20..23` to vCPU 0 reveals whether the HPET interrupt is still pending or was consumed, disclosing bits 24..31 (1 byte) of the Xen heap pointer `d->arch.hvm.vioapic` (or narrowing it to `252..255` when `byte3 + (isa_irq & 7) >= 256`).
    - `shown`: Incomplete XSA-261 fix (`14c3f68a5736` fixed `PTSRC_ioapic` bounds in `pt_irq_masked` and `pt_update_irq`, but left `pt_irq_vector` indexing `vpic[isa_irq >> 3]` unguarded).

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube (even 1 vCPU; `sys-net`, `sys-usb`, standalone HVM). PVH qubes have `!has_vhpet(d)` and `!has_vpic(d)` and cannot reach this.
  - Config: `CONFIG_HVM=y`, `HVM_PARAM_HPET_ENABLED = 1` (default `true` in `libxl_create.c:328`), `has_vpic(d) == true`.
  - XSM: none required.
  - Could not establish: whether Xen's directmap / xenheap layout makes byte 3 of `d->arch.hvm.vioapic` vary across boots or reflect host physical RAM layout (depends on host RAM size and allocation order).

- **Decisive observation for a lab test:**
  - On a single-vCPU HVM guest with HPET timer 0 armed on GSI 20 (edge, non-legacy, IO-APIC RTE 20 unmasked with non-matching `dest_id`), cycling PIC `irq_base` + pin to sweep `intack.vector` over `4..255` consumes the pending HPET timer exclusively at `V == (((uintptr_t)d->arch.hvm.vioapic >> 24) & 0xff) + 4` (and triggers UBSan `index 2 out of bounds for type 'struct hvm_hw_vpic [2]'` if built with UBSan). Returning `-1` when `src == hvm_intsrc_pic && pt->source != PTSRC_isa` (or filtering in `is_pt_irq`) prevents the OOB read and oracle.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 68,95:xen/arch/x86/hvm/vpt.c` shows `pt_irq_vector()` unchanged since `b6641f28c5`; **still unfixed upstream**.
  - `xsa-history.tsv`: lists `XSA-261` (`14c3f68a5736`), which fixed the same OOB `vpic[]` class in `pt_irq_masked`/`pt_update_irq` but missed `pt_irq_vector`/`is_pt_irq`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of existing tracker finding (upgraded impact)** — previously noted only as an unexploited UBSan OOB read ("No security impact demonstrated") in `advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md` (patch `0004`, held) and `work/ENTRY-XEN-20261217/INVENTORY.md:74`. The delivery-oracle leak of byte 3 of Xen heap pointer `d->arch.hvm.vioapic` was not previously documented.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpt.c:68-95,432-446`) has identical `pt_irq_vector()` and `is_pt_irq()` code.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpt.c:pt_irq_vector -k 10` and `similar ...:is_pt_irq -k 10`: checked `pt_irq_masked` (`vpt.c:97-142`, properly switches on `pt->source` so `vpic[pt->irq >> 3]` is only under `PTSRC_isa`), `pt_update_irq` (`vpt.c:378-379`, guarded by `platform_legacy_irq(irq)`), `vioapic_get_vector` (`vioapic.c:575`, bounds-checked via `gsi_vioapic`).
  - `xenidx.py query --tree r44 "indexing vpic array with platform timer or IO-APIC IRQ without bounds check" -k 8`: returned `pt_irq_vector`, `vpic_intack`, `pt_update_irq`, `vpic_ack_pending_irq`, `is_pt_irq`, `pt_irq_masked`; no other unguarded `vpic[]` index found.

- **Optional features/modes/parameters:**
  - `HVM_PARAM_HPET_ENABLED`: libxl default `true` (`tools/libs/light/libxl_create.c:328`); `qubes-core-admin/templates/libvirt/xen.xml` does not disable HPET. Guest cannot change `HVM_PARAM_HPET_ENABLED`.
  - `has_vpic(d)` and `has_vhpet(d)`: enabled for all HVM domains (`libxl_x86.c:11`), disabled for PVH (`libxl_x86.c:16`). Guest cannot change them.

- **Ratings:**
  - `defect: high` — Unconditional out-of-bounds read past `vpic[2]` into Xen heap pointer `d->arch.hvm.vioapic` with a guest-observable match oracle; direct incomplete fix of XSA-261.
  - `trigger under Qubes defaults: high` — Single-vCPU HVM guest triggers it deterministically with zero race condition under default Qubes HVM config.

---

## LEAD X44-0064-04 | xen/arch/x86/hvm/vpt.c:628 | AB-BA spinlock deadlock between irq_lock and vrtc.lock/vhpet.lock via vioapic_write_redirent -> pt_adjust_global_vcpu_target

- **Path from attacker to the line:**
  - Entry point A (vCPU 0, pCPU A): HVM guest writes IO-APIC MMIO redirection entry for GSI 0 (`IOAPIC_REG_WINDOW` with `ioregsel` `0x10` or `0x11`, toggling `dest_id` or `mask` on an unmasked `dest_ExtINT` RTE 0 while LVT0 is masked on vCPUs 0 and 1).
    - `vioapic_write()` -> `vioapic_write_indirect()` -> `vioapic_write_redirent()` (`xen/arch/x86/hvm/vioapic.c:214`) -> acquires `spin_lock(&d->arch.hvm.irq_lock)` (`vioapic.c:233`) -> `if ( gsi == 0 ) vlapic_adjust_i8259_target(d);` (`vioapic.c:256-258`) -> `vlapic_adjust_i8259_target()` (`xen/arch/x86/hvm/vlapic.c:1313,1327-1330`) -> `pt_adjust_global_vcpu_target(v)` (`xen/arch/x86/hvm/vpt.c:611`) -> acquires `spin_lock(&pl_time->vrtc.lock)` (`vpt.c:628`) and `write_lock(&pl_time->vhpet.lock)` (`vpt.c:632`).
    - Lock order A: **`d->arch.hvm.irq_lock` -> `pl_time->vrtc.lock`** and **`d->arch.hvm.irq_lock` -> `pl_time->vhpet.lock`**.
  - Entry point B1 (vCPU 1, pCPU B — RTC path): HVM guest reads CMOS port `0x71` with index `RTC_REG_C` while `RTC_IRQF` is set, OR writes `RTC_REG_B` enabling an interrupt flag already latched in `RTC_REG_C` (or Xen `rtc_alarm_cb`/`rtc_update_timer2` timer softirq fires on pCPU B).
    - `handle_rtc_io()` -> `rtc_ioport_read()` (`xen/arch/x86/hvm/rtc.c:650`) -> acquires `spin_lock(&s->lock)` (`rtc.c:657`, which is `pl_time->vrtc.lock`) -> `hvm_isa_irq_deassert(d, RTC_IRQ)` (`rtc.c:692`) -> acquires `spin_lock(&d->arch.hvm.irq_lock)` (`xen/arch/x86/hvm/irq.c:236`).
    - Alternatively: `rtc_ioport_write()` (`rtc.c:472,553`) / `rtc_update_timer2()` (`rtc.c:237,242`) / `rtc_alarm_cb()` (`rtc.c:462,466`) -> acquires `spin_lock(&s->lock)` (`pl_time->vrtc.lock`) -> `rtc_update_irq()` (`rtc.c:62,77-78`) -> `hvm_isa_irq_assert(d, RTC_IRQ, NULL)` -> acquires `spin_lock(&d->arch.hvm.irq_lock)` (`irq.c:214`).
    - Lock order B1: **`pl_time->vrtc.lock` -> `d->arch.hvm.irq_lock`**.
  - Entry point B2 (vCPU 1, pCPU B — HPET path): HVM guest writes `1` to `HPET_STATUS` (`0xfed00020`) to clear an active level-triggered HPET timer interrupt bit in `h->hpet.isr`.
    - `hpet_write()` (`xen/arch/x86/hvm/hpet.c:369`) -> acquires `write_lock(&h->lock)` (`pl_time->vhpet.lock`) -> `hvm_ioapic_deassert(v->domain, timer_int_route(h, i))` (`hpet.c:431`) -> acquires `spin_lock(&d->arch.hvm.irq_lock)` (`irq.c:69`).
    - Lock order B2: **`pl_time->vhpet.lock` -> `d->arch.hvm.irq_lock`**.

- **What the attacker controls and what goes wrong:**
  - A guest with `>= 2` vCPUs masks LVT0 on vCPU 0 and vCPU 1 and enables LAPIC on both, so `__vlapic_accept_pic_intr(v)` (`vlapic.c:1286-1290`) depends directly on IO-APIC `redirtbl[0]` (`delivery_mode == dest_ExtINT && !mask && dest_id == VLAPIC_ID(vlapic)`). Alternating `redirtbl[0]` between `vcpu1`'s APIC ID and `mask = 1` (or `vcpu0`'s APIC ID) causes `d->arch.hvm.i8259_target` to change on every write, invoking `pt_adjust_global_vcpu_target(v)` while `vioapic_write_redirent()` holds `d->arch.hvm.irq_lock`.
  - Quoted code (`xen/arch/x86/hvm/vpt.c:626-636`):
    ```c
    pl_time = v->domain->arch.hvm.pl_time;

    spin_lock(&pl_time->vrtc.lock);
    pt_adjust_vcpu(&pl_time->vrtc.pt, v);
    spin_unlock(&pl_time->vrtc.lock);

    write_lock(&pl_time->vhpet.lock);
    for ( i = 0; i < HPET_TIMER_NUM; i++ )
        pt_adjust_vcpu(&pl_time->vhpet.pt[i], v);
    write_unlock(&pl_time->vhpet.lock);
    ```
  - Quoted caller (`xen/arch/x86/hvm/vioapic.c:233,256-259,272`):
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
  - Consequences:
    - `shown`: Classic AB-BA spinlock deadlock across two physical CPUs in Xen Ring -1: pCPU A holds `d->arch.hvm.irq_lock` and spins forever waiting on `pl_time->vrtc.lock` (or `pl_time->vhpet.lock`), while pCPU B holds `pl_time->vrtc.lock` (or `pl_time->vhpet.lock`) and spins forever waiting on `d->arch.hvm.irq_lock`.
    - `shown`: Both physical CPUs are permanently hung in non-preemptible Xen spinlocks; any subsequent cross-CPU synchronization (TLB flush IPI, RCU grace period, `stop_machine`, domain pause/destroy) stalls waiting on the deadlocked pCPUs, hanging the entire host (or triggering Xen's NMI watchdog panic if enabled).

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with at least 2 vCPUs (`sys-net`, `sys-usb`, standalone HVMs; Qubes default `vcpus = 2`). A 1-vCPU guest cannot change `i8259_target` away from `d->vcpu[0]`. PVH qubes have `!has_vpic(d)` and `!has_vpit(d)` and cannot reach this path.
  - Config: `CONFIG_HVM=y`, `has_vpic(d) == true`, `has_vioapic(d) == true`, `has_vpit(d) == true`, `has_vrtc(d) == true` (and `HVM_PARAM_HPET_ENABLED = 1` for the HPET variant).
  - XSM: none required (standard HVM MMIO/PIO accesses).
  - Could not establish: whether Xen's NMI watchdog is enabled by default in Qubes GRUB/Xen command line (determines whether the permanent 2-pCPU lockup escalates to an NMI watchdog panic vs silent host hang).

- **Decisive observation for a lab test:**
  - On a 2-vCPU HVM guest with LVT0 masked on both vCPUs, running a tight loop toggling IO-APIC RTE 0 `dest_id`/`mask` on vCPU 0 while vCPU 1 loops reading CMOS `RTC_REG_C` (or toggling `RTC_REG_B` with an active RTC flag, or clearing `HPET_STATUS` on a level timer) permanently locks up both physical CPUs in Xen (`vioapic_write_redirent` -> `pt_adjust_global_vcpu_target` vs `rtc_ioport_read`/`rtc_ioport_write`/`hpet_write` -> `hvm_isa_irq_*`/`hvm_ioapic_deassert`), observable via Xen serial console `0`/watchdog dump or lock-order checker (`CONFIG_DEBUG_LOCKS=y`). Moving `vlapic_adjust_i8259_target(d)` after `spin_unlock(&d->arch.hvm.irq_lock)` in `vioapic_write_redirent()` eliminates the inversion.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): verified `vioapic.c:234-273`, `vpt.c:616-641`, `rtc.c:691-730`, and `hpet.c:369,433` all retain the exact same lock order inversion; **still unfixed upstream**.
  - `xsa-history.tsv`: `XSA-336` (`8e76aef72820`) refactored `pt_adjust_vcpu` locking with `pt_migrate` but did not remove `pt_adjust_global_vcpu_target()` from under `d->arch.hvm.irq_lock`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **0 hits** for `pt_adjust_global_vcpu_target`; **novel finding**.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpt.c:612-637` and `vioapic.c:233-272`) has identical code and the same AB-BA deadlock.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpt.c:pt_adjust_global_vcpu_target -k 10`: checked `pt_adjust_vcpu` (`vpt.c:580`), `vlapic_adjust_i8259_target` (`vlapic.c:1313`) and all its callers (`vioapic.c:258` holds `irq_lock`; `vlapic.c:883` and `vlapic.c:1671` do not hold `irq_lock`), and `pt_may_unmask_irq` (`vpt.c:654`, all callers invoke it outside `irq_lock`). Also checked `emul-i8254.c` under `vpit->lock`: `emul-i8254.c` does not call `hvm_isa_irq_*` under `vpit->lock`, so only `vrtc.lock` and `vhpet.lock` invert with `irq_lock`.
  - `xenidx.py query --tree r44 "acquiring platform timer device lock while holding irq_lock" -k 8`: returned time/timer helpers; no additional `irq_lock` -> timer-device lock inversions found in `vpt.c`.

- **Optional features/modes/parameters:**
  - `vcpus >= 2`: Qubes default `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`). Guest cannot change it.
  - `has_vpic(d)`, `has_vioapic(d)`, `has_vpit(d)`, `has_vrtc(d)`, `has_vhpet(d)`: enabled by default for all HVM qubes (`libxl_x86.c:11`).
  - `HVM_PARAM_HPET_ENABLED`: default `true` (`libxl_create.c:328`), needed only for variant B2 (HPET); variant B1 (RTC) needs only standard emulated CMOS/RTC (`has_vrtc(d)`).

- **Ratings:**
  - `defect: high` — Unambiguous AB-BA spinlock inversion between `d->arch.hvm.irq_lock` and both `pl_time->vrtc.lock` and `pl_time->vhpet.lock`, causing permanent 2-pCPU hypervisor deadlock.
  - `trigger under Qubes defaults: high` — Directly triggerable by any default 2-vCPU HVM qube (`sys-net`, `sys-usb`, standalone HVMs) via standard IO-APIC MMIO and RTC PIO (or HPET MMIO) in tight loops, with no special configuration or privileges.

---

## LEAD X44-0064-05 | xen/arch/x86/hvm/vpt.c:571 | destroy_periodic_time/pt_timer_fn/pt_resume race causes duplicate list_add cycle on tm_list and permanent tm_lock spin

- **Path from attacker to the line:**
  - Entry point A (vCPU 1, pCPU A): HVM guest reprograms a platform timer (`PIT` channel 0 port `0x40`, `HPET` comparator/config MMIO, or `RTC` port `0x71` reg A/B) while that timer is about to fire.
    - `pit_load_count()` (`emul-i8254.c:132,139`) / `hpet_set_timer()` (`hpet.c:313`) / `rtc_timer_update()` (`rtc.c:158`) -> `create_periodic_time()` (`xen/arch/x86/hvm/vpt.c:489,503`) -> `destroy_periodic_time()` (`vpt.c:560,566-577`), then returns to `create_periodic_time()` (`vpt.c:505,552-555`).
  - Concurrent timer expiry (pCPU C, `TIMER_SOFTIRQ`):
    - `execute_timer()` (`xen/common/timer.c:455`) -> `pt_timer_fn()` (`vpt.c:266,270-278`) acquires `pt_lock(pt)` between `destroy_periodic_time()`'s `pt_unlock(pt)` (`vpt.c:571`) and `kill_timer(&pt->timer)` (`vpt.c:577`).
  - Entry point B (vCPU 0 or vCPU 2, pCPU B): HVM guest unmasks an IRQ on PIC (`vpic_ioport_write` port `0x21`/`0xa1`, `vpic.c:330`), IO-APIC (`vioapic_write_redirent`, `vioapic.c:308`), or LAPIC (`vlapic_reg_write` LVT0/SPIV, `vlapic.c:843,884`; `guest_wrmsr_apic_base`, `vlapic.c:1175`).
    - `pt_may_unmask_irq(d, NULL)` (`vpt.c:654,659,661,667`) -> `pt_resume(pt)` (`vpt.c:639,644-651`, does NOT hold `vpit->lock`, `vrtc.lock`, or `vhpet.lock`).

- **What the attacker controls and what goes wrong:**
  - The guest controls timer programming/re-arming (`PIT`/`HPET`/`RTC`) on one vCPU and IRQ unmasking (`PIC`/`IOAPIC`/`LAPIC`) on another vCPU, while setting a short timer expiry (`100us` or one-shot `delta`) so `pt_timer_fn()` fires concurrently with `destroy_periodic_time()`.
  - Quoted code (`destroy_periodic_time`, `vpt.c:566-578`; `pt_timer_fn`, `vpt.c:270-278`; `pt_resume`, `vpt.c:644-651`; `create_periodic_time`, `vpt.c:503-505,552-555`):
    ```c
    /* destroy_periodic_time (vpt.c:566-578) */
    pt_lock(pt);
    if ( pt->on_list )
        list_del(&pt->list);
    pt->on_list = 0;
    pt->pending_intr_nr = 0;
    pt_unlock(pt);

    kill_timer(&pt->timer);
    ```
    ```c
    /* pt_timer_fn (vpt.c:270-278) */
    pt_lock(pt);

    pt->pending_intr_nr++;
    pt->scheduled += pt->period;
    pt->do_not_freeze = 0;

    vcpu_kick(pt->vcpu);

    pt_unlock(pt);
    ```
    ```c
    /* pt_resume (vpt.c:644-651) */
    pt_lock(pt);
    if ( pt->pending_intr_nr && !pt->on_list )
    {
        pt->on_list = 1;
        list_add(&pt->list, &pt->vcpu->arch.hvm.tm_list);
        vcpu_kick(pt->vcpu);
    }
    pt_unlock(pt);
    ```
    ```c
    /* create_periodic_time (vpt.c:503-505, 552-555) */
    destroy_periodic_time(pt);

    write_lock(&v->domain->arch.hvm.pl_time->pt_migrate);
    ...
    pt_vcpu_lock(v);
    pt->on_list = 1;
    list_add(&pt->list, &v->arch.hvm.tm_list);
    pt_vcpu_unlock(v);
    ```
  - Because `destroy_periodic_time()` unlocks `pt_lock(pt)` at line 571 before calling `kill_timer(&pt->timer)` at line 577, an already-dequeued `pt_timer_fn()` acquires `pt_lock(pt)` and increments `pt->pending_intr_nr` from `0` to `1` without checking `pt->on_list`. `destroy_periodic_time()` never clears `pt->pending_intr_nr` again after `kill_timer()` returns.
  - Because `pt_may_unmask_irq()` -> `pt_resume()` holds neither `vpit->lock`/`vrtc.lock`/`vhpet.lock` nor any destroyed-state check, if `pt_resume(pt)` runs in the window between `destroy_periodic_time(pt)` returning (`vpt.c:503`) and `write_lock(&pl_time->pt_migrate)` (`vpt.c:505`), it sees `pt->pending_intr_nr == 1 && !pt->on_list`, sets `pt->on_list = 1`, and executes `list_add(&pt->list, &pt->vcpu->arch.hvm.tm_list)`.
  - `create_periodic_time()` then acquires `write_lock(&pt_migrate)`, does not check `pt->on_list`, and executes `list_add(&pt->list, &v->arch.hvm.tm_list)` (`vpt.c:554`) on a `struct list_head` that is **already linked** on `tm_list`.
  - Consequences:
    - `shown`: When `pt` is at the head of `v->arch.hvm.tm_list` (`head->next == &pt->list`), `__list_add(&pt->list, head, &pt->list)` (`xen/include/xen/list.h:65-73`) sets `pt->list.next = &pt->list`, forming a self-loop cycle (and if another timer was added in between, a multi-node cycle). The next `list_for_each_entry` traversal of `v->arch.hvm.tm_list` (`pt_update_irq`, `pt_save_timer`, `pt_restore_timer`, `pt_migrate`, or `is_pt_irq` — all holding `v->arch.hvm.tm_lock` spinlock) spins infinitely in Ring -1 without preemption, permanently hanging the pCPU and deadlocking any other CPU waiting on `tm_lock` or cross-CPU IPIs -> host hang / NMI watchdog panic.
    - `shown`: If `pt->vcpu != v` (e.g. `i8259_target` changed before `create_periodic_time`), `pt_resume()` inserts `pt` onto `old_v->arch.hvm.tm_list` and `create_periodic_time()` then overwrites `pt->vcpu = v` and inserts `pt` onto `v->arch.hvm.tm_list` without removing it from `old_v->arch.hvm.tm_list`, splicing two vCPUs' timer lists together so each vCPU walks the other's `tm_list` without holding its `tm_lock`.
    - `shown`: In `hpet_set_timer()` (`hpet.c:280-313`), if `pt_resume(&h->pt[tn])` runs between `destroy_periodic_time(&h->pt[tn])` (`hpet.c:280`) and `create_periodic_time()` (`hpet.c:313`) after line 287 flips `h->pt[tn].source = PTSRC_isa` while `h->pt[tn].irq` is still `20..23`, `pt_resume()` links the inconsistent timer onto `tm_list`, allowing `pt_irq_masked()` (`vpt.c:114`) to read `vpic[2].imr` out of bounds (byte 1 of `d->arch.hvm.vioapic`).
    - `shown`: Even without `create_periodic_time()`, a standalone `destroy_periodic_time()` racing with `pt_timer_fn()` leaves `pt->pending_intr_nr == 1` with `pt->timer.status == TIMER_STATUS_killed`, so `pt_active(pt)` (`vpt.h:164`) stays true and `pt_resume()` resurrects a killed timer onto `tm_list`.

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with at least 2 vCPUs (`sys-net`, `sys-usb`, standalone HVM; Qubes default `vcpus = 2`). PVH qubes have only `vlapic->pt` where `create_periodic_time` and `pt_may_unmask_irq(NULL, &vlapic->pt)` both run on `current` (same vCPU), so PVH cannot hit the concurrent `pt_resume` + `create_periodic_time` window (though `pt_timer_fn` can still leave `pending_intr_nr == 1` after `destroy_periodic_time` on PVH).
  - Config: `CONFIG_HVM=y`, `has_vpit(d)` / `has_vrtc(d)` / `has_vhpet(d)` enabled (all HVM defaults).
  - XSM: none required.
  - Could not establish: exact empirical frequency of hitting the two-stage race window (`pt_timer_fn` between lines 571 and 577, followed by `pt_resume` between lines 503 and 505) on real hardware without a live test.

- **Decisive observation for a lab test:**
  - On a 2+ vCPU HVM guest (easiest with 3 vCPUs or timer running on pCPU 0 while vCPU 1 loops PIT/HPET timer re-arms and another vCPU loops PIC port `0x21` unmasking), Xen hangs permanently inside a `tm_list` loop (`pt_update_irq`/`pt_save_timer`/`pt_restore_timer`) holding `v->arch.hvm.tm_lock` (`pt->list.next == &pt->list`). Checking `if ( !pt->on_list )` in `pt_timer_fn()` (and/or re-clearing `pending_intr_nr = 0` after `kill_timer()` and checking/removing `pt->on_list` under `write_lock(&pt_migrate)` in `create_periodic_time()`) eliminates the corruption.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 565,583:xen/arch/x86/hvm/vpt.c` shows `destroy_periodic_time()` unchanged since `71708b1966`; `pt_timer_fn()`, `pt_resume()`, and `create_periodic_time()` lines `503-555` are unchanged (commit `ad987b59ba` only added `pt->generation++` at line 557); **still unfixed upstream**.
  - `xsa-history.tsv`: `XSA-336` (`8e76aef72820`) added `pt_migrate` rwlock but left `destroy_periodic_time` outside `write_lock(&pt_migrate)` in `create_periodic_time` and left `pt_timer_fn` incrementing `pending_intr_nr` regardless of `on_list`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **0 hits** for `destroy_periodic_time`, `pt_resume`, or `pt_timer_fn`; **novel finding**.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpt.c:266-279,490-559,561-579,640-653`) has identical code.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpt.c:destroy_periodic_time -k 10`: checked `viridian_time_vcpu_deinit` (`viridian/time.c:533-547`, calls `kill_timer` before clearing `vs->v = NULL` during domain teardown), `pmtimer_deinit` (`pmtimer.c:363-371`, calls `kill_timer` during domain teardown), `vcpu_set_periodic_timer` (`sched/core.c:2179`). None uses a `list_add` + `pt_resume` resurrection pattern.
  - `xenidx.py query --tree r44 "timer callback modifying pending count after unlock before kill_timer" -k 8`: returned `kill_timer`, `pt_timer_fn`, `pt_save_timer`, `activate_timer`, `deactivate_timer`; no other subsystem shares this pattern.

- **Optional features/modes/parameters:**
  - `vcpus >= 2`: Qubes default `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`). Guest cannot change it.
  - `has_vpit(d)` / `has_vrtc(d)` / `has_vhpet(d)`: enabled by default for all HVM qubes (`libxl_x86.c:11`).

- **Ratings:**
  - `defect: high` — Unchecked `pt_timer_fn` increment after `destroy_periodic_time` unlock allows `pt_resume` to re-insert a timer onto `tm_list` before `create_periodic_time` performs an unconditional duplicate `list_add`, creating an infinite-loop cycle under `tm_lock` (host hang) and cross-vCPU list splicing.
  - `trigger under Qubes defaults: medium` — Reachable by any default 2-vCPU HVM qube using standard PIT/PIC or HPET/IOAPIC I/O, though it requires hitting two back-to-back narrow race windows (`pt_timer_fn` during `kill_timer`, then `pt_resume` between lines 503 and 505).

---

## LEAD X44-0064-06 | xen/arch/x86/hvm/vpt.c:364 | Unlocked read of earliest_pt->source in pt_update_irq passes HPET GSI 20..23 into PTSRC_isa IRQ paths

- **Path from attacker to the line:**
  - Entry point A (vCPU 0): HVM VM entry calls `vmx_intr_assist()` (`vmx/intr.c:252`) or `svm_intr_assist()` (`svm/intr.c:143`) -> `pt_update_irq(v)` (`xen/arch/x86/hvm/vpt.c:316,358-364,376-383`).
  - Entry point B (vCPU 1): HVM guest writes HPET `HPET_CFG` MMIO toggling `HPET_CFG_LEGACY` (`0 -> 1`) while HPET timer 0 or 1 is enabled on GSI `20..23` -> `hpet_write()` (`xen/arch/x86/hvm/hpet.c:381-405`) -> `hpet_set_timer()` (`hpet.c:228,280-288`) -> calls `destroy_periodic_time(&h->pt[tn])` and writes `h->pt[tn].source = PTSRC_isa;` (`hpet.c:287`) without holding `tm_lock`.

- **What the attacker controls and what goes wrong:**
  - The guest controls HPET timer 0/1 mode (`PTSRC_ioapic` with `irq` in `20..23`) and concurrently toggles `HPET_CFG_LEGACY` on a second vCPU.
  - Quoted code (`xen/arch/x86/hvm/vpt.c:358-384`):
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
  - While `irq` and `level` are snapshotted under `tm_lock` (lines 359-360), `earliest_pt->source` is read at line 364 **after** `pt_vcpu_unlock(v)`. If `hpet_set_timer()` switches `earliest_pt->source` from `PTSRC_ioapic` to `PTSRC_isa` between lines 362 and 364, `pt_update_irq()` enters `case PTSRC_isa:` with the previously snapshotted `irq` in `20..23` (`>= NR_ISA_IRQS = 16`).
  - Consequences:
    - `shown`: In `CONFIG_DEBUG=y` builds, `hvm_isa_irq_deassert(d, 20..23)` (`irq.c:234`), `hvm_isa_irq_assert(d, 20..23, ...)` (`irq.c:212`), and `vpic_irq_positive_edge(d, 20..23)` (`vpic.c:519`) hit `ASSERT(isa_irq < NR_ISA_IRQS)` and crash Xen.
    - `shown`: In Qubes release builds (`# CONFIG_DEBUG is not set`), `ASSERT` is compiled out: `hvm_isa_irq_assert(d, 20..23, ...)` sets out-of-range bits `20..23` inside the 64-bit `hvm_irq->isa_irq.i[0]` word (`save.h:432`, which is 64 bits wide so no write past `struct hvm_hw_isa_irqs`), permanently increments `hvm_irq->gsi_assert_count[20..23]` (since no valid ISA deassert ever clears bits `20..23`), and calls `vpic_irq_positive_edge(d, 20..23)` which asserts master PIC pins `4..7` (`20..23 & 8 == 0`, `20..23 & 7 == 4..7`, avoiding pin 2). Thus release-build impact is guest-local IRQ state corruption only (no host crash or cross-domain impact).

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with at least 2 vCPUs (`sys-net`, `sys-usb`, standalone HVM).
  - Config: `CONFIG_HVM=y`, `HVM_PARAM_HPET_ENABLED = 1` (libxl default `true`). Qubes ships `# CONFIG_DEBUG is not set`, so the `ASSERT` crash does not fire on Qubes release builds.
  - XSM: none required.
  - Could not establish: whether any downstream dom0 migration/save path rejects non-zero high bits `20..23` in `hvm_hw_isa_irqs.i[0]` on save/restore (dom0-only path).

- **Decisive observation for a lab test:**
  - On a `CONFIG_DEBUG=y` Xen build, a 2-vCPU HVM guest arming HPET timer 0 on GSI 20 while toggling `HPET_CFG_LEGACY` hits `Assertion 'isa_irq < NR_ISA_IRQS' failed` in `hvm_isa_irq_deassert` (`irq.c:234`). On a release build, the guest observes spurious master PIC IRQ 4..7 assertion and stuck `gsi_assert_count[20..23]` / `isa_irq.i` bit 20..23. Snapshotting `source = earliest_pt->source;` before `pt_vcpu_unlock(v)` eliminates the race.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 358,370:xen/arch/x86/hvm/vpt.c` shows commit `ad987b59ba` added `generation = earliest_pt->generation;` before `pt_vcpu_unlock(v)` but **still** reads `switch ( earliest_pt->source )` at line 365 outside `tm_lock`; **still unfixed upstream**.
  - `xsa-history.tsv`: `XSA-261` (`14c3f68a5736`) replaced `is_lapic = (earliest_pt->source == PTSRC_lapic)` (which HAD been snapshotted under `tm_lock`!) with `switch ( earliest_pt->source )` outside `tm_lock`, directly introducing this regression.
  - Tracker grep (`/srv/qubes-lab/tracker`): **0 hits** for this `earliest_pt->source` race (only `EXP-U4-03` mentions `pt_update_irq` lines 409-423); **novel finding**.

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpt.c:364`) has the exact same unlocked `switch ( earliest_pt->source )`.

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpt.c:pt_update_irq -k 10`: checked `pt_intr_post` (`vpt.c:467-470`, snapshots `cb` and `cb_priv` before `pt_vcpu_unlock`), `pt_irq_masked` (`vpt.c:97`, runs under `tm_lock`), `is_pt_irq` (`vpt.c:431`, runs under `tm_lock`).
  - `xenidx.py query --tree r44 "reading periodic timer fields outside per-vcpu tm_lock" -k 8`: checked `pt_restore_timer`, `pt_save_timer`, `pt_timer_fn`; all read `pt` fields under `tm_lock`.

- **Optional features/modes/parameters:**
  - `vcpus >= 2`: Qubes default `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`).
  - `HVM_PARAM_HPET_ENABLED`: libxl default `true` (`libxl_create.c:328`).
  - `CONFIG_DEBUG`: `# CONFIG_DEBUG is not set` in Qubes `xen/.config` (limits Qubes release-build impact to guest-local state corruption).

- **Ratings:**
  - `defect: medium` — Clear unlocked read of `earliest_pt->source` introduced by XSA-261, passing `irq >= NR_ISA_IRQS` into ISA IRQ helpers (debug `ASSERT` crash; guest-local bit/count corruption in release builds).
  - `trigger under Qubes defaults: low` — Reachable by a 2-vCPU HVM guest under Qubes defaults, but Qubes ships `CONFIG_DEBUG=n` so it produces only guest-local IRQ corruption rather than a host crash or cross-domain break.

---

## LEAD X44-0064-07 | xen/arch/x86/hvm/vpt.c:412 | Stale pointer identity check on tm_list re-lock in pt_update_irq calls pt_irq_fired on re-armed timer (fixed in 4.23-unstable by ad987b59ba)

- **Path from attacker to the line:**
  - Entry point A (vCPU 0): HVM VM entry calls `vmx_intr_assist()` (`vmx/intr.c:252`) or `svm_intr_assist()` (`svm/intr.c:143`) -> `pt_update_irq(v)` (`xen/arch/x86/hvm/vpt.c:316,358-362,394-422`), for a level-triggered HPET timer (`level == true`) whose IO-APIC RTE is masked (or routed away from vCPU 0) so `vlapic_test_irq` returns false and lines `398-423` run.
  - Entry point B (vCPU 1): between `pt_vcpu_unlock(v)` (`vpt.c:362`) and `pt_vcpu_lock(v)` (`vpt.c:409`), another vCPU reprograms the same HPET timer `h->pt[tn]` (`hpet_write` -> `hpet_set_timer` -> `create_periodic_time`) as a newly armed timer (either edge-triggered periodic with `pending_intr_nr == 0` or another level-triggered one-shot timer).

- **What the attacker controls and what goes wrong:**
  - Quoted code (`xen/arch/x86/hvm/vpt.c:409-422`):
    ```c
    pt_vcpu_lock(v);
    /* Make sure the timer is still on the list. */
    list_for_each_entry ( pt, &v->arch.hvm.tm_list, list )
        if ( pt == earliest_pt )
        {
            pt_irq_fired(v, pt);
            cb = pt->cb;
            cb_priv = pt->priv;
            break;
        }
    pt_vcpu_unlock(v);

    if ( cb != NULL )
        cb(v, cb_priv);
    ```
  - Because `h->pt[tn]` is embedded at a fixed address inside `HPETState`, destroying and re-creating `h->pt[tn]` puts the exact same pointer address `earliest_pt` back onto `v->arch.hvm.tm_list`. The loop at lines `411-418` checks only `pt == earliest_pt` without verifying a generation number, `pt->irq_issued`, or `pt->level`.
  - Consequences:
    - `shown`: If `h->pt[tn]` was re-created as a periodic timer (`one_shot == false`, `pending_intr_nr == 0`), under Qubes/libxl's default `HVMPTM_no_delay_for_missed_ticks` mode (`libxl_create.c:434`), `pt_irq_fired()` (`vpt.c:303`) executes `--pt->pending_intr_nr`, underflowing `u32 pending_intr_nr` from `0` to `0xffffffff` (`4,294,967,295`), causing a continuous stream of spurious timer interrupts to that guest (guest-local DoS/misbehavior; no host crash).
    - `shown`: If `h->pt[tn]` was re-created as a level one-shot timer, `pt_irq_fired()` immediately removes the new armed timer, and `cb(v, cb_priv)` (`hpet_timer_fired`, `hpet.c:213-222`) can run twice on the same `tn`, hitting `ASSERT_UNREACHABLE()` at `hpet.c:220` in `CONFIG_DEBUG=y` builds and desynchronizing `gsi_assert_count` in release builds (also if the timer was simply destroyed and not re-armed, `hvm_ioapic_assert` at line 394 is not balanced by `hvm_ioapic_deassert`, leaking `gsi_assert_count` for that guest).

- **Preconditions under Qubes defaults:**
  - Domain type: any HVM qube with at least 2 vCPUs (`sys-net`, `sys-usb`, standalone HVM).
  - Config: `CONFIG_HVM=y`, `HVM_PARAM_HPET_ENABLED = 1`, `HVM_PARAM_TIMER_MODE = HVMPTM_no_delay_for_missed_ticks` (`libxl_create.c:434`). Qubes ships `# CONFIG_DEBUG is not set`, so `hpet.c:220` `ASSERT_UNREACHABLE()` is compiled out.
  - XSM: none required.
  - Could not establish: whether Xen 4.22 / 4.19 stable branches plan to backport `ad987b59ba`.

- **Decisive observation for a lab test:**
  - On `r44` (`4.22.0`) or `r43` (`4.19.6`), a 2-vCPU HVM guest racing a masked level HPET timer against reprogramming the same timer to periodic mode causes `pt->pending_intr_nr` to wrap to `0xffffffff` (continuous HPET IRQ storm even after stopping/without waiting for period) and, in `CONFIG_DEBUG=y`, triggers `ASSERT_UNREACHABLE()` at `hpet.c:220`.

- **Duplicate search:**
  - Newest upstream (`ssh aws:/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): **partially fixed in Xen 4.23-unstable** by commit `ad987b59ba` ("x86/vpt: Validate timer object with generation number", 2026-10-29), which adds `pt->generation` to `struct periodic_time` and checks `if ( pt->generation != generation ) break;` in `pt_update_irq()`. Not present in `r44` (`4.22.0`) or `r43` (`4.19.6`).
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of existing tracker finding** — covered by `work/EXP-U4-xen-e2e/proof/xenproject__xen__hpet-isr-race/` (`EXP-U4-03`, confirmed `CONFIG_DEBUG=y` only, no Qubes release-build security impact).

- **Comparison with r43:**
  - `r43` (`xen/arch/x86/hvm/vpt.c:411-422`) has the exact same code (lacks `ad987b59ba`).

- **Variants checked:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vpt.c:pt_update_irq -k 10`: checked `pt_intr_post` (`vpt.c:456-473`, keeps `tm_lock` held from `is_pt_irq` through `pt_irq_fired` and `cb` snapshot, though `hpet_timer_fired` still runs after `pt_vcpu_unlock`, already noted in `EXP-U4-03` / `ops/memory/notes/facts/2026-12.md:501`).
  - `xenidx.py query --tree r44 "reading periodic timer fields outside per-vcpu tm_lock" -k 8`: no other `pt == earliest_pt` re-lookup after unlock exists in `vpt.c`.

- **Optional features/modes/parameters:**
  - `vcpus >= 2`: Qubes default `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`).
  - `HVM_PARAM_HPET_ENABLED`: libxl default `true` (`libxl_create.c:328`).
  - `HVM_PARAM_TIMER_MODE`: libxl default `LIBXL_TIMER_MODE_NO_DELAY_FOR_MISSED_TICKS` (`libxl_create.c:434`); guest cannot change it (stubdom can).
  - `CONFIG_DEBUG`: `# CONFIG_DEBUG is not set` in Qubes `xen/.config`.

- **Ratings:**
  - `defect: medium` — Missing generation/state validation across unlock/re-lock allows `pt_irq_fired()` to underflow `pending_intr_nr` or double-fire `hpet_timer_fired()` (already fixed in 4.23-unstable by `ad987b59ba`).
  - `trigger under Qubes defaults: low` — Reachable on 2-vCPU HVM qubes in `r43`/`r44`, but in Qubes release builds (`CONFIG_DEBUG=n`) impact is guest-local only (no host crash or cross-domain break).
