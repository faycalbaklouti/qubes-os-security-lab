BLOCKING: none

NON-BLOCKING:
- Smallest fix | Save the effective USB keyboard choice alongside the mouse choice in `QubesOsSpoke.apply()`. The diff does only that.
- State ownership | `gui/spokes/qubes_os.py:757-759` is the sole new write. `refresh()` already reads the property at line 695. `QubesInitialSetup` owns the saved value in `service/qubes.py:116,152-156`. No computation, filtering or scheduling is duplicated.
- Existing helpers | Searched both trees for `allow_usb_keyboard`, `AllowUsbKeyboard`, `get_selected`, `CamelCaseWrap`, `bool_options` and `usb-keyboard`. The assignment reuses the dependency-aware getter at `gui/spokes/qubes_os.py:79-84` and the existing D-Bus setter at `service/qubes_interface.py:173-175`.
- Deletions | None. The assignment is 90 columns unwrapped, beyond the repository's 88-column convention. There are no new branches, tests or guard-only assertions. Neither tree contains test fixtures.
- Scope | Disabled keyboard choices now save `False`, consistent with the adjacent mouse choice. Hardware defaults, operators, TUI, Kickstart and task scheduling remain unchanged. This was a source review, not a live installer test.

CHOICE: n/a
VERDICT: ship
