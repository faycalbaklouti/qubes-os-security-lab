# Findings — Chunk X44-0050 (`xen/arch/x86/hvm/vioapic.c:1-750`)

Note on `scope.tsv` reachability: `scope.tsv` lists `vioapic.c` as "reached by every HVM or PVH qube". In `r44` (`xen/arch/x86/domain.c:781-793`, `tools/libs/light/libxl_x86.c:10-17`), PVH domU domains are configured with `emulation_flags = XEN_X86_EMU_LAPIC` only (`has_vioapic(d) == false`), so PVH AppVMs do not reach `vioapic.c`. All attacker-reachable paths below apply to HVM qubes (such as `sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs, where `emulation_flags = XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`) and their PV stub domains (`XSM_TARGET`).

---

## LEAD X44-0050-01 | xen/arch/x86/hvm/vioapic.c:147 | NULL pointer dereference in `vioapic_read()` and `vioapic_write()` on straddling `rep` MMIO access (XSA-549 duplicate)

- **Path from attacker to the line:**
  1. Unprivileged HVM guest issues a repeated string MMIO instruction (`rep stos*` or `rep movs*`) spanning the end of the 256-byte vIO-APIC MMIO window (`0xfec00000..0xfec000ff`, e.g., starting at `0xfec000fc` with `size = 4`, `count = 2`, `df = 0`, or starting at `0xfec00100` with `size = 4`, `count = 2`, `df = 1`).
  2. EPT violation / NPT fault enters `hvm_hap_nested_page_fault()` (`xen/arch/x86/hvm/hvm.c:1869` / `2002`) -> `handle_mmio_with_translation()` (`xen/arch/x86/hvm/io.c:81`) -> `handle_mmio()` -> `hvm_emulate_one_mmio()` -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:2228`).
  3. `x86_emulate()` dispatches `hvmemul_rep_stos()` (`xen/arch/x86/hvm/emulate.c:2114-2237`) or `hvmemul_rep_movs()` (`emulate.c:1945-2035`), sees `p2m_mmio_dm` for GFN `0xfec00`, and calls `hvmemul_do_mmio_buffer()` / `hvmemul_do_mmio_addr()` -> `hvmemul_do_io()` (`emulate.c:211-299`).
  4. `hvmemul_do_io()` (`emulate.c:283-293`) truncates `p.count` only at the 4 KiB GFN boundary (`PAGE_SIZE`), leaving `p.count = 2` for `addr = 0xfec000fc, size = 4, df = 0` (since `0x1000 - 0xfc = 0xf04 >= 8`), and calls `hvm_io_intercept(&p)` (`emulate.c:299`).
  5. `hvm_io_intercept()` (`xen/arch/x86/hvm/intercept.c:239-249`) calls `hvm_find_io_handler(&p)` (`intercept.c:232`) -> `hvm_mmio_accept()` (`intercept.c:23-40`). `hvm_mmio_accept()` calls `vioapic_range(current, 0xfec000fc)` (returns `1`), then `vioapic_range(current, 0xfec00103)` (returns `0`), calls `domain_crash(current->domain)` (which sets shutdown state and returns normally), and still executes `return 1;` (`intercept.c:39`).
  6. `hvm_io_intercept()` then calls `hvm_process_io_intercept()` (`intercept.c:109-192`), which loops `i = 0 .. p->count - 1` calling `vioapic_read()` (`xen/arch/x86/hvm/vioapic.c:137-166`) or `vioapic_write()` (`vioapic.c:353-383`). At `i = 1` (`df = 0`) or `i = 0` (`df = 1`), `addr = 0xfec00100`.

- **What the attacker controls and what goes wrong:**
  The HVM guest controls the MMIO GPA (`addr`), direction (`df`), element width (`size` in `{1, 2, 4, 8}`), repetition count (`count` within the 4 KiB page), and write value (`val`). Both `vioapic_read()` (`vioapic.c:146-153`) and `vioapic_write()` (`vioapic.c:359-366`) assume `addr_vioapic()` cannot return `NULL` and guard it only with a debug-only `ASSERT(vioapic)`:
  ```c
  /* xen/arch/x86/hvm/vioapic.c:146-153 */
      vioapic = addr_vioapic(v->domain, addr);
      ASSERT(vioapic);

      switch ( addr & 0xff )
      {
      case VIOAPIC_REG_SELECT:
          result = vioapic->ioregsel;
          break;
  ```
  ```c
  /* xen/arch/x86/hvm/vioapic.c:359-366 */
      vioapic = addr_vioapic(v->domain, addr);
      ASSERT(vioapic);

      switch ( addr & 0xff )
      {
      case VIOAPIC_REG_SELECT:
          vioapic->ioregsel = val;
          break;
  ```
  Consequences:
  - (`shown`) When `addr = 0xfec00100`, `addr_vioapic(v->domain, 0xfec00100)` (`vioapic.c:56-61`) returns `NULL` because `0xfec00100 >= 0xfec00000 + 0x100`.
  - (`shown`) In release builds (`# CONFIG_DEBUG is not set`, as shipped by Qubes), `ASSERT(vioapic)` is compiled out. Because `0xfec00100 & 0xff == 0 == VIOAPIC_REG_SELECT`, `vioapic_read()` reads and `vioapic_write()` writes `vioapic->ioregsel` at `NULL + offsetof(struct hvm_vioapic, ioregsel)` (`0x18`), triggering a Ring -1 fatal page fault in Xen and halting the entire host.
  - (`shown`) In debug builds (`CONFIG_DEBUG=y`), `ASSERT(vioapic)` panics the Xen hypervisor directly.

- **Preconditions under Qubes defaults:**
  - Attacker runs kernel-level (or MMIO-mapped) code in any HVM qube (default for `sys-net`, `sys-usb`, and any HVM AppVM/StandaloneVM; PVH domUs do not have `X86_EMU_IOAPIC`).
  - No special XSM policy or non-default Xen config is needed (`# CONFIG_DEBUG is not set`, `CONFIG_HVM=y`).
  - Nothing could not be established on reachability; the entire path is verified in source.

- **Decisive observation for a lab test:**
  On an unpatched `r44` (`4.22.0-1`) or `r43` (`4.19.6-9`) Xen host, an unprivileged HVM guest issuing a multi-element MMIO string read or write spanning `0xfec000fc..0xfec00103` causes Xen to log `domain_crash called from intercept.c:37` followed immediately by a fatal hypervisor page fault (`cr2=0x0000000000000018`) inside `vioapic_read()` or `vioapic_write()`, halting the host. After patching (`hvm_mmio_accept()` returning `false` on straddle and/or `NULL` checks in `vioapic_read()`/`vioapic_write()`), Xen remains alive and handles or rejects the access without a Ring -1 fault.

- **Duplicate search:**
  - `git log -L` in newest upstream `/srv/qubes-lab/repos/xen` (HEAD `119f9b8f47`, `dev-qubes`): `vioapic.c:146-147` and `359-360` were last touched by `9f44b08f7d` (`x86/vioapic: introduce support for multiple vIO APICS`), and `intercept.c:23-41` was last touched by `ed907a0214` / `276da2785e`; still unpatched at `119f9b8f47`.
  - `xsa-history.tsv`: lists `-` for `vioapic.c` (`XSA-112` touched `intercept.c`, later regressed by `276da2785e`).
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of XSA-549 / CVE-2026-142566**, tracker Advisory 45 (`02/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash`), and chunk `XF44-0039` (`LEAD X44-0039-01`). Upstream published `xsa549.patch` changing `hvm_mmio_accept()` to return `false`, which is not yet present in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), or `dev-qubes` (`119f9b8f47`).

- **Other tree (`r43`):**
  Yes. `diff -u` between `r43` and `r44` shows identical code in `vioapic_read()`, `vioapic_write()`, `addr_vioapic()`, and `hvm_mmio_accept()`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_read -k 10`: checked `vioapic_write` (same bug, included in this lead), `vioapic_read_indirect` (called only after lookup), `vlapic_mmio_read` (`vlapic.c:621-653`, uses `vcpu_vlapic(v)` directly and bounds `offset <= APIC_TDCR + 3`, no NULL lookup), `vpic_ioport_read` (`vpic.c:333`, port I/O uses `hvm_portio_accept` which checks full range), `vpci_portio_read` (port I/O).
  - `xenidx.py query --tree r44 "MMIO read or write handler assumes range lookup returns non-NULL with ASSERT" -k 10`: checked `subpage_mmio_read`/`subpage_mmio_write` (`hvm/mmio.c:27-102`, handle invalid MFN / NULL map safely), `hvm_mmio_read`/`hvm_mmio_write` (dispatchers), `msix_read`/`msix_write` (`drivers/vpci/msix.c:478-493`, return `X86EMUL_RETRY` when `msix_find()` returns `NULL`), and `hpet_read`/`hpet_write` (`hvm/hpet.c`, use `vcpu_vhpet(v)` and mask `addr &= HPET_MMAP_SIZE - 1`). Only `vioapic_read()`/`vioapic_write()` dereference a `NULL` pointer on straddling MMIO.

- **Optional features / modes / parameters:**
  - HVM mode (`X86_EMU_IOAPIC`): enabled by default for PCI-assigned qubes (`sys-net`, `sys-usb`) via `qubes-core-admin/qubes/vm/qubesvm.py:261-263` (`_default_virt_mode` returns `"hvm"`) and `tools/libs/light/libxl_x86.c:11` (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`). Guest cannot enable `X86_EMU_IOAPIC` on a PVH domU.
  - `# CONFIG_DEBUG is not set`: Qubes Xen `xen/.config`, guest cannot change it; debug builds also panic on `ASSERT(vioapic)`.

- **Ratings:**
  - `defect: high` — deterministic Ring -1 NULL pointer dereference crashing the Xen host on a single guest instruction, missing `NULL` handling in `vioapic_read`/`vioapic_write` paired with `hvm_mmio_accept` returning `1` after `domain_crash()`.
  - `trigger under Qubes defaults: high` — reachable directly from any HVM qube (`sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs) with default config; already tracked as XSA-549 / Advisory 45 / `LEAD X44-0039-01` (still unpatched in `r44` and `r43`).

---

## LEAD X44-0050-02 | xen/arch/x86/hvm/vioapic.c:258 | AB-BA spinlock deadlock between `d->arch.hvm.irq_lock` and `pl_time->vrtc.lock` / `pl_time->vhpet.lock` via `vlapic_adjust_i8259_target()`

- **Path from attacker to the line:**
  - **Lock order A (`irq_lock` -> `vpit->lock` / `vrtc.lock` / `vhpet.lock`), e.g. on vCPU 0:**
    1. HVM guest executes an MMIO write to vIO-APIC `VIOAPIC_REG_WINDOW` (`0xfec00010`) with `ioregsel = 0x10` or `0x11` (RTE 0, `gsi == 0`).
    2. `vioapic_write()` (`vioapic.c:369`) -> `vioapic_write_indirect()` (`vioapic.c:346`) -> `vioapic_write_redirent()` (`vioapic.c:214`).
    3. `vioapic_write_redirent()` acquires `spin_lock(&d->arch.hvm.irq_lock)` (`vioapic.c:233`).
    4. Because `gsi == 0`, line 258 calls `vlapic_adjust_i8259_target(d)` (`xen/arch/x86/hvm/vlapic.c:1313-1331`) **while still holding `d->arch.hvm.irq_lock`**.
    5. When the new target vCPU `v` differs from `d->arch.hvm.i8259_target`, `vlapic_adjust_i8259_target()` (`vlapic.c:1330`) calls `pt_adjust_global_vcpu_target(v)` (`xen/arch/x86/hvm/vpt.c:611-636`).
    6. `pt_adjust_global_vcpu_target()` acquires `spin_lock(&vpit->lock)` (`vpt.c:622`), `spin_lock(&pl_time->vrtc.lock)` (`vpt.c:628`), and `write_lock(&pl_time->vhpet.lock)` (`vpt.c:632`).
  - **Lock order B1 (`vrtc.lock` -> `irq_lock`), on vCPU 1 (or via `TIMER_SOFTIRQ` on another pCPU):**
    1. HVM guest executes port I/O on CMOS ports `0x70`/`0x71` (`handle_rtc_io()` -> `rtc_ioport_write()` at `xen/arch/x86/hvm/rtc.c:478` writing `RTC_REG_B`, or `rtc_ioport_read()` at `rtc.c:657` reading `RTC_REG_C`), OR Xen's periodic timer callbacks `rtc_update_timer2()` (`rtc.c:237`) / `rtc_alarm_cb()` (`rtc.c:462`) fire on another pCPU.
    2. These functions acquire `spin_lock(&s->lock)` (`&d->arch.hvm.pl_time->vrtc.lock`, see `rtc.c:43`).
    3. While holding `vrtc.lock`, `rtc_ioport_write()` / timer callbacks call `rtc_update_irq(s)` (`rtc.c:62-79`), which calls `hvm_isa_irq_deassert(vrtc_domain(s), RTC_IRQ)` (`rtc.c:77`) and `hvm_isa_irq_assert(vrtc_domain(s), RTC_IRQ, NULL)` (`rtc.c:78`), and `rtc_ioport_read()` (`RTC_REG_C`, `rtc.c:692`) calls `hvm_isa_irq_deassert(d, RTC_IRQ)`.
    4. `hvm_isa_irq_deassert()` (`xen/arch/x86/hvm/irq.c:236`) and `hvm_isa_irq_assert()` (`irq.c:214`) acquire `spin_lock(&d->arch.hvm.irq_lock)`.
  - **Lock order B2 (`vhpet.lock` -> `irq_lock`), on vCPU 1:**
    1. HVM guest writes `HPET_STATUS` via HPET MMIO (`0xfed00020`) while a level-triggered HPET timer bit is active in `h->hpet.isr`.
    2. `hpet_write()` (`xen/arch/x86/hvm/hpet.c:369`) acquires `write_lock(&h->lock)` (`&d->arch.hvm.pl_time->vhpet.lock`, see `hpet.c:20`).
    3. While holding `vhpet.lock`, line 431 calls `hvm_ioapic_deassert(v->domain, timer_int_route(h, i))`, which acquires `spin_lock(&d->arch.hvm.irq_lock)` (`irq.c:69`).

- **What the attacker controls and what goes wrong:**
  An HVM guest controls RTE 0 (`delivery_mode = dest_ExtINT`, `mask = 0`, toggling `dest_id` between vCPU 0's APIC ID and vCPU 1's APIC ID while both vCPUs' LAPICs are enabled with `LVT0` masked, which makes `__vlapic_accept_pic_intr()` at `vlapic.c:1286-1290` switch `d->arch.hvm.i8259_target` on every RTE 0 write), and simultaneously controls CMOS port `0x70`/`0x71` writes to `RTC_REG_B` (once `RTC_UF`/`RTC_PF`/`RTC_AF` is set in `RTC_REG_C`, every `RTC_REG_B` write calls `rtc_update_irq()` because `rtc_mode_is(s, no_ack)` is unconditionally true at `rtc.c:56` and `RTC_REG_B` writes do not clear `RTC_REG_C`) or HPET `HPET_STATUS` MMIO writes.
  ```c
  /* xen/arch/x86/hvm/vioapic.c:233-260 */
      spin_lock(&d->arch.hvm.irq_lock);
      ...
      *pent = ent;

      if ( gsi == 0 )
      {
          vlapic_adjust_i8259_target(d);
      }
      ...
      spin_unlock(&d->arch.hvm.irq_lock);
  ```
  ```c
  /* xen/arch/x86/hvm/vpt.c:622-635 (called from vlapic_adjust_i8259_target) */
      spin_lock(&vpit->lock);
      pt_adjust_vcpu(&vpit->pt0, v);
      spin_unlock(&vpit->lock);

      pl_time = v->domain->arch.hvm.pl_time;

      spin_lock(&pl_time->vrtc.lock);
      pt_adjust_vcpu(&pl_time->vrtc.pt, v);
      spin_unlock(&pl_time->vrtc.lock);

      write_lock(&pl_time->vhpet.lock);
      for ( i = 0; i < HPET_TIMER_NUM; i++ )
          pt_adjust_vcpu(&pl_time->vhpet.pt[i], v);
      write_unlock(&pl_time->vhpet.lock);
  ```
  ```c
  /* xen/arch/x86/hvm/rtc.c:62-79 (called under spin_lock(&s->lock) == vrtc.lock) */
  static void rtc_update_irq(RTCState *s)
  {
      ASSERT(spin_is_locked(&s->lock));
      ...
      s->hw.cmos_data[RTC_REG_C] |= RTC_IRQF;
      if ( rtc_mode_is(s, no_ack) )
          hvm_isa_irq_deassert(vrtc_domain(s), RTC_IRQ);
      hvm_isa_irq_assert(vrtc_domain(s), RTC_IRQ, NULL);
  }
  ```
  Consequences:
  - (`shown`) Two pCPUs enter an AB-BA spinlock deadlock in Ring -1: pCPU A holds `d->arch.hvm.irq_lock` and spins forever on `pl_time->vrtc.lock` (or `pl_time->vhpet.lock`), while pCPU B holds `pl_time->vrtc.lock` (or `pl_time->vhpet.lock`) and spins forever on `d->arch.hvm.irq_lock`. (By contrast, the other runtime caller `vlapic_reg_write()` at `vlapic.c:883` calls `vlapic_adjust_i8259_target()` without holding `irq_lock`.)
  - (`inferred`) Because Xen hypervisor spinlocks are non-preemptible, both pCPUs lock up permanently in Ring -1, triggering the Xen NMI watchdog panic (host crash) when enabled, or permanently hanging two host pCPUs and any dom0/scheduler/teardown path touching those pCPUs or `irq_lock`.

- **Preconditions under Qubes defaults:**
  - Attacker runs kernel-level code in an HVM qube with at least 2 vCPUs (default `vcpus = 2` for Qubes HVM qubes such as `sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs). Even a 1-vCPU HVM guest can race `vioapic_write_redirent` with `rtc_update_timer2` / `rtc_alarm_cb` if the timer fires on a different pCPU after vCPU 0 migrates.
  - Requires `has_vioapic(d)`, `has_vpic(d)`, `has_vpit(d)`, and `has_vrtc(d)` (or `has_vhpet(d)` with `HVM_PARAM_HPET_ENABLED=1`), all enabled by default on every HVM qube.
  - Note: in `vlapic_adjust_i8259_target()` (`vlapic.c:1317`), `if ( !has_vpic(d) ) return;`, and in `pt_adjust_global_vcpu_target()` (`vpt.c:617`), `if ( !v || !has_vpit(v->domain) ) return;`. Both are true on HVM domUs.
  - Nothing could not be established on reachability; every lock identity and call edge is verified in source.

- **Decisive observation for a lab test:**
  On an unpatched Xen host (`r44` or `r43`, release or debug build — and on a `CONFIG_DEBUG_LOCKS=y` build Xen's `check_lock()` lock-order validator would also flag the inversion immediately), a 2-vCPU HVM guest toggling vIO-APIC RTE 0 `dest_id` between vCPU 0 and vCPU 1 on one vCPU while writing `RTC_REG_B` (with `RTC_UIE` set after 1 second so `RTC_UF` is latched in `RTC_REG_C`) on the other vCPU permanently stalls both pCPUs inside `_spin_lock()` in `pt_adjust_global_vcpu_target()` and `hvm_isa_irq_deassert()`, followed by a Xen watchdog panic or unkillable pCPU lockup visible on the Xen serial console (`xl debug-keys d`). Moving `vlapic_adjust_i8259_target(d)` after `spin_unlock(&d->arch.hvm.irq_lock)` eliminates the deadlock.

- **Duplicate search:**
  - `git log -L 254,272:xen/arch/x86/hvm/vioapic.c` in `/srv/qubes-lab/repos/xen` (`119f9b8f47`): last touched by `6f59dc1296` / `3ae469af8e` / `603ad88fe8` (`pvh/dom0: fix deadlock in GSI mapping`, which moved `vioapic_hwdom_map_gsi` outside `irq_lock` but left `vlapic_adjust_i8259_target(d)` inside `irq_lock`); still unpatched at `119f9b8f47`.
  - `xsa-history.tsv`: `-` for `vioapic.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no existing report or lead found** for `vlapic_adjust_i8259_target` / `pt_adjust_global_vcpu_target` / `vrtc.lock` / `vhpet.lock` deadlock (`XF44-0029` checked `emul-i8254.c` only and did not trace `vioapic_write_redirent` -> `vrtc.lock`/`vhpet.lock` <-> `irq_lock`).

- **Other tree (`r43`):**
  Yes. `vioapic.c`, `rtc.c`, `hpet.c`, `vlapic_adjust_i8259_target()`, and `pt_adjust_global_vcpu_target()` are identical on the deadlock paths in `r43`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_write_redirent -k 10`: checked `vioapic_write_indirect`, `vioapic_write`, `vioapic_irq_positive_edge`, `vioapic_deliver`, `vpic_ioport_write` (`vpic.c:185-331`, holds `irq_lock` via `vpic_lock` but never calls `vlapic_adjust_i8259_target` or timer locks), `ioapic_guest_write` (PV dom0 only).
  - `xenidx.py query --tree r44 "spinlock held while calling function that acquires another device lock causing AB-BA deadlock" -k 10`: returned lock primitives (`spin_lock`, `check_lock`, `pcidevs_lock`, `sched_spin_lock_double`); additionally checked all callers of `vlapic_adjust_i8259_target()` (`vlapic.c:883` and `vlapic.c:1671`): neither holds `irq_lock`. Also checked `hvm_domain_irq` / `irq_lock` in `emul-i8254.c` (none: `vpit->lock` does not call `irq_lock`, so the AB-BA cycles are specifically `irq_lock <-> vrtc.lock` and `irq_lock <-> vhpet.lock`).

- **Optional features / modes / parameters:**
  - `virt_mode = "hvm"` (`X86_EMU_ALL & ~X86_EMU_VPCI`, includes `IOAPIC`, `PIC`, `PIT`, `RTC`, `HPET`): default for PCI-assigned qubes (`sys-net`, `sys-usb`) in `qubes-core-admin/qubes/vm/qubesvm.py:261-263` and `tools/libs/light/libxl_x86.c:11`; guest cannot change.
  - `vcpus = 2`: default in `qubes-core-admin/qubes/vm/qubesvm.py:903` (`default_with_template("vcpus", 2, active=False)`); guest cannot change.
  - `HVM_PARAM_HPET_ENABLED = 1` (for the secondary HPET deadlock variant): default `true` in `tools/libs/light/libxl_create.c:359` and `xen/arch/x86/hvm/hpet.c:746`; guest cannot change (and the primary RTC variant does not depend on HPET).

- **Ratings:**
  - `defect: high` — clear, textbook AB-BA spinlock ordering inversion in Ring -1 between `d->arch.hvm.irq_lock` and both `pl_time->vrtc.lock` and `pl_time->vhpet.lock`, directly causing permanent pCPU lockup / host watchdog panic.
  - `trigger under Qubes defaults: high` — deterministically triggerable from any default 2-vCPU HVM qube (`sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs) with no special config or privileges.

---

## LEAD X44-0050-03 | xen/arch/x86/hvm/vioapic.c:652 | Unlocked `vioapic_reset()` zeroes `vioapic->domain` (`NULL`) during stubdom-triggered `hvm_s3_suspend()`, racing with RTC timers / PCI passthrough softirq to crash Xen

- **Path from attacker to the line:**
  - **Writer path (compromised PV stub domain, 1 vCPU suffices):**
    1. Stub domain invokes `HYPERVISOR_hvm_op(HVMOP_set_param, { .domid = target_hvm, .index = HVM_PARAM_ACPI_S_STATE, .value = 3 })`.
    2. `do_hvm_op()` -> `hvm_set_param()` (`xen/arch/x86/hvm/hvm.c:4211`) -> `hvm_allow_set_param()` (`hvm.c:4130-4209`): `xsm_hvm_param(XSM_TARGET, d, HVMOP_set_param)` succeeds because `current->domain->target == d` (`xen/include/xsm/dummy.h:548-553`), and `case HVM_PARAM_ACPI_S_STATE:` (`hvm.c:4177-4182`) only rejects `d == current->domain`, so it returns `0` for the stub domain.
    3. `hvm_set_param()` (`hvm.c:4276`) calls `hvm_s3_suspend(d)` (`hvm.c:4040-4074`).
    4. `hvm_s3_suspend(d)` calls `domain_pause(d)` (which only pauses `d`'s vCPUs) and `domain_lock(d)` (NOT `d->arch.hvm.irq_lock`), then calls `vioapic_reset(d)` (`hvm.c:4065`) **before** `rtc_reset(d)` (`hvm.c:4067`) and while `HVM_DPCI_SOFTIRQ` remains active.
  - **Concurrent reader path (runs on another pCPU even while `d` is paused and even with a default 1-vCPU stubdom):**
    - **Path R1 (RTC Xen timer softirq, any HVM qube):** `rtc_update_timer2()` (`xen/arch/x86/hvm/rtc.c:233-246`) or `rtc_alarm_cb()` (`rtc.c:458-470`) fires in `TIMER_SOFTIRQ` on another pCPU before `rtc_reset(d)` stops it at `hvm.c:4067` -> `rtc_update_irq()` (`rtc.c:78`) -> `hvm_isa_irq_assert(d, RTC_IRQ, NULL)` (`irq.c:214`, acquires `irq_lock`) -> `assert_irq()` -> `assert_gsi()` -> `vioapic_irq_positive_edge(d, 8)` (`vioapic.c:489-519`) -> `vioapic_deliver(vioapic, 8)` (`vioapic.c:412-487`).
    - **Path R2 (PCI passthrough softirq, driver domains `sys-net` / `sys-usb`):** `hvm_dirq_assist()` (`xen/drivers/passthrough/x86/hvm.c:867`, `HVM_DPCI_SOFTIRQ`) fires on another pCPU -> `hvm_pci_intx_assert()` -> `assert_gsi()` -> `vioapic_irq_positive_edge()` -> `vioapic_deliver()`.
    - **Path R3 (non-default >=2-vCPU stubdom):** second stubdom vCPU concurrently calls `XEN_DMOP_set_isa_irq_level` / `XEN_DMOP_set_pci_intx_level` -> `vioapic_irq_positive_edge()`, or `HVM_PARAM_ACPI_S_STATE = 0` (`hvm_s3_resume()`, which omits `domain_lock(d)` and unpauses `d` mid-reset).

- **What the attacker controls and what goes wrong:**
  A compromised stub domain controls when (and how often, via `S3 -> S0` cycles) `vioapic_reset(d)` runs on its target HVM domain while the target guest has an unmasked RTC pin (pin 8) or passed-through PCI INTx pin. Inside `vioapic_reset()` (`vioapic.c:646-670`), no lock (`d->arch.hvm.irq_lock`) is acquired, and `memset()` zeroes `vioapic->domain`, `vioapic->nr_pins`, `vioapic->base_gsi`, and `vioapic->base_address` before the 48-iteration pin initialization loop:
  ```c
  /* xen/arch/x86/hvm/vioapic.c:646-670 */
      for ( i = 0; i < d->arch.hvm.nr_vioapics; i++ )
      {
          struct hvm_vioapic *vioapic = domain_vioapic(d, i);
          unsigned int nr_pins = vioapic->nr_pins, base_gsi = vioapic->base_gsi;
          unsigned int pin;

          memset(vioapic, 0, offsetof(typeof(*vioapic), redirtbl));
          for ( pin = 0; pin < nr_pins; pin++ )
              vioapic->redirtbl[pin] = (union vioapic_redir_entry){ .fields.mask = 1 };

          if ( !is_hardware_domain(d) )
          {
              ASSERT(!i && !base_gsi);
              vioapic->base_address = VIOAPIC_DEFAULT_BASE_ADDRESS;
              vioapic->id = 0;
          }
          ...
          vioapic->base_gsi = base_gsi;
          vioapic->nr_pins = nr_pins;
          vioapic->domain = d;
      }
  ```
  ```c
  /* xen/arch/x86/hvm/vioapic.c:412-437 (called under irq_lock from vioapic_irq_positive_edge) */
  static void vioapic_deliver(struct hvm_vioapic *vioapic, unsigned int pin)
  {
      ...
      struct domain *d = vioapic_domain(vioapic);
      ...
      ASSERT(spin_is_locked(&d->arch.hvm.irq_lock));
      ...
      case dest_LowestPrio:
          struct vlapic *lapic0 = vcpu_vlapic(d->vcpu[0]);
  ```
  Consequences:
  - (`shown`) If `vioapic_irq_positive_edge()` passes `gsi_vioapic()` and the `ent->fields.mask` check before `vioapic_reset()` masks that pin, and `vioapic_reset()` executes `memset()` at line 652 before `vioapic_deliver()` reads `vioapic_domain(vioapic)` at line 419, then `d` is `NULL`. `vioapic_deliver()` dereferences `d->vcpu` (at line 436 for `dest_LowestPrio`, line 461 for `dest_Fixed`, or line 474 for `dest_NMI`), causing a Ring -1 NULL pointer dereference and Xen host panic (and in debug builds also at line 424 `ASSERT(spin_is_locked(&d->arch.hvm.irq_lock))`).
  - (`shown`) If `vioapic_reset()` executes line 652 (`vioapic->nr_pins = 0`) just before `gsi_vioapic()` runs in `vioapic_irq_positive_edge()`, `gsi_vioapic()` returns `NULL`, hitting `ASSERT_UNREACHABLE()` at `vioapic.c:497` in debug builds.
  - (`shown`) Even if `hvm_s3_resume()` is serialized with `domain_lock(d)` (as in `EXP-U19-03`'s patch), Paths R1 and R2 still race `vioapic_reset()` on a default 1-vCPU stub domain because `vioapic_reset()` runs before `rtc_reset()` and without `d->arch.hvm.irq_lock`.

- **Preconditions under Qubes defaults:**
  - Attacker controls a PV stub domain (compromised QEMU in `<qube>-dm`) targeting an HVM qube (default for `sys-net`, `sys-usb`, and any HVM qube).
  - For Path R1: target HVM guest has RTC pin 8 unmasked and RTC update/alarm timer enabled (`RTC_UIE`/`RTC_AIE`), and the timer fires on a pCPU other than the stubdom's pCPU during the `vioapic_reset()` `memset`..restore window.
  - For Path R2: target HVM qube is a driver domain with a passed-through PCI device using INTx (`sys-net`/`sys-usb`) whose pin is unmasked and fires a physical IRQ (`HVM_DPCI_SOFTIRQ`) on another pCPU during the `vioapic_reset()` window.
  - Because `hvm_s3_suspend()` resets the target HVM vCPUs, a stubdom acting alone without a cooperating HVM guest gets one race attempt per guest boot/re-unmask cycle (or repeated attempts if both the HVM guest and its stubdom are compromised, or as the guest reboots).
  - Could not establish exact race hit probability on real hardware without live testing (the window spans 48 64-bit stores in `vioapic_reset`).

- **Decisive observation for a lab test:**
  On an unpatched Xen host with an HVM qube whose IOAPIC pin 8 (RTC) or PCI INTx pin is unmasked and actively asserting from `rtc_update_timer2` / `hvm_dirq_assist` on pCPU 1 while its 1-vCPU PV stubdom calls `HVMOP_set_param(target, HVM_PARAM_ACPI_S_STATE, 3)` on pCPU 0, Xen hits a fatal Ring -1 NULL pointer dereference in `vioapic_deliver()` (at `d->vcpu` when `vioapic->domain == NULL`) or `ASSERT_UNREACHABLE()` at `vioapic.c:497` in debug builds. Acquiring `d->arch.hvm.irq_lock` around `vioapic_reset()` (and avoiding zeroing invariant fields `domain`, `nr_pins`, `base_gsi`) eliminates the race.

- **Duplicate search:**
  - `git log -L 646,671:xen/arch/x86/hvm/vioapic.c` in `/srv/qubes-lab/repos/xen` (`119f9b8f47`): last touched by `d218fb1188` (`x86/vIO-APIC: make use of xmalloc_flex_struct()`); still unpatched at `119f9b8f47`.
  - `xsa-history.tsv`: `-` for `vioapic.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **partially overlaps `EXP-U19-03`**, which only identified the `hvm_s3_resume()` missing `domain_lock(d)` path (requiring a non-default >=2-vCPU stubdom) and patched only `hvm_s3_resume()`. `EXP-U19-03` did **not** identify or fix the `vioapic_reset()` missing `irq_lock` / `memset` race against `rtc_update_timer2` (`rtc_reset` is called after `vioapic_reset` at `hvm.c:4067`) and `hvm_dirq_assist` (`HVM_DPCI_SOFTIRQ`), which works with a default 1-vCPU Qubes stubdom.

- **Other tree (`r43`):**
  Yes. `vioapic_reset()` (`vioapic.c:637-672`) and `hvm_s3_suspend()` (`hvm.c:4077-4111`) are identical in `r43` (same call order: `vioapic_reset` before `rtc_reset`, no `irq_lock`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_reset -k 10`: checked `vpic_reset` (`vpic.c:482-498`, also called from `hvm_s3_suspend` without `irq_lock` and uses `memset`, but `struct hvm_hw_vpic` contains no pointers since `vpic_domain` uses `container_of`), `vlapic_reset` (`vlapic.c:1466-1479`, does not `memset` a `domain`/`vcpu` pointer), `vioapic_init`, `vioapic_deinit`, `vioapic_free`, `ioapic_save`.
  - `xenidx.py query --tree r44 "reset function zeroes struct fields including domain pointer without holding irq_lock" -k 10`: checked `arch_domain_soft_reset` / `domain_soft_reset` (dom0-only `XEN_DOMCTL_soft_reset`), `vcpu_reset` (does not clear `v->domain`). No other emulated device reset zeroes a stored `domain` pointer without locking.

- **Optional features / modes / parameters:**
  - HVM qube with PV Linux stub domain: default for all HVM qubes (`sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs) in `qubes-core-admin/templates/libvirt/xen.xml:196-197`.
  - Stubdom vCPU count: `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`); Paths R1 and R2 work with 1 vCPU; guest/stubdom cannot increase stubdom vCPUs.
  - XSM: `# CONFIG_XSM is not set` (`xen/.config`), so dummy policy `XSM_TARGET` allows stubdom `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)`; guest cannot change XSM.

- **Ratings:**
  - `defect: high` — unlocked `memset()` overwrites a live `vioapic->domain` pointer with `NULL` while asynchronous IRQ delivery paths (`TIMER_SOFTIRQ`, `HVM_DPCI_SOFTIRQ`) actively dereference it under `irq_lock`.
  - `trigger under Qubes defaults: medium` — reachable by a default 1-vCPU PV stubdom on any HVM qube (`sys-net`, `sys-usb`, HVM AppVMs), but requires winning a narrow race window (`vioapic_reset` `memset` vs. concurrent RTC/PCI IRQ on another pCPU) and resets target vCPUs per attempt.

---

## LEAD X44-0050-04 | xen/arch/x86/hvm/vioapic.c:506 | Missing `array_index_nospec()` on `vioapic->redirtbl[pin]` in `vioapic_irq_positive_edge()` (Spectre v1)

- **Path from attacker to the line:**
  1. Unprivileged HVM guest invokes `HYPERVISOR_hvm_op(HVMOP_set_param, { .domid = DOMID_SELF, .index = HVM_PARAM_CALLBACK_IRQ, .value = (HVM_PARAM_CALLBACK_TYPE_GSI << 56) | gsi })`, with guest-controlled `uint8_t gsi` (`0..255`).
  2. `hvm_set_param()` (`xen/arch/x86/hvm/hvm.c:4227`) calls `hvm_set_callback_via(d, value)` (`xen/arch/x86/hvm/irq.c:418-485`).
  3. `hvm_set_callback_via()` acquires `spin_lock(&d->arch.hvm.irq_lock)` (`irq.c:434`), executing `block_lock_speculation()` (`lfence`) **before** extracting `gsi` at line 461.
  4. Line 461 sets `gsi = (uint8_t)via` (`0..255`), checks `if ( (gsi == 0) || (gsi >= hvm_irq->nr_gsis) )` (`irq.c:462`, no `nospec`), checks `hvm_irq->callback_via_asserted && (hvm_irq->gsi_assert_count[gsi]++ == 0)` (`irq.c:464-465`, also without `array_index_nospec`), and calls `vioapic_irq_positive_edge(d, gsi)` (`irq.c:467`).
  5. `vioapic_irq_positive_edge()` (`vioapic.c:489-519`) calls `gsi_vioapic(d, irq, &pin)` (`vioapic.c:64-88`), which checks `gsi >= vioapic->base_gsi && gsi < vioapic->base_gsi + vioapic->nr_pins` (branch without `nospec`), sets `*pin = gsi - vioapic->base_gsi`, and returns `vioapic`.
  6. Line 506 indexes `ent = &vioapic->redirtbl[pin];` without `array_index_nospec(pin, vioapic->nr_pins)`, and passes `pin` to `vioapic_deliver(vioapic, pin)` (`vioapic.c:512, 517`).

- **What the attacker controls and what goes wrong:**
  The HVM guest controls `uint8_t gsi` (`0..255`, whereas `vioapic->nr_pins == 48` for domU) and whether `callback_via_asserted` is true (by leaving an event-channel upcall pending on vCPU 0). Whereas `vioapic_read_indirect()` (`vioapic.c:126`) and `vioapic_write_redirent()` (`vioapic.c:229`) both wrap `vioapic->redirtbl[...]` indexing in `array_index_nospec(..., vioapic->nr_pins)`, `vioapic_irq_positive_edge()` omits it:
  ```c
  /* xen/arch/x86/hvm/vioapic.c:489-518 */
  void vioapic_irq_positive_edge(struct domain *d, unsigned int irq)
  {
      unsigned int pin = 0; /* See gsi_vioapic */
      struct hvm_vioapic *vioapic = gsi_vioapic(d, irq, &pin);
      union vioapic_redir_entry *ent;

      if ( !vioapic )
      {
          ASSERT_UNREACHABLE();
          return;
      }
      ...
      ent = &vioapic->redirtbl[pin];
      if ( ent->fields.mask )
          return;

      if ( ent->fields.trig_mode == VIOAPIC_EDGE_TRIG )
      {
          vioapic_deliver(vioapic, pin);
      }
  ```
  Consequences:
  - (`shown`) Under speculative branch misprediction of `gsi < 48` (at `irq.c:462` and `vioapic.c:80`), `vioapic->redirtbl[pin]` speculatively loads 8 bytes up to `(255 - 47) * 8 = 1664` bytes past `vioapic->redirtbl[47]` in the Xen heap.
  - (`inferred`) If the out-of-bounds qword has bit 16 (`mask`) clear and a supported `delivery_mode`, `vioapic_deliver()` (`vioapic.c:414-480`) -> `vlapic_set_irq()` (`vlapic.c:159-169`) speculatively uses its low byte (`vector`) as a bit index into `vlapic->regs->data[APIC_TMR]` / `APIC_IRR` (guest-observable cache lines), forming a Spectre v1 information-disclosure gadget leaking adjacent Xen heap bytes. (Note: `XEN_DMOP_set_isa_irq_level` and `XEN_DMOP_set_pci_link_route` do NOT share this speculative path because `hvm_isa_irq_assert` / `hvm_set_pci_link_route` acquire `irq_lock` — which executes `block_lock_speculation()` under `CONFIG_SPECULATIVE_HARDEN_LOCK=y` — after the bounds check.)

- **Preconditions under Qubes defaults:**
  - Attacker runs kernel code in an HVM qube (`sys-net`, `sys-usb`, or HVM AppVM/StandaloneVM; PVH domU fails `has_vioapic(d)` at `irq.c:431`).
  - Host CPU is susceptible to Spectre v1 conditional branch misprediction and `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in Xen (`xen/.config:70`), making the omission an inconsistent hardening gap.
  - Requires `hvm_irq->gsi_assert_count[gsi]` (speculatively read out-of-bounds at `irq.c:465`) to be zero and the out-of-bounds qword at `redirtbl[gsi]` to have bit 16 clear; exact cache-line distinguishability on target hardware was not established without lab measurement.

- **Decisive observation for a lab test:**
  Source/disassembly inspection of `vioapic_irq_positive_edge()` (and `gsi_vioapic()`) in compiled `xen-syms` shows no `cmp`/`sbb`/`and` `array_index_nospec` masking sequence on `pin` before loading `vioapic->redirtbl[pin]`, unlike `vioapic_read_indirect()` and `vioapic_write_redirent()`. In a Spectre v1 microarchitectural test (training the `gsi < 48` branches with valid GSIs then supplying `gsi >= 48`), adding `array_index_nospec()` in `gsi_vioapic()` / `vioapic_irq_positive_edge()` (and in `hvm_set_callback_via()`) eliminates speculative loads past `redirtbl[47]`.

- **Duplicate search:**
  - `git log -L 489,519:xen/arch/x86/hvm/vioapic.c` in `/srv/qubes-lab/repos/xen` (`119f9b8f47`): last touched by `346e7d0f4b` (`x86/vioapic: block speculative out-of-bound accesses`, which hardened `vioapic_read_indirect` and `vioapic_write_redirent` and initialized `pin = 0` here, but omitted `array_index_nospec` on `pin`); still unpatched at `119f9b8f47`.
  - `xsa-history.tsv`: `-` for `vioapic.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **no existing report or lead found** for missing `array_index_nospec` in `vioapic_irq_positive_edge()`.

- **Other tree (`r43`):**
  Yes. `vioapic_irq_positive_edge()`, `gsi_vioapic()`, and `hvm_set_callback_via()` are identical in `r43`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_irq_positive_edge -k 10`: checked `vpic_irq_positive_edge` / `vpic_irq_negative_edge` (`vpic.c:513-547`, index `d->arch.hvm.vpic[!!(irq & 8)]`, bounded to `{0, 1}` without branching), `vioapic_write_redirent` (uses `array_index_nospec`), `vioapic_update_EOI` (loop bounded by `nr_pins`).
  - `xenidx.py query --tree r44 "guest-controlled interrupt or GSI index into array without array_index_nospec" -k 10`: checked `gsi_vioapic` (`vioapic.c:64-88`, hit #7) and its other callers `vioapic_get_mask`/`vioapic_get_vector`/`vioapic_get_trigger_mode` (also omit `array_index_nospec`, though all guest-reachable callers clamp `gsi` via 5-bit HPET mask `< 32` or ISA `< 16`, or are hwdom-only). Also noted `hvm_set_callback_via()` (`irq.c:465`) indexes `hvm_irq->gsi_assert_count[gsi]` without `array_index_nospec` immediately before calling `vioapic_irq_positive_edge(d, gsi)`.

- **Optional features / modes / parameters:**
  - HVM mode (`X86_EMU_IOAPIC | X86_EMU_LAPIC | X86_EMU_PIC`): default for `sys-net`, `sys-usb`, and HVM qubes (`qubesvm.py:261-263`, `libxl_x86.c:11`); guest cannot enable on PVH domU.
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` and `CONFIG_SPECULATIVE_HARDEN_LOCK=y`: enabled in Qubes `xen/.config:70,73`; guest cannot change.

- **Ratings:**
  - `defect: low` — missing `array_index_nospec()` on a guest-controlled `uint8_t` index into `vioapic->redirtbl[]` in a function skipped by commit `346e7d0f4b`, though bounded to a 1664-byte speculative window behind two branch predictions (`irq.c:462` and `vioapic.c:80`) and a speculative zero check on `gsi_assert_count[gsi]`.
  - `trigger under Qubes defaults: low` — reachable from any HVM qube (`sys-net`, `sys-usb`, HVM AppVMs), but practical side-channel leakage is constrained by the multi-branch speculative condition (`gsi_assert_count[gsi] == 0` and out-of-bounds `mask == 0`).

---

## LEAD X44-0050-05 | xen/arch/x86/hvm/vioapic.c:267 | Guest-triggerable `ASSERT(!top_word)` in `vioapic_write_redirent()` on `CONFIG_DEBUG=y` builds (`EXP-U19-04` duplicate + PIRQ path)

- **Path from attacker to the line:**
  - **Path A (IOMMU driver domain, e.g. `sys-net`/`sys-usb` — `EXP-U19-04` path):**
    1. A 2-vCPU HVM driver domain (`is_iommu_enabled(d) == true`) has an unmasked level-triggered pin (`gsi != 0`) with `remote_irr == 1` and `hvm_irq->gsi_assert_count[gsi] > 0`.
    2. vCPU 0 writes LAPIC EOI -> `vlapic_handle_EOI()` (`vlapic.c:467`) -> `vioapic_update_EOI()` (`vioapic.c:521-562`), which clears `ent->fields.remote_irr = 0` (`vioapic.c:542`) and drops `d->arch.hvm.irq_lock` (`vioapic.c:546`) while calling `hvm_dpci_eoi()`.
    3. During that unlock window, vCPU 1 performs a top-word MMIO write (`ioregsel = 0x10 + 2 * pin + 1`, `top_word = 1`) -> `vioapic_write()` (`369`) -> `vioapic_write_indirect()` (`346`) -> `vioapic_write_redirent()` (`214-270`).
    4. vCPU 1 acquires `irq_lock` (`233`), sees `!ent.fields.mask && !ent.fields.remote_irr && hvm_irq->gsi_assert_count[gsi]` (`262-264`), and reaches `ASSERT(!top_word)` (`267`) with `top_word == 1`.
  - **Path B (non-IOMMU deterministic 1-vCPU path when `X86_EMU_USE_PIRQ` is enabled):**
    1. HVM guest with `X86_EMU_USE_PIRQ` (`has_pirq(d) == true`) and vector evtchn callback binds an emulated GSI (`gsi != 0`) via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_GSI)` (`xen/arch/x86/physdev.c:44-110`).
    2. Guest unmasks RTE `gsi` as level-triggered (`remote_irr == 0`). When that GSI asserts, `hvm_pci_intx_assert()` / `hvm_isa_irq_assert()` increments `gsi_assert_count[gsi]` (`0 -> 1`) and calls `assert_gsi()` (`irq.c:26-37`), which sees `hvm_domain_use_pirq(d, pirq) == true`, calls `send_guest_pirq()`, and returns without calling `vioapic_irq_positive_edge()`, leaving `remote_irr == 0`.
    3. Guest then writes the top word (`top_word = 1`) of RTE `gsi` -> `vioapic_write_redirent()` enters lines 262-267 with `top_word == 1` and hits `ASSERT(!top_word)` deterministically on 1 vCPU.

- **What the attacker controls and what goes wrong:**
  The guest controls top-word RTE MMIO writes (`top_word = 1`), LAPIC EOI timing (Path A), or `PHYSDEVOP_map_pirq` GSI binding (Path B).
  ```c
  /* xen/arch/x86/hvm/vioapic.c:262-270 */
      else if ( !ent.fields.mask &&
                !ent.fields.remote_irr &&
                hvm_irq->gsi_assert_count[gsi] )
      {
          /* A top word write should never trigger an interrupt injection. */
          ASSERT(!top_word);
          pent->fields.remote_irr = 1;
          vioapic_deliver(vioapic, idx);
      }
  ```
  Consequences:
  - (`shown`) On `CONFIG_DEBUG=y` Xen builds, `ASSERT(!top_word)` at line 267 fails and panics the Xen hypervisor.
  - (`shown`) On release builds (`# CONFIG_DEBUG is not set`, as shipped by Qubes), `ASSERT(!top_word)` is compiled out; lines 268-269 safely set `remote_irr = 1` and call `vioapic_deliver(vioapic, idx)` under `irq_lock`, and in Path A `vioapic_update_EOI()` re-checks `!ent->fields.remote_irr` at line 552 after reacquiring `irq_lock`, so there is no host crash or double delivery in release builds.

- **Preconditions under Qubes defaults:**
  - Requires a `CONFIG_DEBUG=y` Xen build; Qubes OS ships a release build (`# CONFIG_DEBUG is not set` in `xen/.config`), so this does **not** crash Xen under Qubes defaults.
  - Path A requires an HVM driver domain with PCI passthrough (`is_iommu_enabled(d)`, e.g. `sys-net`/`sys-usb`, default 2 vCPUs).
  - Path B additionally requires `X86_EMU_USE_PIRQ` (`b_info->u.hvm.pirq`), which defaults to `false` for fresh domain creation in `tools/libs/light/libxl_create.c:365` (`r44`) and `libxl_create.c:426` (`r43`) (`true` only on restore `libxl_create.c:2465`).

- **Decisive observation for a lab test:**
  Only on a `CONFIG_DEBUG=y` Xen hypervisor: a 2-vCPU IOMMU-enabled HVM guest racing LAPIC EOI against a top-word RTE write on the same asserted level-triggered pin (or a 1-vCPU `pirq`-enabled HVM guest binding a GSI with `MAP_PIRQ_TYPE_GSI` and writing its RTE top word while asserted) triggers `Assertion '!top_word' failed at arch/x86/hvm/vioapic.c:267`. On a `# CONFIG_DEBUG is not set` build, Xen does not crash.

- **Duplicate search:**
  - `git log -L 254,272:xen/arch/x86/hvm/vioapic.c` in `/srv/qubes-lab/repos/xen` (`119f9b8f47`): `ASSERT(!top_word)` was added in `6f59dc1296` (`x86/vioapic: top word redir entry writes don't trigger interrupts`); still unpatched at `119f9b8f47`.
  - `xsa-history.tsv`: `-` for `vioapic.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate of `EXP-U19-04`** (Path A documented and downgraded to `[bug:low]` tracker-only in `EXP-U19-ver/SUMMARY.md:14`; Path B via `MAP_PIRQ_TYPE_GSI` was not noted in `EXP-U19-04`).

- **Other tree (`r43`):**
  Yes. `vioapic_write_redirent()` (`vioapic.c:263-271`) and `vioapic_update_EOI()` (`vioapic.c:545-558`) are identical in `r43`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vioapic.c:vioapic_write_redirent -k 10` and `xenidx.py query --tree r44 "ASSERT on interrupt injection or top word write after lock dropped during EOI" -k 10`: checked `vioapic_write_redirent:284-285` (`ASSERT(prev_level)` / `ASSERT(!top_word)` — verified unreachable in domU because `gsi == 0` never gets `remote_irr = 1` and non-zero pins clear `remote_irr` when switched to edge), `vioapic_update_EOI:527` (`ASSERT(has_vioapic(d))` — unreachable because PVH domU never sets `APIC_TMR`), and `hvm_pirq_eoi` (`drivers/passthrough/x86/hvm.c:891-913`, checked `desc_guest_eoi` guards `pirq->masked`).

- **Optional features / modes / parameters:**
  - `CONFIG_DEBUG`: `# CONFIG_DEBUG is not set` in Qubes `xen/.config`; guest cannot change it.
  - `is_iommu_enabled(d)` (Path A): enabled by default for `sys-net` / `sys-usb` (`qubesvm.py:261-263`); guest cannot change it.
  - `X86_EMU_USE_PIRQ` (Path B): `libxl_create.c:365` defaults `b_info->u.hvm.pirq` to `false` on new domain creation (`true` on restore at `libxl_create.c:2465`); guest cannot change it.

- **Ratings:**
  - `defect: medium` — broken invariant in `vioapic_write_redirent()` (`ASSERT(!top_word)` violated both by `vioapic_update_EOI()`'s `irq_lock` drop and by `X86_EMU_USE_PIRQ` GSI delivery), causing a hypervisor panic on debug builds.
  - `trigger under Qubes defaults: low` — Qubes ships `# CONFIG_DEBUG is not set`, so the `ASSERT` is compiled out and produces no host crash under Qubes defaults (non-crashing spurious virtual interrupt delivery to the guest itself).
