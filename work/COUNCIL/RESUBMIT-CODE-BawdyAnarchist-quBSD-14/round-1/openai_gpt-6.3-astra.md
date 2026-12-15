BLOCKING: none

NON-BLOCKING:
- Smallest fix | Clear each modifier flag on release so a subsequent plain `v` or `Insert` no longer arms paste. The diff does only that.
- State ownership | `process_x_events()` owns both flags. `c_code/xephyr-xclip.c:771` clears Ctrl and `:773` clears Shift. The corresponding presses at `:761` and `:763` and shortcut checks at `:764–767` remain unchanged. No duplicate computation, filtering or scheduling.
- Existing machinery | I searched `ctrl_dn`, `shift_dn`, `g_keys`, `XI_RawKeyRelease`, `reset_g_clip()` and `handle_focus_change()`. The existing keymap at `:259–265` and flag convention at `:107` suffice. Neither reset function nor focus handling owns these flags. The repository inventory identifies no applicable test fixture.
- Removals | Delete neither assignment. Each fixes a separate shortcut. No branches or tests were added, and no test merely exercises a guard. The supplied source and reversed hunk match the recorded fixed and stock blobs.
- Behaviour beyond the bug | Releasing either side while both Ctrl keys or both Shift keys are held clears the shared flag, so the remaining held key may no longer enable paste. This follows from the existing representation at `:107–108`. Keep that limitation outside this fix. No operators, defaults, timing limits or existing tests change.
- Subject prefix | Keep `xephyr-xclip:` on this already signed commit. C5.1 favours omission, consistent with the [merged PR #11](https://github.com/BawdyAnarchist/quBSD/pull/11), but there is no documented maintainer request to reword it. The difference does not justify re-signing and force-pushing this patch.

CHOICE: n/a

VERDICT: ship
