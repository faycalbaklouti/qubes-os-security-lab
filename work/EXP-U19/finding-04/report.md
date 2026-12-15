# EXP-U19-04: Xen `vioapic_write_redirent()` debug-build `ASSERT(!top_word)` failure during `vioapic_update_EOI()` IOMMU unlock window

## Summary
In `xen/arch/x86/hvm/vioapic.c:537-559`, `vioapic_update_EOI()` clears `ent->fields.remote_irr = 0` under `d->arch.hvm.irq_lock` and then, for IOMMU-enabled HVM domains (`is_iommu_enabled(d)`, such as `sys-net` and `sys-usb`), **drops `d->arch.hvm.irq_lock`** across `hvm_dpci_eoi(d, vioapic->base_gsi + pin)` (lines 547-549) before checking whether to redeliver an asserted level-triggered interrupt.

During that unlock window, an unmasked level-triggered RTE transiently has `mask == 0`, `remote_irr == 0`, and `hvm_irq->gsi_assert_count[gsi] > 0`. If a second HVM vCPU writes the upper 32-bit word (`top_word == 1`, `dest_id`) of that RTE via `vioapic_write_redirent()` (`vioapic.c:263-271`), it enters:
```c
else if ( !ent.fields.mask &&
          !ent.fields.remote_irr &&
          hvm_irq->gsi_assert_count[gsi] )
{
    ASSERT(!top_word);
    pent->fields.remote_irr = 1;
    vioapic_deliver(vioapic, idx);
}
```
and triggers a Ring -1 `ASSERT(!top_word)` host panic on `CONFIG_DEBUG=y` builds. (Additionally, `vioapic->ioregsel` is read without a lock in `vioapic_write_indirect()` at lines 315, 335, and 348.)

## Threat Model & Affected Configuration
- Attacker: 2-vCPU PCI-passthrough HVM guest (`sys-net`, `sys-usb`) on a `CONFIG_DEBUG=y` Xen build.
- Qubes OS R4.3.2 exposure: Shipped Qubes R4.3.2 builds Xen with `# CONFIG_DEBUG is not set`, where `ASSERT(!top_word)` compiles out (and `vioapic_update_EOI()` re-checks `!ent->fields.remote_irr` after re-acquiring `irq_lock`). Rated `LOW` (`[bug:low]`, debug-only DoS, `tracker-only` under `qubes-devel` steer).

## Fix Design Trade-offs & Chosen Patch
- Option A (chosen): Guard the redelivery `else if` branch in `vioapic_write_redirent()` with `!top_word` (`else if ( !top_word && !ent.fields.mask && ... )`). Low-word writes unmasking an asserted line still redeliver immediately, while top-word (`dest_id`) writes during an in-flight EOI leave redelivery to `vioapic_update_EOI()` when it re-acquires `irq_lock`.
- Option B (rejected): Drop `ASSERT(!top_word)` and allow top-word writes to inject interrupts. Violates the documented hardware behavior noted in the comment ("A top word write should never trigger an interrupt injection").

## Verification & Evidence Tier
- Source audit + clean `-Werror` hypervisor compilation on `xen-staging` (`CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`) and Qubes `xen-4.19.6`, plus live nested-Xen XTF `hvm64` regression (`raw-evidence/logs/patched-debugy-dom0.log`).
