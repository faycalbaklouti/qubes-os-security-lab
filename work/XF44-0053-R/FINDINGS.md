# Findings — X44-0053 (`xen/arch/x86/hvm/vlapic.c:1-1479`, r44)

## LEAD X44-0053R-01 | xen/arch/x86/hvm/vlapic.c:1330 | ABBA spinlock deadlock between irq_lock and vrtc.lock/vhpet.lock via vlapic_adjust_i8259_target

- **Path from attacker to line:**
  - Path A (`irq_lock` -> `vrtc.lock` / `vhpet.lock`): HVM guest MMIO write to vIOAPIC window -> `vioapic_write` -> `vioapic_write_indirect` -> `vioapic_write_redirent` (`xen/arch/x86/hvm/vioapic.c:233`, acquires `spin_lock(&d->arch.hvm.irq_lock)`) -> for `gsi == 0`, calls `vlapic_adjust_i8259_target(d)` (`vioapic.c:258`) -> `vlapic_adjust_i8259_target` (`xen/arch/x86/hvm/vlapic.c:1327-1330`) calls `pt_adjust_global_vcpu_target(v)` -> `pt_adjust_global_vcpu_target` (`xen/arch/x86/hvm/vpt.c:622,628,632`) acquires `vpit->lock`, `pl_time->vrtc.lock`, and `write_lock(&pl_time->vhpet.lock)`.
  - Path B1 (`vrtc.lock` -> `irq_lock`): HVM guest PIO access to CMOS ports `0x70`/`0x71` -> `handle_rtc_io` -> `rtc_ioport_read` (`xen/arch/x86/hvm/rtc.c:657,692`) or `rtc_ioport_write` (`rtc.c:478,553`) -> `rtc_update_irq` (`rtc.c:77-78`) — or Xen timer callbacks `rtc_update_timer2` (`rtc.c:237,242`) / `rtc_alarm_cb` (`rtc.c:462,466`) — holds `pl_time->vrtc.lock` while calling `hvm_isa_irq_deassert` / `hvm_isa_irq_assert` (`xen/arch/x86/hvm/irq.c:214,236`), which acquire `spin_lock(&d->arch.hvm.irq_lock)`.
  - Path B2 (`vhpet.lock` -> `irq_lock`): HVM guest MMIO write to `HPET_STATUS` -> `hpet_write` (`xen/arch/x86/hvm/hpet.c:369,431`, holds `write_lock(&h->lock)` = `pl_time->vhpet.lock`) -> `hvm_ioapic_deassert` (`xen/arch/x86/hvm/irq.c:69`), which acquires `spin_lock(&d->arch.hvm.irq_lock)`.
  - Unlocked caller path: HVM guest `APIC_LVT0` write -> `vlapic_reg_write` (`vlapic.c:883`) calls `vlapic_adjust_i8259_target(v->domain)` without `d->arch.hvm.irq_lock`.

- **Attacker control and failure mechanics:**
  An HVM guest controls both vIOAPIC redirection entry 0 (`dest_id`, `delivery_mode`, `mask`) and vRTC/vHPET register accesses on concurrent vCPUs (and `APIC_LVT0`). When `vioapic_write_redirent` changes which vCPU matches `__vlapic_accept_pic_intr`, `vlapic_adjust_i8259_target` calls `pt_adjust_global_vcpu_target` while `d->arch.hvm.irq_lock` is held:
  ```c
  /* xen/arch/x86/hvm/vlapic.c:1326-1331 */
   found:
      if ( d->arch.hvm.i8259_target == v )
          return;
      d->arch.hvm.i8259_target = v;
      pt_adjust_global_vcpu_target(v);
  }
  ```
  ```c
  /* xen/arch/x86/hvm/vioapic.c:233,256-259,272 */
      spin_lock(&d->arch.hvm.irq_lock);
      ...
      if ( gsi == 0 )
      {
          vlapic_adjust_i8259_target(d);
      }
      ...
      spin_unlock(&d->arch.hvm.irq_lock);
  ```
  Consequences:
  - (`shown`) ABBA spinlock deadlock between `d->arch.hvm.irq_lock` and `pl_time->vrtc.lock` (or `pl_time->vhpet.lock`): two pCPUs spin indefinitely in Xen ring-0 inside `_spin_lock` / `_write_lock`, causing a pCPU hang and host watchdog panic (host DoS).
  - (`shown`) Concurrent unlocked calls from `vlapic_reg_write` (`vlapic.c:883`) read `domain_vioapic(d, 0)->redirtbl[0]` without `irq_lock` and update `d->arch.hvm.i8259_target` and `pt_adjust_global_vcpu_target(v)` without serialization, which can desynchronize `i8259_target` from global timer `pt->vcpu` pointers.

- **Preconditions under Qubes defaults:**
  - Domain type: HVM qube (e.g. `sys-net`, `sys-usb`, or any HVM AppVM; PVH AppVMs have `has_vpic(d) == false` and return early at `vlapic.c:1317`).
  - Config: standard HVM emulation flags (`has_vpic`, `has_vioapic`, `has_vpit`, `has_vrtc`, `has_vhpet`, `has_vlapic` all enabled) and `>= 2` vCPUs (or 1 vCPU racing an asynchronous vRTC host timer callback on another pCPU).
  - XSM: off by default (dummy policy); all paths are plain guest MMIO/PIO traps requiring no hypercalls or privileges.
  - Could not establish: whether Xen's NMI watchdog is enabled by default on Qubes 4.4 boot command line (determines whether the pCPU spinlock hang escalates to an immediate host panic or leaves pCPUs permanently wedged).

- **Decisive observation for a lab test:**
  On an unpatched Xen host running a 2-vCPU HVM test guest, concurrently driving vIOAPIC pin-0 target switches (changing `i8259_target` between vCPUs) alongside vRTC IRQ status updates or vHPET level-status clears should permanently stall both vCPUs; Xen debug-key CPU stack dumps (`d`) should show one pCPU spinning in `pt_adjust_global_vcpu_target` via `vlapic_adjust_i8259_target` / `vioapic_write_redirent` and another spinning in `hvm_isa_irq_*` (from `rtc.c`) or `hvm_ioapic_deassert` (from `hpet.c`), and a `CONFIG_DEBUG_LOCKS=y` build should report the lock-order inversion directly.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): `git log -L :vlapic_adjust_i8259_target:xen/arch/x86/hvm/vlapic.c` and `git log -L 254,273:xen/arch/x86/hvm/vioapic.c` show `vioapic_write_redirent` still calls `vlapic_adjust_i8259_target(d)` inside `d->arch.hvm.irq_lock` (unpatched).
  - `xsa-history.tsv`: lists XSA-45, XSA-108, XSA-462 for `vlapic.c`; none relate to this deadlock.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate within this review wave** — the same ABBA deadlock was already recorded from other chunks in `work/XV-004` (`X44-0034-01`, `X44-0050-02`, `X44-0064-04`) and `work/XF44-0050/FINDINGS.md`.

- **Comparison with r43:**
  Yes, identical code in `r43`: `vlapic.c:1321-1339` (`vlapic_adjust_i8259_target`), `vioapic.c:234-273` (`vioapic_write_redirent`), `vpt.c:612-637` (`pt_adjust_global_vcpu_target`), `rtc.c:62-79,478,553,657,692`, and `hpet.c:369,431`.

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/hvm/vlapic.c:vlapic_adjust_i8259_target -k 15`: checked `vlapic_accept_pic_intr`, `__vlapic_accept_pic_intr`, `pt_adjust_global_vcpu_target`, `vpic_intack`, `vpic_ack_pending_irq`, `vlapic_init_sipi_one`, `vlapic_do_init`. `pt_adjust_global_vcpu_target` also acquires `vpit->lock`, but `i8254.c` never takes `d->arch.hvm.irq_lock`; `vlapic_do_init` takes `pt_migrate`/`tm_lock` under `domain_lock`, which does not invert because timer code never takes `domain_lock`.
  - `xenidx.py query --tree r44 "adjust timer or interrupt target vcpu while holding irq lock causing lock order inversion" -k 15`: checked `pt_update_irq` (`vpt.c:362` drops `pt_vcpu_lock` before `hvm_isa_irq_*`), `pt_adjust_vcpu` (`vpt.c:587-608`, takes `pt_migrate` and `tm_lock`; `vioapic_get_mask` under `tm_lock` does not take `irq_lock`), and `hvm_pci_intx_assert` (leaf lock). No additional inversion sites found in this chunk.

- **Optional features and Qubes defaults:**
  - HVM mode (`virt_mode == 'hvm'`): default for PCI-passthrough driver domains (`sys-net`, `sys-usb`) and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:10,38-39`); guest cannot change.
  - Emulation flags (`XEN_X86_EMU_ALL & ~XEN_X86_EMU_VPCI`, enabling `vpic`, `vioapic`, `vpit`, `vrtc`, `vhpet`, `vlapic`): libxl default for HVM (`tools/libs/light/libxl_x86.c:11`); guest cannot change.
  - `HVM_PARAM_HPET_ENABLED`: defaults to `true` for HVM in `tools/libs/light/libxl_create.c:359` and set via `libxl_x86.c:418-419` (not disabled by `xen.xml`); guest cannot change (note the vRTC deadlock path does not even require HPET).
  - `vcpus`: defaults to `2` in `qubes-core-admin/qubes/vm/qubesvm.py:899-903` (passed to libvirt in `xen.xml:20`); guest cannot change.
  - Viridian enlightenments: enabled in `xen.xml:83` (`<viridian/>`), not required for this deadlock; guest cannot change.
  - Nested HVM (`xen.xml:25`, off) and vPMU (`vpmu.c:35`, off): not required; guest cannot change.

- **Ratings:**
  - `defect: high` — Clear, unconditional lock-order inversion between `d->arch.hvm.irq_lock` and both `pl_time->vrtc.lock` and `pl_time->vhpet.lock` causing a ring-0 spinlock deadlock.
  - `trigger under Qubes defaults: high` — Reached directly via plain MMIO/PIO writes from any default 2-vCPU HVM qube (including `sys-net` and `sys-usb`).
