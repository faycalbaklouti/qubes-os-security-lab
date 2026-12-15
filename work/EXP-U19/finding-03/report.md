# EXP-U19-03: Xen `hvm_s3_resume()` omits `domain_lock(d)` and can unpause an HVM target mid-`hvm_s3_suspend()` device reset

## Summary
In `xen/arch/x86/hvm/hvm.c:4036-4082`, `hvm_s3_suspend(d)` pauses `d`, acquires `domain_lock(d)`, sets `d->arch.hvm.is_s3_suspended = true` via `test_and_set_bool()` at line 4044, and then resets every vCPU and emulated device (`vlapic_reset`, `vcpu_reset`, `vpic_reset`, `vioapic_reset`, `pit_reset`, `rtc_reset`, `pmtimer_reset`, `hpet_reset`) before releasing `domain_lock(d)`.

However, `hvm_s3_resume(d)` (lines 4072-4082) does **not** acquire `domain_lock(d)`. It immediately executes `if ( test_and_clear_bool(d->arch.hvm.is_s3_suspended) )` and calls `domain_unpause(d)`. If a second caller invokes `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE, 0)` after line 4044 of `hvm_s3_suspend()` and before line 4069, `hvm_s3_resume()` clears `is_s3_suspended` and unpauses `d`'s vCPUs while `hvm_s3_suspend()` is mid-reset. In particular, `vioapic_reset()` (`vioapic.c:653-670`) runs `memset(vioapic, 0, offsetof(typeof(*vioapic), redirtbl))` without `irq_lock`, zeroing `vioapic->domain` before restoring `vioapic->domain = d` at line 670, so a concurrently running HVM vCPU writing to vIO-APIC MMIO dereferences `vioapic_domain(vioapic) == NULL` in `vioapic_write_redirent()`.

## Threat Model & Affected Configuration
- Attacker / Trigger: Compromised multi-vCPU device-model stubdomain (`XSM_TARGET` -> `XSM_DM_PRIV` allows `HVMOP_set_param(HVM_PARAM_ACPI_S_STATE)` when `d != current->domain`, `hvm.c:4173-4178`), or concurrent toolstack + stubdomain S3 operations.
- Qubes OS R4.3.2 exposure: Qubes Linux stubdomains default to 1 vCPU (`libxl_dm.c`), so a stubdomain alone cannot issue two concurrent hypercalls in default R4.3.2 unless configured with >=2 vCPUs or racing a concurrent dom0 S3 action. Rated `LOW` (`[bug:low]`, `tracker-only` under `qubes-devel` steer).

## Fix Design Trade-offs & Chosen Patch
- Option A (chosen): Acquire `domain_lock(d)` in `hvm_s3_resume(d)` around `test_and_clear_bool(d->arch.hvm.is_s3_suspended)` and `hvm_set_guest_tsc()`, release `domain_lock(d)`, and then call `domain_unpause(d)` (matching the lock order `domain_pause` -> `domain_lock` -> `domain_unlock` -> `domain_unpause` in `hvm_s3_suspend()`).
- Option B (rejected): Move `is_s3_suspended = true` to the end of `hvm_s3_suspend()`. Still allows two concurrent `hvm_s3_resume()` / `hvm_s3_suspend()` calls to race `hvm_set_guest_tsc()` against `vcpu_reset()` if `domain_lock(d)` is not held in `hvm_s3_resume()`.

## Verification & Evidence Tier
- Clean `-Werror` build on `staging` (`debug=n`/`y`) and Qubes `4.19.6`, plus live nested-Xen PV64 stubdomain `HVM_PARAM_ACPI_S_STATE` `3 -> 0` cycle verification on `patched-debugn` and `patched-debugy` (`PASS 4: EXP-U19-03 S3 suspend/resume cycle passed`).
