BLOCKING: none

NON-BLOCKING:
- The smallest fix is to recognize `xfce4-screensaver` by default and check both sides of the popup in the stacking order before mapping it. The diff does only that. | Keep both commits.
- `restack_windows()` owns stacking. `gui-daemon/xside.c:3803-3809` finds both positions, `:3814-3825` lowers the popup only when necessary, and `:3829` returns the locker position. `handle_map()` at `:3883-3886` checks once, raises only on `-1`, then maps. | Keep the separate redraw at `:3888-3892`. It does not repeat the stacking decision.
- I searched for `should_keep_on_top`, `restack_windows`, `XRaiseWindow`, `XRestackWindows`, `map_vm_window`, `XMapWindow`, the screensaver list and test fixtures. The patch reuses the existing filter at `gui-daemon/xside.c:3746-3775`, the map helper at `:2089-2096` and the ten-entry limit at `gui-daemon/xside.h:74`. | Keep the merged map helper. No other stacking implementation or applicable C test fixture exists.
- At `gui-daemon/xside.c:3814`, `current_pos != -1` is implied by the other two conditions, but the existing check makes both missing-window cases explicit. | No hunk, branch or test needs removal. No test exercises only a guard.
- The `>` comparison replaces an assertion that no longer holds after the full search. The default and help text change at `gui-daemon/xside.c:4922-4925` and `:4596`. Explicit names still replace the defaults. Managed-window tracking and existing tests are unchanged. | No unrelated behavior change.
- Tree `972b95cfc5d430a80ad695a7662a637d977c19b9` matches the supplied diff exactly. `git diff --check` passed. The supplied shape check reports zero failures and one size warning, explained in `RESPONSES.md`. | This verdict covers the tree shape. The planned live runs are not results I verified.

CHOICE: n/a

VERDICT: ship
