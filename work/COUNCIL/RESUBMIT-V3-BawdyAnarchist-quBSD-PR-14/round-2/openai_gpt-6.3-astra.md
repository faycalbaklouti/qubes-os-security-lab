BLOCKING: none

NON-BLOCKING:
- Smallest fix | Clear the corresponding modifier flag on release; the diff does only that.
- State ownership | `process_x_events()` owns both flags. `c_code/xephyr-xclip.c:771` clears Ctrl and `:773` clears Shift. The existing press handlers at `:761,763` set them. No duplicate computation, filtering or scheduling was added.
- Existing helpers | Searched the supplied source for `ctrl_dn`, `shift_dn`, `XI_RawKeyRelease`, `t_paste`, `reset_g_clip()` and `handle_focus_change()`. The existing `g_keys` comparisons already identify both sides. Neither reset helper owns host modifier state. `DECISION.md` reports no repository test fixture.
- Deletions and tests | Keep both assignments. Removing either leaves its shortcut affected. No branches or tests were added or changed. The reported FreeBSD checks exercise clipboard delivery and denial, not just a guard.
- Behaviour beyond the bug | No operators, defaults, timing limits or existing tests change. Releasing either Ctrl while both are held clears their shared flag, so Ctrl+V can be denied until another Ctrl press. The same applies to Shift+Insert. This limitation does not justify expanding the patch.

CHOICE: n/a
VERDICT: ship
