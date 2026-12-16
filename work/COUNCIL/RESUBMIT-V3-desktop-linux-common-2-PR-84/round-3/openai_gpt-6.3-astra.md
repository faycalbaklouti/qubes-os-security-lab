BLOCKING: none

NON-BLOCKING:
- Smallest fix | Skip whitelist entries containing `/` when deriving icon names. The diff does only that.
- State ownership | `Appmenus.appicons_create()` owns `expected_icons`. `qubesappmenus/__init__.py:564-565` computes and filters it once. No duplicate filter or scheduling change.
- Existing helpers | Searched `qubesappmenus` and `qubesappmenusext` for whitelist handling, basename checks and icon helpers. `appmenus_create()` already matches basenames at `__init__.py:359-365`. `get_whitelist()` does not reject paths. The test reuses `TC_00_Appmenus`, `template_icons_dirs()` and `icons_dir()`.
- Deletions | None. `qubesappmenus/tests.py:588-607` checks observable file contents and generated icons. The recorded runs fail at line 605 on base and revert, and at line 606 with the basename variant. Both assertions earn their place.
- Scope | The filter applies to both `menu-items` and the legacy whitelist file. No existing operators, defaults, public interfaces or tests change. The final tree passes all 23 recorded tests.

CHOICE: n/a

VERDICT: ship
