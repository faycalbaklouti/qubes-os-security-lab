# Nested Xen Verification: HVM S3 Resume Lock, vIO-APIC EOI Top-Word Race, and `XEN_DMOP_inject_event` Validation (Tracker-Only)

## Summary

Three low-priority Xen hypervisor bugs found by code analysis were independently confirmed on upstream `xen.git` `staging` (`fd1959f8f6f5`), `stable-4.19` (`43da705865`), and shipped Qubes OS R4.3.2 (`xen-hypervisor-4.19.6-7.fc41`). Per the Qubes contribution steer (non-security code-analysis findings with no user report), these are recorded in the tracker only and not submitted as upstream Qubes PRs.

1. **`hvm_s3_resume()` omits `domain_lock(d)` (`xen/arch/x86/hvm/hvm.c`):** `hvm_s3_suspend()` sets `is_s3_suspended` under `domain_lock(d)` before running `vioapic_reset()` (which zeroes `vioapic->domain` without `irq_lock`), while `hvm_s3_resume()` clears `is_s3_suspended` and unpauses `d` without taking `domain_lock(d)`. Requires a non-default >=2-vCPU stubdomain or concurrent dom0 S3 operation (Qubes stubdomains default to 1 vCPU). Fix serializes `hvm_s3_resume()` with `domain_lock(d)` and unpauses after releasing it.
2. **`vioapic_write_redirent()` `ASSERT(!top_word)` during `vioapic_update_EOI()` IOMMU unlock window (`xen/arch/x86/hvm/vioapic.c`):** `vioapic_update_EOI()` clears `remote_irr` and drops `irq_lock` across `hvm_dpci_eoi()` on IOMMU-enabled guests, allowing a concurrent top-word RTE write on another vCPU to hit `ASSERT(!top_word)` on `CONFIG_DEBUG=y` builds. Release builds (`# CONFIG_DEBUG is not set`, as shipped in Qubes R4.3.2) compile out the `ASSERT` and have no host crash or double delivery. Fix guards redelivery on `!top_word`.
3. **`XEN_DMOP_inject_event` missing validation + VMX/SVM `X86_ET_INTR` exception-switch gap (`xen/arch/x86/hvm/dm.c`, `vmx/vmx.c`, `svm/svm.c`):** `inject_event()` accepts arbitrary `type`, `vector`, and `error_code` values, hitting `ASSERT()` panics in `hvm_inject_event()`, `vmx_inject_event()`, and `svm_inject_event()` on `CONFIG_DEBUG=y` builds (release builds fail VM entry and call `domain_crash()` on the target guest). Adversarial review also caught that validating `dm.c` alone still leaves `X86_ET_INTR` with `vector == 14` hitting `case X86_EXC_PF: ASSERT(_event.type == X86_ET_HW_EXC)` in `vmx_inject_event()` and `svm_inject_event()` (blocking `ext_int < 0x10` would break legacy real-mode PIC IRQ 6). The reviewed patch validates `type`/`vector`/`error_code` in `dm.c` (including `hw_exc != X86_EXC_NMI`, `pri_sw_exc == X86_EXC_DB`, `sw_exc in {BP, OF}`) and excludes `X86_ET_INTR` alongside `X86_ET_SW_INT` in both `vmx.c` and `svm.c`.

## Verification Summary

- All three patches pass `git apply --check` and `-Werror` compilation on `xen.git` `staging` (`fd1959f`, `CONFIG_DEBUG=n` and `=y`), `stable-4.19` (`43da705865` with Qubes R4.3 config), and Qubes's patched 4.19.6 tree.
- ASan/UBSan unit verification (`unit_asan_ubsan.log`): `UNIT_ASAN_UBSAN_VER_PASS` (`rc=0`), including `pri_sw_exc`/`sw_exc` vector 14 rejection (`-22`) and `ext_int` vector 14 exception-switch bypass.
- Live nested Xen post-fix QA on `patched-all-debugn` and `patched-all-debugy` (nested KVM QEMU, `host_ksm=1`, `dom0_ksm=0`):
  - `EXP-U19-03`: non-control PV64 stubdom S3 cycle `s3_rc=0 state=3(rc=0) -> s0_rc=0 state=0(rc=0)` (`PASS 4`).
  - `EXP-U19-05`: all 10 invalid `XEN_DMOP_inject_event` combinations return `-22` (`-EINVAL`) and `ext_int` vector 14 returns `0` (`PASS 3`).
  - Regression: XTF `hvm64` and `pv64` `selftest` both `Test result: SUCCESS` on `CONFIG_DEBUG=n` and `=y`.

## Untested Scope

Pre-fix debug-build `ASSERT` panics and multi-vCPU race crashes were not triggered live against unpatched Xen (debug-only / non-default low-priority scope).
