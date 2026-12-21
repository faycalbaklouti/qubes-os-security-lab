# Findings: X43-0003 (`r43`, `xen/arch/x86/domain.c:2577-2637`)

## LEAD X43-0003-01 | xen/arch/x86/domain.c:2580 | vcpu_mark_events_pending permanently mutates global dummy_vcpu_info.evtchn_upcall_pending across domains for unregistered vCPUs >= 32

- **Path from attacker to line:**
  1. Unprivileged guest with `max_vcpus > 32` calls hypercall `__HYPERVISOR_event_channel_op(EVTCHNOP_bind_ipi, &bind_ipi)` with `bind_ipi.vcpu >= 32` (for any vCPU `>= XEN_LEGACY_MAX_VCPUS` that has not called `VCPUOP_register_vcpu_info`).
     - `do_event_channel_op()` (`xen/common/event_channel.c:1318-1326`) -> `evtchn_bind_ipi()` (`xen/common/event_channel.c:532-562`): line `539` checks only `domain_vcpu(d, vcpu) == NULL` and binds the new port to `chn->notify_vcpu_id = vcpu` without checking `v->vcpu_info_area.map != &dummy_vcpu_info` or whether `v` is online. (The same state can also be reached via `EVTCHNOP_bind_vcpu` at `xen/common/event_channel.c:1113-1160`, `EVTCHNOP_unmask` at `:1174-1189`, or an interdomain/FIFO event targeting that vCPU.)
  2. During `vcpu_create()` (`xen/common/domain.c:263`), `vcpu_info_reset(v)` (`xen/common/domain.c:126-134`) initialized `v->vcpu_info_area.map` for every `v->vcpu_id >= XEN_LEGACY_MAX_VCPUS` (`32`, `xen/include/public/arch-x86/xen.h:100`) to `&dummy_vcpu_info`, a single host-global `vcpu_info_t` (`xen/common/domain.c:82`).
  3. The guest invokes `__HYPERVISOR_event_channel_op(EVTCHNOP_send, &send)` on that port:
     - `do_event_channel_op()` (`xen/common/event_channel.c:1347-1352`) -> `evtchn_send()` (`xen/common/event_channel.c:811-866`, line `854`) -> `evtchn_port_set_pending(ld, lchn->notify_vcpu_id, lchn)` (`xen/include/xen/event.h:242-248`).
     - For 2-level event channels (default): `evtchn_2l_set_pending(v, evtchn)` (`xen/common/event_2l.c:19-43`, line `39`) -> `vcpu_mark_events_pending(v)` (`xen/arch/x86/domain.c:2578-2590`).
     - For FIFO event channels (if the guest mapped a FIFO control block for that vCPU without calling `VCPUOP_register_vcpu_info`): `evtchn_fifo_set_pending(v, evtchn)` (`xen/common/event_fifo.c:161-319`, line `315`) -> `vcpu_mark_events_pending(v)` (`xen/arch/x86/domain.c:2578-2590`).

- **What the attacker controls and what goes wrong:**
  The attacker controls the target `vcpu_id` (`>= 32`, within `d->max_vcpus`) and whether `VCPUOP_register_vcpu_info` has been called on that vCPU, as well as the timing of `EVTCHNOP_send` / `EVTCHNOP_unmask`.

  In `xen/common/domain.c:82,126-134`:
  ```c
  vcpu_info_t dummy_vcpu_info;
  ...
  void vcpu_info_reset(struct vcpu *v)
  {
      struct domain *d = v->domain;

      v->vcpu_info_area.map =
          ((v->vcpu_id < XEN_LEGACY_MAX_VCPUS)
           ? (vcpu_info_t *)&shared_info(d, vcpu_info[v->vcpu_id])
           : &dummy_vcpu_info);
  }
  ```

  In `xen/arch/x86/domain.c:2578-2590`:
  ```c
  void vcpu_mark_events_pending(struct vcpu *v)
  {
      int already_pending = test_and_set_bit(
          0, (unsigned long *)&vcpu_info(v, evtchn_upcall_pending));

      if ( already_pending )
          return;

      if ( is_hvm_vcpu(v) )
          hvm_assert_evtchn_irq(v);
      else
          vcpu_kick(v);
  }
  ```

  `vcpu_mark_events_pending()` never checks whether `v->vcpu_info_area.map == &dummy_vcpu_info`. Executing `test_and_set_bit(0, ...)` sets bit 0 of the single host-global `dummy_vcpu_info.evtchn_upcall_pending` from `0` to `1`. No guest maps `dummy_vcpu_info`, and no code path in Xen clears `dummy_vcpu_info.evtchn_upcall_pending`, so the bit remains `1` for the lifetime of the host boot even after the mutating domain is destroyed.

  Consequences:
  1. **Host-persistent cross-domain shared-state mutation / 1-bit covert channel (`shown`):** Every domain on the host with `max_vcpus > 32` points its unregistered vCPUs (`vcpu_id >= 32`) at the same global `dummy_vcpu_info` (`xen/common/domain.c:82,133`). Once one domain sets `dummy_vcpu_info.evtchn_upcall_pending = 1`, every other domain with an unregistered vCPU `>= 32` sees `vcpu_info(v, evtchn_upcall_pending) == 1` in Xen's interrupt delivery logic (and unlike PV, `VCPUOP_initialise` at `xen/common/domain.c:1858` allows HVM/PVH vCPUs `>= 32` to boot and run without registering `vcpu_info`).
  2. **Spurious `HVMIRQ_callback_vector` interrupt livelock on another domain's unregistered vCPU `>= 32` (`shown`):** In `xen/arch/x86/hvm/irq.c:529-531`, `hvm_vcpu_has_pending_irq()` checks `(plat->irq->callback_via_type == HVMIRQ_callback_vector) && vcpu_info(v, evtchn_upcall_pending)` and returns `hvm_intack_vector(plat->irq->callback_via.vector)`. `hvm_vcpu_ack_pending_irq()` (`xen/arch/x86/hvm/irq.c:568-569`) leaves `evtchn_upcall_pending` untouched for the guest to clear. Because `dummy_vcpu_info` is not mapped into the victim guest, the victim cannot clear bit 0, so `hvm_vcpu_has_pending_irq()` keeps injecting the callback vector on every VM entry whenever interrupts are enabled on that vCPU.
  3. **Spurious `APIC_SPIV` upcall vector injection on another domain's unregistered vCPU `>= 32` (`shown`):** In `xen/arch/x86/hvm/vlapic.c:852-854`, software-enabling the vLAPIC via `APIC_SPIV` checks `v->arch.hvm.evtchn_upcall_vector && vcpu_info(v, evtchn_upcall_pending)` and calls `vlapic_set_irq(vlapic, v->arch.hvm.evtchn_upcall_vector, 0)` even when no event is pending for that domain.
  4. **Suppressed event-channel notifications on unregistered vCPUs `>= 32` across domains (`shown`):** After `dummy_vcpu_info.evtchn_upcall_pending` bit 0 is set, every subsequent call to `vcpu_mark_events_pending(v)` for any domain's unregistered vCPU `>= 32` observes `already_pending == 1` (`xen/arch/x86/domain.c:2580-2584`) and returns without calling `hvm_assert_evtchn_irq(v)` or `vcpu_kick(v)` (for example, if another domain uses FIFO event channels on a vCPU `>= 32` without registering `vcpu_info`, or receives a 2-level event on a different selector bit).

- **Preconditions under Qubes defaults (and what could not be established):**
  - Requires a domain under the attacker's control to be configured by dom0 with `max_vcpus > 32` (at least 33 vCPUs). Under Qubes OS defaults, AppVMs/HVM/PVH qubes default to `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`, `templates/libvirt/xen.xml:20`) and PV64 stub domains are hardcoded to `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2082`).
  - Cross-domain impact additionally requires a second HVM/PVH domain configured with `max_vcpus > 32` that runs or configures a vCPU `>= 32` (with `HVMIRQ_callback_vector`, `evtchn_upcall_vector`, or FIFO event channels) prior to registering `vcpu_info` via `VCPUOP_register_vcpu_info`.
  - XSM is off (`# CONFIG_XSM is not set` in `r43/xen/.config`); no XSM privilege blocks `EVTCHNOP_bind_ipi` or `EVTCHNOP_send` on a guest's own port.
  - Could not establish from source review alone whether any standard Qubes guest kernel brings up vCPU `>= 32` in HVM/PVH mode with `HVMIRQ_callback_vector` enabled before calling `VCPUOP_register_vcpu_info` (the standard Linux PVHVM/PVH bringup path normally calls `VCPUOP_register_vcpu_info` during secondary CPU startup, though a window before registration or an OS that omits registration for vCPU `>= 32` would remain exposed).

- **Decisive observation for a lab test:**
  On a Xen host with two HVM/PVH domains configured with `max_vcpus = 33`:
  1. Before any event is sent to vCPU 32, verify via Xen debug key `'v'` (`keyhandler.c:331` printing `vcpu_info(v, evtchn_upcall_pending)`) that vCPU 32 of domain B (with `vcpu_info` unregistered) reports `upcall_pending=0`.
  2. In domain A, bind an IPI event channel to vCPU 32 without registering `vcpu_info` for vCPU 32 and send one event on that port, then destroy domain A.
  3. Observe via debug key `'v'` (or inside domain B by enabling `HVMIRQ_callback_vector` / `APIC_SPIV` on unregistered vCPU 32) that domain B's vCPU 32 now permanently reports `upcall_pending=1` and receives spurious callback interrupts that cannot be cleared until `VCPUOP_register_vcpu_info` is called.

- **Duplicate search:**
  - **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** `git log -n 5 --oneline -L :vcpu_mark_events_pending:xen/arch/x86/domain.c` shows the function is unchanged since commit `12ab91818b` ("x86: remove has_hvm_container_{domain/vcpu}"); the defect is still present unfixed in `HEAD`.
  - **`xsa-history.tsv`:** None of the 35 XSAs listed for `xen/arch/x86/domain.c` touched `vcpu_mark_events_pending` or `dummy_vcpu_info`.
  - **Tracker (`/srv/qubes-lab/tracker`):** Already discovered in the `r44` wave as **`X44-0004-01`** (`work/XF44-0004/LEDGER.tsv:6`, `work/XF44-0004/SUMMARY.md:13-14`) and cross-referenced in `work/XV-011/VERIFY.md:140-142` alongside `X44-0101-01` / `V-001B-04` (`evtchn_2l_set_pending` and `evtchn_2l_unmask` mutating `dummy_vcpu_info.evtchn_pending_sel`). Not yet published in `advisories/` or `docs/submissions.md`.

- **Comparison with `r44`:**
  Identical code exists in `r44` at `xen/arch/x86/domain.c:2644-2656` (exact same body and missing `&dummy_vcpu_info` guard).

- **Variants checked:**
  - `xenidx.py similar r43:xen/arch/x86/domain.c:vcpu_mark_events_pending -k 15` and `xenidx.py query --tree r43 "write to vcpu_info evtchn_upcall_pending or evtchn_pending_sel without checking dummy_vcpu_info" -k 15`, plus direct `grep -rn 'vcpu_info('` across `r43/xen/arch/x86/` and `r43/xen/common/`:
    - `evtchn_2l_set_pending` (`xen/common/event_2l.c:19-43`, lines `36-37`, similar rank 5 / query rank 3) and `evtchn_2l_unmask` (`xen/common/event_2l.c:51-68`, lines `63-64`): **same defect class** — mutates host-global `dummy_vcpu_info.evtchn_pending_sel` without checking `v->vcpu_info_area.map == &dummy_vcpu_info` (already tracked as `X44-0101-01` / `V-001B-04`).
    - `__update_vcpu_system_time` (`xen/arch/x86/time.c:1629-1658`, lines `1634,1637,1647-1653`, from `vcpu_info(` grep): checks `!v->vcpu_info_area.map` rather than `== &dummy_vcpu_info`, so a running unregistered HVM/PVH vCPU `>= 32` writes system time into `dummy_vcpu_info.time` (note `vcpu_info_populate` at `xen/common/domain.c:1818-1824` zeroes rather than copies `dummy_vcpu_info` on registration, preventing direct guest readback, though concurrent vCPUs race on `dummy_vcpu_info.time`).
    - `hvm_vcpu_has_pending_irq` (`xen/arch/x86/hvm/irq.c:529-531`) and `vlapic_reg_write` (`xen/arch/x86/hvm/vlapic.c:852-854`): read `vcpu_info(v, evtchn_upcall_pending)` without guarding against `&dummy_vcpu_info`, acting as the consumer sites for `X43-0003-01`.
    - `evtchn_port_set_pending` (`xen/include/xen/event.h:242-248`, rank 2), `hvm_assert_evtchn_irq` (`xen/arch/x86/hvm/irq.c:303-322`, rank 10), `hvmop_set_evtchn_upcall_vector` (`xen/arch/x86/hvm/hvm.c:4133-4165`, query rank 13), `vcpu_kick` (`xen/arch/x86/domain.c:2560-2576`, rank 8): checked; none writes to `dummy_vcpu_info`.
    - `vcpu_event_delivery_is_enabled` (`xen/arch/x86/include/asm/event.h:17-20`, rank 15 / query rank 8), `local_events_need_delivery` (`event.h:23-32`), `vmx_event_pending` (`vmx.c:2122`, rank 6), `svm_event_pending` (`svm.c:1400`, rank 7): checked; read-only on `vcpu_info` (PV vCPUs cannot run on `dummy_vcpu_info` due to `xen/common/domain.c:1858`).
    - `xen/arch/arm/domain.c:1155` (`vcpu_mark_events_pending`, out of x86 scope): has the same missing `&dummy_vcpu_info` check (with `XEN_LEGACY_MAX_VCPUS == 1` on ARM).

- **Optional features / modes / parameters and Qubes defaults:**
  - `max_vcpus > 32`: Qubes default is `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-903`, `templates/libvirt/xen.xml:20`); PV64 stub domains have `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2082`). Guest cannot change `max_vcpus` (controlled by dom0/toolstack via `XEN_DOMCTL_max_vcpus`).
  - Domain type (HVM / PVH for victim impact; any domain with `max_vcpus > 32` can perform the write via `EVTCHNOP_bind_ipi` + `EVTCHNOP_send`): Qubes AppVMs default to PVH and HVM/driver qubes are HVM (both `is_hvm_domain(d) == true`). Guest cannot change domain type.
  - `HVMIRQ_callback_vector` (`HVM_PARAM_CALLBACK_IRQ` with `HVM_PARAM_CALLBACK_TYPE_VECTOR`) or `HVMOP_set_evtchn_upcall_vector`: enabled by the guest itself via `HVMOP_set_param` (`xen/arch/x86/hvm/hvm.c:4181`) or `HVMOP_set_evtchn_upcall_vector` (`hvm.c:5101`); Linux HVM/PVH guests enable callback vector by default. Guest can change it.
  - XSM: `# CONFIG_XSM is not set` in `r43/xen/.config` (dummy policy active); guest cannot change it.

- **Ratings:**
  - `defect: high` — `vcpu_mark_events_pending()` unconditionally mutates a single host-global `dummy_vcpu_info` object shared across all domains, creating a permanent cross-domain state corruption that cannot be cleared without rebooting the host and causes spurious interrupt livelock / suppressed kicks in other domains using unregistered vCPUs `>= 32`.
  - `trigger under Qubes defaults: low` — Qubes OS defaults every qube to `vcpus = 2` (`qubesvm.py:903`) and every stub domain to `max_vcpus = 1` (`libxl_dm.c:2082`), and guests cannot raise `max_vcpus`; triggering requires an administrator in dom0 to configure a qube with 33 or more vCPUs (and cross-domain victim impact requires a second 33+-vCPU domain with an unregistered HVM/PVH vCPU `>= 32`).
