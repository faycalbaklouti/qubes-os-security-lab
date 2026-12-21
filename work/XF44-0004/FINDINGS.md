# Findings — X44-0004 (`xen/arch/x86/domain.c:2441-2703`)

## LEAD X44-0004-01 | xen/arch/x86/domain.c:2646 | vcpu_mark_events_pending mutates global dummy_vcpu_info across domains for vCPUs >= 32

### Path from attacker to the line

1. Any unprivileged domain (PV, PVH, or HVM) with `max_vcpus > 32` (`XEN_LEGACY_MAX_VCPUS == 32`, `xen/include/public/arch-x86/xen.h:98`) has `d->vcpu[id]->vcpu_info_area.map == &dummy_vcpu_info` for every `id >= 32` until `VCPUOP_register_vcpu_info` is called (`xen/common/domain.c:498` -> `vcpu_info_reset`, `xen/common/domain.c:314-322`), where `dummy_vcpu_info` is a single global writable `vcpu_info_t` in `.bss` shared across all domains (`xen/common/domain.c:137`).
2. The attacker invokes hypercall `HYPERVISOR_event_channel_op(EVTCHNOP_bind_ipi, ...)` with `bind.vcpu = 32` (without calling `VCPUOP_register_vcpu_info` on vCPU 32): `do_event_channel_op` -> `evtchn_bind_ipi` (`xen/common/event_channel.c:561-596`), which checks only `domain_vcpu(d, vcpu) != NULL` (`:568`) and binds a new port with `chn->notify_vcpu_id = 32` (`:585`). (Alternatively, `EVTCHNOP_bind_vcpu` or `EVTCHNOP_alloc_unbound`/`bind_interdomain` + `EVTCHNOP_bind_vcpu` also allows binding a port to `vcpu >= 32`.)
3. The attacker invokes `HYPERVISOR_event_channel_op(EVTCHNOP_send, ...)` on that port: `evtchn_send` (`xen/common/event_channel.c:847-891`) -> `evtchn_port_set_pending` (`xen/include/xen/event.h:248-254`) -> `evtchn_2l_set_pending` (`xen/common/event_2l.c:19-43`) (or `evtchn_fifo_set_pending`, `xen/common/event_fifo.c:312-315`) -> `vcpu_mark_events_pending(v)` (`xen/arch/x86/domain.c:2644-2656`).
4. At `xen/arch/x86/domain.c:2646-2647`, `vcpu_mark_events_pending(v)` executes `test_and_set_bit(0, (unsigned long *)&vcpu_info(v, evtchn_upcall_pending))` directly on `&dummy_vcpu_info`.

### What the attacker controls and what goes wrong

The attacker supplies `vcpu >= 32` (any `vcpu_id` in `[32, d->max_vcpus - 1]`) for which `VCPUOP_register_vcpu_info` has not been called, and triggers `EVTCHNOP_send` to that vCPU. Neither `evtchn_bind_ipi` nor `evtchn_2l_set_pending` nor `vcpu_mark_events_pending` checks `v->vcpu_info_area.map == &dummy_vcpu_info`:

```c
/* xen/common/domain.c:137 */
vcpu_info_t dummy_vcpu_info;

/* xen/common/domain.c:314-322 */
void vcpu_info_reset(struct vcpu *v)
{
    struct domain *d = v->domain;

    v->vcpu_info_area.map =
        ((v->vcpu_id < XEN_LEGACY_MAX_VCPUS)
         ? (vcpu_info_t *)&shared_info(d, vcpu_info[v->vcpu_id])
         : &dummy_vcpu_info);
}

/* xen/arch/x86/domain.c:2644-2656 */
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

Because `dummy_vcpu_info` is a single host-global struct and nothing in Xen ever clears `dummy_vcpu_info.evtchn_upcall_pending`, the `test_and_set_bit` at `xen/arch/x86/domain.c:2646-2647` permanently flips `dummy_vcpu_info.evtchn_upcall_pending` from `0` to `1` for every domain on the host until reboot. Unlike PV domains (`xen/common/domain.c:2160`), HVM and PVH domains are explicitly permitted to bring up and run vCPUs `>= 32` while `v->vcpu_info_area.map == &dummy_vcpu_info` (via LAPIC SIPI or `VCPUOP_initialise`, relaxed in commit `03e484a4f6`), and `domain_soft_reset` (`xen/common/domain.c:1801`) also resets `vcpu_info_area` back to `&dummy_vcpu_info`.

Consequences on another HVM or PVH domain B with `max_vcpus > 32` whose vCPU `v` (`v->vcpu_id >= 32`) executes while `v->vcpu_info_area.map == &dummy_vcpu_info`:
- **Spurious callback-vector interrupt storm / vCPU livelock and PIC/LAPIC starvation (`shown`)**: In `hvm_vcpu_has_pending_irq` (`xen/arch/x86/hvm/irq.c:531-533`), if domain B configured domain-wide `HVM_PARAM_CALLBACK_IRQ` with `HVMIRQ_callback_vector`, Xen checks `(plat->irq->callback_via_type == HVMIRQ_callback_vector) && vcpu_info(v, evtchn_upcall_pending)` *before* PIC/LAPIC (`:535-540`) and returns `hvm_intack_vector(plat->irq->callback_via.vector)`. `hvm_vcpu_ack_pending_irq` (`:570-571`) does not clear `evtchn_upcall_pending` (`case hvm_intsrc_vector: break;`), and domain B has no mapping of `dummy_vcpu_info` to clear it. Whenever `EFLAGS.IF == 1`, Xen continuously re-injects the callback vector, livelocking vCPU `v` and starving its PIC and LAPIC interrupts.
- **Inability to idle / spin in `HLT` or `SCHEDOP_block` (`shown`)**: `hvm_local_events_need_delivery` (`xen/arch/x86/hvm/irq.c:580-588`) calls `hvm_vcpu_has_pending_irq(v)`, so `local_events_need_delivery()` (`xen/arch/x86/include/asm/event.h:28`) permanently returns true while interrupts are unmasked on vCPU `v`.
- **Spurious upcall vector on LAPIC enable (`shown`)**: In `vlapic_reg_write` (`xen/arch/x86/hvm/vlapic.c:844-846`), enabling `APIC_SPIV` when `v->arch.hvm.evtchn_upcall_vector` is set checks `vcpu_info(v, evtchn_upcall_pending)` and injects a spurious upcall vector from the attacker-set `dummy_vcpu_info`.
- **Suppressed event-channel upcall kicks (`shown`)**: In `vcpu_mark_events_pending` (`xen/arch/x86/domain.c:2649-2650`), `already_pending` returns `1` immediately because of domain A's mutation, skipping `hvm_assert_evtchn_irq(v)` / `vcpu_kick(v)` for any other domain's vCPU still pointing at `dummy_vcpu_info`.
- **Cross-domain 1-bit host-persistent covert channel (`shown`)**: Domain A sets the global `dummy_vcpu_info.evtchn_upcall_pending` bit once via `EVTCHNOP_send` to vCPU 32, and any other HVM/PVH domain B with `max_vcpus > 32` observes the bit via spurious `HVMIRQ_callback_vector` delivery or `APIC_SPIV` upcall on an unregistered vCPU `>= 32`.
- **Practical impact on standard Linux PVH/HVM guests with >32 vCPUs (`inferred`)**: Standard Linux Xen SMP bringup normally calls `VCPUOP_register_vcpu_info` before bringing APs online, which avoids the steady-state livelock unless AP bringup, kexec/soft-reset, or a non-Linux HVM OS leaves vCPU `>= 32` without a registered `vcpu_info` while `HVMIRQ_callback_vector` is active.

### Preconditions under Qubes defaults

- Domain types: Attacker can be any PV, PVH, or HVM domain with `max_vcpus > 32`; victim must be an HVM or PVH domain with `max_vcpus > 32` that enables `HVMIRQ_callback_vector` (via `HVMOP_set_param(HVM_PARAM_CALLBACK_IRQ)`) or `evtchn_upcall_vector` (`HVMOP_set_evtchn_upcall_vector`) while at least one vCPU `>= 32` has not called `VCPUOP_register_vcpu_info` (or has had it cleared by `domain_soft_reset`).
- Config / XSM: No special Xen Kconfig or XSM policy is needed (`CONFIG_HVM=y`, `# CONFIG_XSM is not set` in Qubes `xen/.config`). However, default Qubes qubes are created with `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`), and stubdomains use 1 vCPU; both attacker and victim must be explicitly given `vcpus > 32` by dom0 (e.g., via `qvm-prefs <vm> vcpus N` on a >32-core host).
- Could not establish: whether any specific guest OS shipped or commonly used in Qubes HVM/PVH templates (e.g., Windows with Qubes Windows Tools, FreeBSD, or Linux during `domain_soft_reset`/kexec) enables interrupts on vCPU `>= 32` while `HVMIRQ_callback_vector` is set and before `VCPUOP_register_vcpu_info` completes.

### Decisive observation for a lab test

On a Xen host with two unprivileged domains A and B each configured with `vcpus = 33` (domain B as HVM or PVH with `HVM_PARAM_CALLBACK_IRQ` set to a direct callback vector `V`, and vCPU 32 of domain B brought up without calling `VCPUOP_register_vcpu_info`):
1. Before domain A acts, domain B's vCPU 32 runs with interrupts enabled and receives zero deliveries of vector `V` (and Xen console debug key `'q'` shows `upcall_pend = 00` for vCPU 32).
2. Domain A binds an IPI event channel to its own vCPU 32 (without registering `vcpu_info`) and sends one event on that port.
3. Immediately afterward, debug key `'q'` shows `upcall_pend = 01` on domain B's vCPU 32 (cross-domain state mutation), and domain B's vCPU 32 begins receiving continuous deliveries of vector `V` on every interrupt-enabled window without domain B ever having an event sent to it.

### Duplicate search

- Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -s -L :vcpu_mark_events_pending:xen/arch/x86/domain.c` shows the last change was `12ab91818b` (`x86: remove has_hvm_container_{domain/vcpu}`); `xen/arch/x86/domain.c:2648-2660` is unchanged and still mutates `vcpu_info(v, evtchn_upcall_pending)` with no `dummy_vcpu_info` guard. `git log -s -S dummy_vcpu_info` shows the latest relevant commit is `03e484a4f6` (`x86/vcpu: relax VCPUOP_initialise restriction for non-PV vCPUs`, Mar 2024), which explicitly allowed HVM vCPUs `>= 32` to run on `dummy_vcpu_info` without fixing `vcpu_mark_events_pending` or `hvm_vcpu_has_pending_irq`.
- `xsa-history.tsv`: None of the 35 XSAs touching `xen/arch/x86/domain.c` relates to `vcpu_mark_events_pending` or `dummy_vcpu_info`.
- Tracker grep (`ssh aws` `/srv/qubes-lab/tracker`): Zero findings or advisories mention `vcpu_mark_events_pending` or `dummy_vcpu_info` as a defect (`work/EXP-U67/covered-clean.md:33,41,43` reviewed `vcpu_info_reset`, `vcpu_info_populate`, and `common_vcpu_op` as clean without flagging `vcpu_mark_events_pending` / global `dummy_vcpu_info` mutation; `xen-devel` archive hits are only a MISRA Rule 11.3 cast patch).

### Comparison with r43

`r43` (`Xen 4.19.6-9`, `/srv/lanes/xenwave/trees/r43/xen/arch/x86/domain.c:2578-2590`) has the **exact same code** (in fact, the entire chunk `r44:2442-2703` vs `r43:2376-2637` is byte-for-byte identical) and the same global `dummy_vcpu_info` and `hvm_vcpu_has_pending_irq` check.

### Variants checked

Ran `xenidx.py similar r44:xen/arch/x86/domain.c:vcpu_mark_events_pending -k 20` and `xenidx.py query --tree r44 "set event pending or write field in vcpu_info without checking dummy_vcpu_info" -k 20`. Checked hits:
- `xen/common/event_2l.c:19-43` (`evtchn_2l_set_pending`, similar #5 / query #15) and `xen/common/event_2l.c:51-68` (`evtchn_2l_unmask`): **same defect class** — call `guest_test_and_set_bit(d, ..., &vcpu_info(v, evtchn_pending_sel))` on global `dummy_vcpu_info` without checking `v->vcpu_info_area.map != &dummy_vcpu_info`, mutating `dummy_vcpu_info.evtchn_pending_sel` globally before calling `vcpu_mark_events_pending(v)`.
- `xen/arch/x86/hvm/irq.c:511-543` (`hvm_vcpu_has_pending_irq`, similar #17), `xen/arch/x86/include/asm/event.h:22-31` (`local_events_need_delivery`, similar #20), and `xen/arch/x86/hvm/vlapic.c:844-846` (`vlapic_reg_write`): **coupled reader sites** — read `vcpu_info(v, evtchn_upcall_pending)` without checking `v->vcpu_info_area.map != &dummy_vcpu_info`, exposing the cross-domain write to HVM/PVH victims.
- `xen/arch/x86/time.c:1758-1785` (`__update_vcpu_system_time`): checks `if ( !v->vcpu_info_area.map ) return;` (never false because `vcpu_info_reset` sets `&dummy_vcpu_info`), causing lockless cross-domain writes to `dummy_vcpu_info.time` and `dummy_vcpu_info.time.version` (same shared-struct bug, though guests cannot read `dummy_vcpu_info.time` directly and `vcpu_info_populate` zeroes newly registered areas).
- `xen/arch/arm/domain.c:1193-1209` (`vcpu_mark_events_pending`, `vcpu_update_evtchn_irq`): **same defect on Arm** (where `XEN_LEGACY_MAX_VCPUS == 1`, so every vCPU `>= 1` starts on `&dummy_vcpu_info`); not built on x86 Qubes.
- `xen/arch/x86/hvm/irq.c:294-302` (`hvm_maybe_deassert_evtchn_irq`, similar #18): checked — reads only `d->vcpu[0]`, which is always `< XEN_LEGACY_MAX_VCPUS` (`shared_info`), not `dummy_vcpu_info`.
- `xen/common/domain.c:2116-2129` (`vcpu_info_populate`, query #6): checked — explicitly checks `v->vcpu_info_area.map == &dummy_vcpu_info` and `memset`s to 0, preventing data leak on registration.
- `xen/arch/x86/hvm/vmx/vmx.c:2150` (`vmx_event_pending`, similar #6 / query #2), `xen/arch/x86/hvm/svm/svm.c:1362` (`svm_event_pending`, similar #7 / query #10), `xen/arch/x86/hvm/hvm.c:514` (`hvm_get_pending_event`, similar #9 / query #3): checked — read VMCS/VMCB hardware injection state, not `vcpu_info`.
- `xen/arch/x86/include/asm/event.h:16-19` (`vcpu_event_delivery_is_enabled`, similar #15 / query #19): reads `vcpu_info(v, evtchn_upcall_mask)` (PV only; PV cannot run vCPUs on `dummy_vcpu_info`).

### Optional features, modes, and parameters depended on

| Parameter / feature | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| `vcpus` / `max_vcpus` (> 32 needed on attacker and victim) | `2` for AppVMs/HVMs; `1` for stubdoms | `/srv/qubes-lab/repos/qubes-core-admin/qubes/vm/qubesvm.py:903` (`default=default_with_template("vcpus", 2, active=False)`), `templates/libvirt/xen.xml:20` (`<vcpu placement="static">{{ vm.vcpus }}</vcpu>`) | No (dom0 / toolstack only via `qvm-prefs` / `XEN_DOMCTL_max_vcpus`) |
| `dom0_max_vcpus` (if dom0 were PVH on >32-core host) | Unset (all host cores; `smt=off`) | `/srv/qubes-lab/repos/qubes-anaconda/qubesos.conf:56` (`GRUB_CMDLINE_XEN_DEFAULT="console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off ..."`) | No (host boot config; Qubes dom0 is PV64 by default so PV `VCPUOP_initialise` rejects `dummy_vcpu_info`) |
| `HVM_PARAM_CALLBACK_IRQ` (`HVMIRQ_callback_vector`) / `HVMOP_set_evtchn_upcall_vector` | Enabled by Linux PVH/HVM guest kernels at boot | Guest kernel hypercall (`HVMOP_set_param` / `HVMOP_set_evtchn_upcall_vector`) | Yes (guest-controlled on its own domain) |
| Skipping `VCPUOP_register_vcpu_info` on victim vCPU `>= 32` | Not skipped on normal Linux SMP boot (`unknown` for Windows/BSD/kexec/soft-reset windows) | Guest kernel behavior (`VCPUOP_register_vcpu_info` hypercall) | Yes (victim guest behavior; attacker does not control victim's registration) |
| `CONFIG_HVM` / `CONFIG_XSM` | `CONFIG_HVM=y`, `# CONFIG_XSM is not set` | `/srv/lanes/xenwave/trees/r44/xen/.config` | No (hypervisor build config) |

### Ratings

- `defect: high` — `vcpu_mark_events_pending` writes directly into Xen's single global cross-domain `dummy_vcpu_info.evtchn_upcall_pending` without checking `v->vcpu_info_area.map == &dummy_vcpu_info`, permanently breaking cross-domain isolation of pending-event state and enabling cross-domain callback-vector interrupt livelock and covert signaling across HVM/PVH domains with >32 vCPUs (a configuration Xen explicitly permits to run with `dummy_vcpu_info` since commit `03e484a4f6`).
- `trigger under Qubes defaults: low` — Default Qubes qubes are configured with 2 vCPUs (stubdoms with 1) and guests cannot raise `max_vcpus`, so reaching this defect requires dom0 to explicitly allocate >32 vCPUs to both an attacker qube and a victim HVM/PVH qube on a >32-core host, and requires the victim to execute vCPU `>= 32` with `HVMIRQ_callback_vector` or `evtchn_upcall_vector` active while `vcpu_info` is unregistered.
