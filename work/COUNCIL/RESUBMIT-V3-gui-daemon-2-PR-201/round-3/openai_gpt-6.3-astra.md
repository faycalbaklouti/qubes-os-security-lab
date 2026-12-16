BLOCKING: none

NON-BLOCKING:
- The smallest fix is to recognize `xfce4-screensaver` by default, find the lowest locker even above the popup, and settle stacking before mapping. The diff does only that. | Keep both commits.
- `gui-daemon/xside.c:3785-3811` owns the stacking decision in `restack_windows()`. `handle_map()` applies it at `:3865-3868`; `:3870-3874` handles redraw separately. `parse_cmdline()` owns the defaults at `:4894-4897`, documented at `:4568`. | No duplicated stacking decision to remove.
- I searched the repository for screensaver names, stacking helpers, X11 map and raise calls, and test fixtures. `should_keep_on_top()` at `gui-daemon/xside.c:3728-3757` already checks visibility and class against `MAX_SCREENSAVER_NAMES` (`gui-daemon/xside.h:74`). | Retain the existing helper. The only test module is for microphone handling.
- `gui-daemon/xside.c:3796` has a redundant `current_pos != -1` check. Once `goal_pos != -1`, `current_pos > goal_pos` already excludes `-1`. | Optional deletion of that conjunct. No whole hunk, branch or test needs removal. No guard-only tests were added.
- Explicit `--screensaver-name` arguments still replace the defaults. The new ordering comparison replaces an assertion that no longer holds. Ordinary managed windows and existing tests are unchanged. | No unrelated behavior change.
- `DECISION.md:20` names tree `c9ecae89`, but the supplied final commit `3dfd414a` resolves to `ad887d7d2464b44082eb40e3e6312a4f45a7b07f`, containing the reviewed `xside.c` blob `28f16ace`. | Record the actual reviewed tree before submission. This was a source review; I did not rerun the build or live GUI tests.

CHOICE: n/a

VERDICT: ship
