# EXP-U19-05: Xen `XEN_DMOP_inject_event` missing `type`/`vector`/`error_code` validation triggers Ring -1 `ASSERT` panics on `CONFIG_DEBUG=y` builds

## Summary
In `xen/arch/x86/hvm/dm.c:302-323`, `inject_event()` validates only `domain_vcpu(d, data->vcpuid)` and `pad0`/`pad1` before copying untrusted `data->type`, `data->insn_len`, `data->error_code`, `data->cr2`, and `data->vector` directly into `v->arch.hvm.inject_event`.

When the target HVM vCPU resumes (`hvm_do_resume()` -> `hvm_inject_event()` in `hvm.c:540-548, 1754-1792`), `CONFIG_DEBUG=y` builds execute multiple assertions that assume hypervisor-internal invariants:
- `hvm.c:1763`: `ASSERT(event->error_code != X86_EVENT_NO_EC)` when `type == X86_ET_HW_EXC`, `vector < 32`, and `X86_EXC_HAVE_EC & (1u << vector)` (e.g. `#GP` vector 13 with `error_code = ~0U`).
- `hvm.c:1765`: `ASSERT(event->error_code == X86_EVENT_NO_EC)` for any other event when `error_code != ~0U` (e.g. `#UD` vector 6 with `error_code = 0`).
- `vmx.c:2012` / `svm.c:1397`: `ASSERT(error_code == (uint16_t)error_code)` when `error_code > 0xffff` and `!= ~0U`.
- `vmx.c:2108` / `svm.c:1317`: `ASSERT(_event.type == X86_ET_HW_EXC)` when `vector == X86_EXC_PF (14)` and `type` is e.g. `X86_ET_EXT_INTR (0)`.

On release builds (`# CONFIG_DEBUG is not set`, as shipped in Qubes R4.3.2), `ASSERT`s are compiled out and invalid VMCS/VMCB interruption-information fields trigger `vmx_vmentry_failure()` (`vmcs.c:1830-1844`) or `VMEXIT_INVALID`, which calls `domain_crash(curr->domain)` without crashing Xen.

## Threat Model & Affected Configuration
- Attacker: Compromised device-model stubdomain (`XSM_DM_PRIV`) on a `CONFIG_DEBUG=y` Xen build.
- Qubes OS R4.3.2 exposure: Debug builds only (`# CONFIG_DEBUG is not set` in shipped Qubes R4.3.2). Rated `LOW` (`[bug:low]`, debug-only DoS, `tracker-only` under `qubes-devel` steer).

## Fix Design Trade-offs & Chosen Patch
- Option A (chosen): Validate `data->type` against `XEN_DMOP_EVENT_*` (`0, 2, 3, 4, 5, 6`), require `vector < 32` for `XEN_DMOP_EVENT_hw_exc` and `vector == X86_EXC_NMI` for `XEN_DMOP_EVENT_nmi`, and require `error_code` to be a 16-bit value when `has_ec` holds and `X86_EVENT_NO_EC` (`~0U`) otherwise, returning `-EINVAL` at the `dm_op` boundary. (Follow-up note for `EXP-U19-ver`: `vmx_inject_event()` line 2077 also enters `case X86_EXC_PF:` if `type == XEN_DMOP_EVENT_ext_int` with `vector == 14`, so upstream may also want `vector >= 0x10` for `ext_int` and `vector` in `{X86_EXC_BP, X86_EXC_OF}` for `sw_exc`.)
- Option B (rejected): Drop the `ASSERT()` checks inside `hvm_inject_event()`, `vmx_inject_event()`, and `svm_inject_event()`. Weakens internal hypervisor invariant checks for in-hypervisor callers such as `x86_emulate`.

## Verification & Evidence Tier
- ASAN/UBSAN unit test (`poc/unit_asan_ubsan.log`) + live nested-Xen PV64 stubdom QA (`poc/patched-debugn-dom0.log`, `poc/patched-debugy-dom0.log`: all 7 invalid combinations rejected with `-22` (`-EINVAL`), valid `#UD` accepted with `0`, `PASS 3`).
