# Summary — Chunk X44-0050 (`xen/arch/x86/hvm/vioapic.c:1-750`)

- **Chunk:** `X44-0050` | tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | class `G` | `xen/arch/x86/hvm/vioapic.c:1-750`
- **Ledger gate:** `python3 /srv/lanes/xenwave/ledger_check.py X44-0050 LEDGER.tsv` -> `OK X44-0050 rows=23` (exit 0)

## Function Counts

| Category | Count | Functions |
|---|---:|---|
| Total functions | 23 | `xen/arch/x86/hvm/vioapic.c:1-750` |
| `clean` | 10 | `addr_vioapic`, `gsi_vioapic`, `vioapic_read_indirect`, `vioapic_write_indirect`, `vioapic_range`, `ioapic_inj_irq`, `vioapic_deliver`, `vioapic_update_EOI`, `vioapic_get_mask`, `vioapic_get_vector` |
| `lead` | 5 | `vioapic_read`, `vioapic_write_redirent`, `vioapic_write`, `vioapic_irq_positive_edge`, `vioapic_reset` |
| `unreachable` | 8 | `vioapic_hwdom_map_gsi`, `vioapic_get_trigger_mode`, `ioapic_save`, `ioapic_load`, `__hvm_register_IOAPIC_save_and_restore`, `vioapic_free`, `vioapic_init`, `vioapic_deinit` |
| `not-built` | 0 | - |

Note: `vioapic_read` and `vioapic_write` share one root defect (`X44-0050-01`), while `vioapic_write_redirent` carries two separate defects (`X44-0050-02` and `X44-0050-05`), yielding 5 distinct leads in `FINDINGS.md`.

## `scope.tsv` Reachability Check

`scope.tsv` says `xen/arch/x86/hvm/vioapic.c` is "reached by every HVM or PVH qube". Against `r44` (`xen/arch/x86/domain.c:781-793`, `tools/libs/light/libxl_x86.c:10-17`), PVH domU domains receive `emulation_flags = XEN_X86_EMU_LAPIC` only (`has_vioapic(d) == false`), so PVH AppVMs do not instantiate a vIO-APIC. The file is reached by HVM qubes (`sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs, which have `X86_EMU_ALL & ~X86_EMU_VPCI`) and by their PV stub domains (`XSM_TARGET`).

## Leads by Confidence

### High defect / High trigger under Qubes defaults (2)
1. **`LEAD X44-0050-02`** (`xen/arch/x86/hvm/vioapic.c:258`, `vioapic_write_redirent`) — **NEW (not in tracker or XSA history):** calls `vlapic_adjust_i8259_target(d)` -> `pt_adjust_global_vcpu_target(v)` while holding `d->arch.hvm.irq_lock`, acquiring `pl_time->vrtc.lock` and `pl_time->vhpet.lock` in the opposite order of `rtc.c` (`rtc_ioport_write`/`rtc_ioport_read`/`rtc_update_timer2`/`rtc_alarm_cb`) and `hpet.c` (`hpet_write` `HPET_STATUS`), which hold `vrtc.lock`/`vhpet.lock` while calling `hvm_isa_irq_*`/`hvm_ioapic_deassert` -> `d->arch.hvm.irq_lock`. Deterministic Ring -1 AB-BA spinlock deadlock (host hang / watchdog panic) from any default 2-vCPU HVM qube (`sys-net`, `sys-usb`, HVM AppVMs). Present in `r44`, `r43`, and `dev-qubes` (`119f9b8f47`).
2. **`LEAD X44-0050-01`** (`xen/arch/x86/hvm/vioapic.c:147` and `:360`, `vioapic_read` / `vioapic_write`) — **Duplicate of XSA-549 / CVE-2026-142566, Advisory 45, and `LEAD X44-0039-01`:** debug-only `ASSERT(vioapic)` after `addr_vioapic()` paired with `hvm_mmio_accept()` returning `1` after `domain_crash()` on straddling `rep` MMIO accesses causes a Ring -1 NULL pointer dereference at `vioapic->ioregsel` (`0x18`), crashing Xen. Still unpatched in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), and `dev-qubes` (`119f9b8f47`).

### High defect / Medium trigger under Qubes defaults (1)
3. **`LEAD X44-0050-03`** (`xen/arch/x86/hvm/vioapic.c:652`, `vioapic_reset`) — **Extends `EXP-U19-03` to default 1-vCPU stub domains:** `hvm_s3_suspend()` (reachable by a PV stubdom via `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE, 3)`) calls `vioapic_reset()` before `rtc_reset()` (`hvm.c:4065` vs `4067`) and without holding `d->arch.hvm.irq_lock` or stopping `HVM_DPCI_SOFTIRQ`. `vioapic_reset()` executes `memset(vioapic, 0, offsetof(typeof(*vioapic), redirtbl))`, zeroing `vioapic->domain = NULL` and `nr_pins = 0` during a 48-pin loop while concurrent `rtc_update_timer2`/`rtc_alarm_cb` or `hvm_dirq_assist` softirqs call `vioapic_irq_positive_edge()` -> `vioapic_deliver()`, causing a Ring -1 NULL pointer dereference of `vioapic->domain` (or debug `ASSERT_UNREACHABLE()`). Fixing only `hvm_s3_resume()` (`EXP-U19-03`) does not close this race. Present in `r44`, `r43`, and `dev-qubes` (`119f9b8f47`).

### Medium defect / Low trigger under Qubes defaults (1)
4. **`LEAD X44-0050-05`** (`xen/arch/x86/hvm/vioapic.c:267`, `vioapic_write_redirent`) — **Duplicate of `EXP-U19-04` (+ additional PIRQ path):** `ASSERT(!top_word)` is reachable on `CONFIG_DEBUG=y` builds by racing a top-word RTE write against `vioapic_update_EOI()`'s `irq_lock` drop around `hvm_dpci_eoi()` (IOMMU driver domains), or deterministically on 1 vCPU via `PHYSDEVOP_map_pirq(MAP_PIRQ_TYPE_GSI)` when `X86_EMU_USE_PIRQ` is enabled. Qubes ships `# CONFIG_DEBUG is not set`, so the `ASSERT` is compiled out with no host crash under Qubes defaults.

### Low defect / Low trigger under Qubes defaults (1)
5. **`LEAD X44-0050-04`** (`xen/arch/x86/hvm/vioapic.c:506`, `vioapic_irq_positive_edge`) — **NEW:** missing `array_index_nospec(pin, vioapic->nr_pins)` on `vioapic->redirtbl[pin]` (unlike `vioapic_read_indirect:126` and `vioapic_write_redirent:229`, hardened by `346e7d0f4b`), reachable speculatively with guest-controlled `uint8_t` GSI (`0..255`) from `hvm_set_callback_via()` (where `irq_lock` and its `lfence` occur before the `gsi >= nr_gsis` check). Present in `r44`, `r43`, and `dev-qubes` (`119f9b8f47`).

## Model Record (from session transcript)

- All steps (metadata review, sequential per-function audit, `LEDGER.tsv`, `CHECKLIST.md`, duplicate/variant/r43/Qubes-default checks, `FINDINGS.md`, `SUMMARY.md`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). No fallback models answered any turn; no submitted code or public prose was written.
