BLOCKING: none

NON-BLOCKING:
- `org_qubes_os_initial_setup/gui/spokes/qubes_os.py:757` | Saving the keyboard choice in `QubesOsSpoke.apply()` is the smallest fix, and the diff does only that.
- State ownership | `apply()` owns the GUI write. Line 757 is the only new write (zero on base, one on head). `refresh()` at line 695 reads the same property. No duplicate computation, filtering or scheduling.
- Existing helpers | Searched `allow_usb_keyboard`, `allow_usb_mouse`, `get_selected()` and the repository fixture inventory. `QubesChoiceBase.get_selected()` at lines 79–84 already handles disabled choices. Line 756 uses the same helper for the mouse. No fixture exists.
- Deletions | None. No additional branches, guards or tests. The single-line assignment follows [fepitre’s review](https://github.com/QubesOS/qubes-anaconda-addon/pull/30#discussion_r4946199391). The supplied AST comparison confirms that removing the wrapping parentheses preserved the previous revision’s semantics.
- Scope | Only the effective keyboard choice now persists. No operators, detection defaults, public interfaces or existing tests change.

CHOICE: n/a

VERDICT: ship
