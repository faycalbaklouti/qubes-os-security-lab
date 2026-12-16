BLOCKING: none

NON-BLOCKING:
- Smallest fix | Remove the conflicting logout default and clear unchanged copies in existing profiles. The diff does only that.
- State ownership | `xfce4-keyboard-shortcuts.xml:21` on the base defines the removed default. `update-xfce-config:50-53` schedules the reset once, and `:55-56` records completion. No duplicate filtering or scheduling.
- Reuse | Searched the checkout for `xfce4-session-logout`, `xflock4`, `reset_xf*`, `UPDATE_CONFIG_DONE`, tests and fixtures. `reset_xfcommand_if_default` at `update-xfce-config:29-34` handles both lists. `reset_xfconf_if_default` at `:13-27` checks the old value. The fourth call handles a different binding.
- Deletions | Keep both functional hunks. At `update-xfce-config:51`, optionally trim the comment after `<Primary><Alt>l`: the reported shortcut opened the logout dialog rather than completing logout. No tests or guard-only assertions to remove.
- Scope | The migration advances from 3 to 4. The lock binding at `xfce4-keyboard-shortcuts.xml:15`, `XF86LogOff` at `:20`, and bindings with changed commands remain intact. No unrelated defaults, operators, packaging or existing tests change.

CHOICE: n/a

VERDICT: ship
