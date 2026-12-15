# Proof Record: `QubesOS/qubes-core-admin#1013` Review

- **Target:** `QubesOS/qubes-core-admin#1013` head `b4f3f4ceef9b7e8627eeb17a5d2eabfb41232828` (based on `release4.3@16d5a733`), also rebased onto `release4.3@d092db8bd99f77b08eefa6e63e39b3313c26db34`.
- **Environments:**
  - Fedora 41 podman container (`Python 3.13.9`, `qubes-core-qrexec`, `unittest -v`) for core-admin unit and Admin API verification.
  - Nested Qubes OS 4.3.2 dom0 (`qubes-core-dom0-4.3.53-1.fc41`, `kernel-6.18.64-1.qubes.fc41`, `xen-hypervisor-4.19.6-7`, `KSM on at L0, off in dom0`) for shipped `/etc/qubes/policy.d/85-admin-backup-restore.policy` evaluation with `qrexec.policy.parser.FilePolicy` and emulated Intel 82576 (`igb`) VF reuse tests.

## Before / After Results

| Check | PR #1013 (`b4f3f4ce`) | Rebased (`d092db8b`) | With reference fix (`pr1013-audit-fixes.diff`) |
|---|---|---|---|
| `u41_pr1013_defects` (10 defect tests + 1 dom0 positive control) | 9 FAIL, 1 ERROR, 1 OK (`test_09`) | 9 FAIL, 1 ERROR, 1 OK (`test_09`) | 11/11 OK |
| `u41_sriov_lease_after_failed_start` | FAIL (VF lease leaked on failed start) | OK (fixed by `#1005` rebase + `_delete_domain`) | OK |
| `check-spec-files.sh` (`rpm_spec/core-dom0.spec.in`) | 1 unpackaged (`qubes/tests/ext_sriov.py`) | 1 unpackaged | 0 unpackaged |
| `test_013_from_appvm_created_event_failure` | ERROR (unawaited coroutine) | ERROR | OK (`async def handler`) |
| Upstream `ext_sriov` + `devices` + `vm.dispvm` (90 tests) | 1 ERROR (`test_013`) | 1 ERROR | 90 OK (1 skipped) |
| Live dom0 `85-admin-backup-restore.policy` check | `feature.Set+sriov-pool` & `property.Set+template_for_dispvms` ALLOWED; `device.pci.Assign`/`Attach` DENIED | same (shipped dom0 policy) | `QubesAdminAPI` rejects non-dom0 `sriov-pool` `Set`/`Remove` (`test_01`, `test_10`) |

## Must-Keep-Working Regression Checks
- `dom0` calling `admin.vm.feature.Set+sriov-pool` still succeeds (`test_09_dom0_feature_set_sriov_pool_allowed`: OK).
- All 90 existing tests in `qubes.tests.ext_sriov`, `qubes.tests.devices`, and `qubes.tests.vm.dispvm` pass (`pr1013-upstream-after.log`).
- Persistent multi-assignment of PCI devices between halted qubes remains allowed (PF/VF conflict checked only at `domain-pre-start` against running qubes).

## Untested Scope
- PR #1013 itself was not installed into live dom0 (it is an unmerged PR; review comment only).
- Intel `xe` GPU SR-IOV PF code was reviewed by source reading only (no SR-IOV Intel GPU hardware available).
