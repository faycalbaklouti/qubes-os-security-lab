# EXP-U62-03: `UpdatesTray` mixes `QubesVM` objects and `str` names in `vms_needing_update` and `obsolete_vms` (`[bug:low]`, tracker-only)

## Summary

In `QubesOS/qubes-desktop-linux-manager` (`qui/tray/updates.py`, both `main` `364dc8a94d3d` and `release4.3` `abed786495fb`), `UpdatesTray` stores inconsistent element types in `self.vms_needing_update` and `self.obsolete_vms`:

- `check_vms_needing_update()` (`:187-196`) adds `vm` (`QubesVM`) to `self.vms_needing_update` and `vm.name` (`str`) to `self.obsolete_vms`.
- `domain_added()` (`:224-232`) does the reverse: adds `vm.name` (`str`) to `self.vms_needing_update` and `vm` (`QubesVM`) to `self.obsolete_vms`.
- `domain_removed()` (`:234-240`) checks `vm in self.vms_needing_update` and `vm in self.obsolete_vms` where the `domain-delete` event passes `vm` as a `str` name, so a deleted qube added by `check_vms_needing_update()` or `feature_change()` (stored as a `QubesVM` object) is never removed from `self.vms_needing_update`.
- `feature_change()` (`:257-260`) checks `if not supported and vm not in self.obsolete_vms:` (testing a `QubesVM` against a set of `str`, always `True`) and then adds `vm.name`, while `elif supported and vm in self.obsolete_vms:` (testing a `QubesVM` against `str`) is always `False`, so an obsolete qube is never removed from `self.obsolete_vms` when `os-eol` or `skip-update` changes.

## Threat-model classification

- **Kind and priority:** `[bug:low]` (non-security UI state bug, tracker-only under the 14 Dec non-security stop rule).
- **Evidence tier:** Source reading verified on `main` `364dc8a94d3d` and `release4.3` `abed786495fb` (not run live).

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `proofs/`, `JUDGE-QUEUE/`, and `GITHUB-SNAPSHOT/`. Not previously reported.

## Evidence files

- `poc/source-trace.md`
- `patch/PATCH-SPEC.md`
