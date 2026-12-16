BLOCKING: none

NON-BLOCKING:
- The smallest fix is to restrict tag operations to the intended qubes and remove title-based window selection. The executable changes do only that. | Keep both fixes.
- Qrexec policy owns tag authorization. `dom0/12-install-policy-tagged.sh:67-70` scopes Set, Remove and List. `mgmt/10-win-idd-all.policy:94-105` already covers all four verbs, making the deleted rules at base lines 196-199 redundant. | Keep the two independently installable policies and their distinct scopes.
- `dom0/15-install-window-screenshot-service.sh:94-97,160-165` selects windows through `owner_of()`. `capture()` at lines 141-158 still uses `title_of()` for the manifest. Searches for `_QUBES_VMNAME`, `title-fallback`, `admin.vm.tag.*` and `qvm-tags` confirmed the existing helpers and callers. | Keep the manifest and the single ownership check.
- `dom0/15-install-window-screenshot-service.sh:33-34` still calls `win-idd-testbed` unforgeable from a VM. The retained Set grants explicitly allow the dev qube to apply it. | Delete the parenthetical claim.
- `dom0/15-install-window-screenshot-service.sh:170` says no window matched, but `i` counts successful captures at line 154. A matching window can fail capture at lines 149-156. | Drop the claim that none had the property. Keep the scan count and nonzero exit.
- `mgmt/harness/quick-upgrade.sh:472` documents manual tag removal; it does not execute it. Lines 469 and 473 set two tags. | Correct the caller inventory. Keep Remove for the documented operation.
- No tests changed or need deletion. The existing installer self-test at `dom0/15-install-window-screenshot-service.sh:189-220` checks for an actual PNG. The supplied live results cover both refusals and successful captures on the earlier equivalent executable code. | Record the final tree's pending rerun separately. No unrelated operators, defaults or manifest fields changed.

CHOICE: n/a

VERDICT: ship
