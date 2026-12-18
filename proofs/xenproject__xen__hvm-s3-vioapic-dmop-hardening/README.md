# Xen: three low-priority hypervisor bugs and their patches, kept in this tracker

Code analysis found three bugs in the Xen hypervisor: HVM S3 resume skips the domain lock, a vIO-APIC EOI race can hit a debug assertion, and the device-model call that injects events into a guest doesn't validate them. The bugs were confirmed independently on upstream `xen.git` `staging` (`fd1959f8f6f5`), `stable-4.19` (`43da705865`) and shipped Qubes OS R4.3.2 (`xen-hypervisor-4.19.6-7.fc41`).

The patched builds pass every check below. The bugs themselves were not triggered live on unpatched Xen.

These non-security findings have no user report, so they stay in the tracker without Qubes PRs. On qubes-devel, Qubes maintainers asked to prioritize user reports over such code findings.

## Results on the patched builds

- Builds: all three patches pass `git apply --check` and `-Werror` compilation on `staging` (`fd1959f`, `CONFIG_DEBUG=n` and `=y`), on `stable-4.19` (`43da705865` with the Qubes R4.3 config) and on the Qubes patched 4.19.6 tree.
- ASan/UBSan unit test ([`unit_asan_ubsan.log`](unit_asan_ubsan.log)): `UNIT_ASAN_UBSAN_VER_PASS` (`rc=0`), including the `pri_sw_exc`/`sw_exc` vector 14 rejection (`-22`) and the `ext_int` vector 14 exception-switch bypass.
- S3 cycle of a non-control PV64 stubdom: `s3_rc=0 state=3(rc=0) -> s0_rc=0 state=0(rc=0)` (`PASS 4`).
- 10 invalid `XEN_DMOP_inject_event` combinations: all 10 return `-22` (`-EINVAL`), and `ext_int` vector 14 returns `0` (`PASS 3`).
- XTF `hvm64` and `pv64` `selftest`: both `Test result: SUCCESS` on `CONFIG_DEBUG=n` and `=y`.

The last three checks ran live on Xen builds `patched-all-debugn` and `patched-all-debugy` under nested KVM QEMU, with logs in [`patched-all-debugn-dom0.log`](patched-all-debugn-dom0.log) and [`patched-all-debugy-dom0.log`](patched-all-debugy-dom0.log). KSM was on in the host (`host_ksm=1`) and off in dom0 (`dom0_ksm=0`); no result here depends on timing or memory.

## The three bugs

### 1. `hvm_s3_resume()` omits `domain_lock(d)`

In `xen/arch/x86/hvm/hvm.c`, `hvm_s3_suspend()` sets `is_s3_suspended` under `domain_lock(d)` before it runs `vioapic_reset()`, which zeroes `vioapic->domain` without `irq_lock`. But `hvm_s3_resume()` clears `is_s3_suspended` and unpauses `d` without taking `domain_lock(d)`.

Reaching it requires a non-default stubdomain with 2 or more vCPUs (`>=2-vCPU`), or a concurrent dom0 S3 operation. Qubes stubdomains default to 1 vCPU. The fix serializes `hvm_s3_resume()` with `domain_lock(d)` and unpauses after releasing it.

### 2. `vioapic_write_redirent()` can hit `ASSERT(!top_word)`

In `xen/arch/x86/hvm/vioapic.c`, `vioapic_update_EOI()` clears `remote_irr` and drops `irq_lock` across `hvm_dpci_eoi()` on IOMMU-enabled guests. In that unlock window, a concurrent top-word RTE write on another vCPU can hit `ASSERT(!top_word)` on `CONFIG_DEBUG=y` builds.

Release builds (`# CONFIG_DEBUG is not set`, as shipped in Qubes R4.3.2) compile out the `ASSERT` and have no host crash or double delivery. The fix guards redelivery on `!top_word`.

### 3. `XEN_DMOP_inject_event` doesn't validate the event

In `xen/arch/x86/hvm/dm.c`, `inject_event()` accepts arbitrary `type`, `vector` and `error_code` values. On `CONFIG_DEBUG=y` builds they hit `ASSERT()` panics in `hvm_inject_event()`, `vmx_inject_event()` and `svm_inject_event()`. Release builds fail the VM entry and call `domain_crash()` on the target guest.

The VMX/SVM exception switch (`vmx/vmx.c`, `svm/svm.c`) also has a validation gap. With only `dm.c` validated, `X86_ET_INTR` with `vector == 14` still reaches `case X86_EXC_PF: ASSERT(_event.type == X86_ET_HW_EXC)` in `vmx_inject_event()` and `svm_inject_event()`. Blocking `ext_int < 0x10` instead would break the legacy real-mode PIC IRQ 6.

The patch validates `type`/`vector`/`error_code` in `dm.c`, including `hw_exc != X86_EXC_NMI`, `pri_sw_exc == X86_EXC_DB` and `sw_exc in {BP, OF}`. It also excludes `X86_ET_INTR` alongside `X86_ET_SW_INT` in both `vmx.c` and `svm.c`.

## What was not covered

The `ASSERT` panics and multi-vCPU race crashes were not triggered live on stock Xen. They require debug builds or a non-default setup and were low priority.

## Files

- `staging-03-xen-hvm-s3-resume-lock.patch`, `staging-04-xen-vioapic-top-word-eoi-race.patch`, `staging-05-xen-dmop-inject-event-validate.patch`: the patches for `staging`.
- `4.19-03-xen-hvm-s3-resume-lock.patch`, `4.19-04-xen-vioapic-top-word-eoi-race.patch`, `4.19-05-xen-dmop-inject-event-validate.patch`: the same patches for 4.19.
- `verify_exp_u19_ver_unit.c` and `unit_asan_ubsan.log`: the ASan/UBSan unit test and its output.
- `patched-all-debugn-dom0.log`, `patched-all-debugy-dom0.log`: the live checks on the patched builds.

Models used: finding by a model the records don't name, patches by Gemini 4 Neon, code verification, builds and live tests by Claude Fable 5.2, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
