BLOCKING: none

NON-BLOCKING:
- Smallest fix | Save the effective USB keyboard selection when leaving the GUI spoke. The diff does only that.
- State ownership | `QubesOsSpoke.apply()` owns the GUI write at `org_qubes_os_initial_setup/gui/spokes/qubes_os.py:757-759`. `QubesInitialSetup` holds the setting (`service/qubes.py:72,116`). No other changed location computes, filters or schedules it.
- Existing helpers | I searched both spokes and both service files for `allow_usb_keyboard`, `allow_usb_mouse`, `get_selected`, `CamelCaseWrap` and `bool_options`. The assignment reuses `QubesChoiceBase.get_selected()` at GUI lines 79-84, just like the mouse setting at line 756. `refresh()` already reads the keyboard setting at line 695.
- Removals | None. The assignment takes 90 columns unwrapped, exceeding the repository's 88-column convention. There are no added branches, tests or guard-only assertions. The repository guide lists no test fixtures.
- Scope | Detection still sets the initial default. A disabled keyboard checkbox now saves `False`, consistent with the existing selection helper. The Salt condition at `service/tasks.py:262-263` is unchanged. No other operators, defaults, interfaces or tests change.

CHOICE: n/a

VERDICT: ship
