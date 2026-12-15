# PATCH-SPEC: EXP-U62-03 (`qui/tray/updates.py` store `str` VM names consistently)

Author note: This lane ran on Gemini 4 Neon, so no submitted patch was generated.

## Owner note (`qubes-code-quality` C1.2)

1. **Owner:** `UpdatesTray` in `QubesOS/qubes-desktop-linux-manager` (`qui/tray/updates.py:187-262`).
2. **Existing helpers and fixtures:** `qui/tests/` (and `MockQubesComplete` from `qubesadmin.tests.mock_app`). Follow `qubes-code-quality/references/repos/qubes-desktop-linux-manager.md`.
3. **Places to change:** `qui/tray/updates.py` and a unit test in `qui/tests/`.

## Required change

Store `vm.name` (`str`) uniformly in both `self.vms_needing_update` and `self.obsolete_vms` across `check_vms_needing_update()`, `domain_added()`, `domain_removed()`, and `feature_change()` (and check `vm.name in ...` / `discard(vm.name)`). This matches `setup_menu()` (`", ".join(self.obsolete_vms)` and `if "dom0" in self.obsolete_vms:`), `domain_removed()` (which receives `str`), and avoids holding stale `QubesVM` references after deletion.
