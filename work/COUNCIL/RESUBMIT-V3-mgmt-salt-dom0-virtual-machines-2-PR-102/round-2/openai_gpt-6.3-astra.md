BLOCKING: none

NON-BLOCKING:
- Smallest fix | Keep the three entries for the selected permission and remove their exact counterparts from each unselected include. The single hunk does only that.
- Ownership | `gui_common()` in `qvm/template-gui.jinja:9` owns the state. Line 65 escapes the name, lines 66-68 select the action, lines 69-74 append and lines 76-81 remove. The lookup runs twice, as before, but appears once in the source. Lines 70 and 77 name the same path in mutually exclusive branches. No caller duplicates the decision.
- Reuse | I checked the supplied macro, callers and recorded repository search for `admin-global`, `file.replace`, `file.line`, `blockreplace`, `file.absent`, `mode: delete` and `regex_escape`. `qvm/usb-keyboard.sls:38-41,45-48` already uses `file.replace` with `pattern` and `repl`. No removal helper, shared constant or test fixture was identified.
- Deletions | None. Keep the escaping at line 65 to distinguish `sys.gui` from `sys-gui`, and `backup: False` at line 81 to avoid extra files in the shared include directory. No tests were added or changed. The supplied proof checks observable permissions and file contents, not just guards.
- Behaviour beyond the reported downgrade | Lines 68-81 also remove obsolete `ro` entries on upgrade and both sets when the key is missing, invalid or its pillar top is disabled. Identical handwritten entries are removed too, as the commit explains. The equality operator, shipped `rwx` default and local permissions remain unchanged. The supplied proof reports 15 of 15 checks passing with the fix and 11 failures on both main and the revert. The GPU and VNC variants were rendered only.

CHOICE: n/a

VERDICT: ship
