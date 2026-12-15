# Source trace for EXP-U62-03 (`qui/tray/updates.py`)

Verified on `QubesOS/qubes-desktop-linux-manager` `main` `364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2` (identical on `release4.3` `abed786495fbef3cb4471bd33cb496847d35233f`):

1. `check_vms_needing_update()` (`qui/tray/updates.py:187-196`):
   - `self.vms_needing_update.add(vm)` -> stores `QubesVM`
   - `self.obsolete_vms.add(vm.name)` -> stores `str`
2. `domain_added()` (`qui/tray/updates.py:216-232`):
   - `self.vms_needing_update.add(vm.name)` -> stores `str` (mismatch with `:193`, `:248`, `:255`)
   - `self.obsolete_vms.add(vm)` -> stores `QubesVM` (mismatch with `:195`, `:258`)
3. `domain_removed()` (`qui/tray/updates.py:234-240`):
   - `domain-delete` passes `vm` as `str` (domain name), so `if vm in self.vms_needing_update:` fails to match `QubesVM` entries added by `:193` or `:249`.
4. `feature_change()` (`qui/tray/updates.py:242-262`):
   - `if not supported and vm not in self.obsolete_vms:` tests `QubesVM` membership in a set of `str` (always `True`), then runs `self.obsolete_vms.add(vm.name)`.
   - `elif supported and vm in self.obsolete_vms:` tests `QubesVM` membership in a set of `str`, then runs `self.obsolete_vms.remove(vm.name)`.
