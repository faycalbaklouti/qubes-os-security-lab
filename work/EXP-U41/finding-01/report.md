# EXP-U41-01: `qubes-core-admin#1013` `admin.vm.feature.Set+sriov-pool` Policy Bypass

## Security Grounds
- **Attacker:** Untrusted paranoid backup processed by `@tag:backup-restore-mgmt`, or any non-dom0 management qube granted `admin.vm.feature.Set` without `admin.vm.device.pci.Assign`.
- **Boundary crossed:** Qubes Admin API feature-modification boundary -> host PCI SR-IOV VF device assignment on disposable creation.
- **Precondition:** `QubesOS/qubes-core-admin#1013` merged, matching SR-IOV VFs enabled in dom0, and a disposable started from the restored/modified template.
- **Demonstrated:** Verified on shipped Qubes OS 4.3.2 dom0 (`/etc/qubes/policy.d/85-admin-backup-restore.policy:15,17`) via `qrexec.policy.parser.FilePolicy` (`AllowResolution` for `admin.vm.feature.Set+sriov-pool` and `admin.vm.property.Set+template_for_dispvms`, `AccessDenied` for `admin.vm.device.pci.Assign` and `Attach`) and verified before -> after against real `QubesAdminAPI` objects in a Fedora 41 container (`test_01`, `test_10`, positive control `test_09`).

## Root Cause
`qubes/ext/sriov.py` registers no `admin-permission:admin.vm.feature.Set` or `Remove` handler for `sriov-pool`, and `qubes/ext/admin.py:PROHIBITED_FEATURES` does not include `sriov-pool`.

## Fix
Restrict `admin-permission:admin.vm.feature.Set` and `Remove` for `sriov-pool` to `qubes.vm.adminvm.AdminVM` (`qubes/ext/sriov.py`), raising `qubes.exc.PermissionDenied` for non-dom0 callers.

## Evidence Tier & Scope
- Live nested Qubes OS 4.3.2 dom0 (`qubes-core-dom0-4.3.53-1`): verified real policy resolution on shipped `85-admin-backup-restore.policy` (`poc/03-policy-check.log`).
- Fedora 41 container (`localhost/exp-u41-test:f41`, Python 3.13.9): before/after `QubesAdminAPI` unit verification on `b4f3f4ce` and rebased `d092db8b` (`poc/pr1013-defects-{before,before-r43,after}.log`, `poc/pr1013-upstream-after.log`).
- Not tested live in dom0 with PR #1013 installed (`#1013` is unmerged).
