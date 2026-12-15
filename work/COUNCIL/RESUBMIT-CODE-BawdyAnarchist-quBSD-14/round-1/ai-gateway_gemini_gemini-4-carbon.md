1. Clearing `g_clip.ctrl_dn` and `g_clip.shift_dn` to zero instead of setting them to one in the `XI_RawKeyRelease` branch of `process_x_events()` at `c_code/xephyr-xclip.c:771` and `c_code/xephyr-xclip.c:773` is the smallest change that stops plain `v` or `Insert` keystrokes from opening the paste gate after an earlier Ctrl or Shift press. Yes, the diff for tree `30ed3291b92d969a1ac5044eb8c32c7bcec36df2` does only that (one hunk, two lines changed).

2. `process_x_events()` in `c_code/xephyr-xclip.c` owns host raw-key modifier tracking (`g_clip.ctrl_dn` and `g_clip.shift_dn`, declared in `Clip` at `c_code/xephyr-xclip.c:107-108`), setting the flags in its `XI_RawKeyPress` branch (`c_code/xephyr-xclip.c:759-763`), reading them to arm `g_clip.t_paste` (`c_code/xephyr-xclip.c:764-767`), and clearing them in its `XI_RawKeyRelease` branch (`c_code/xephyr-xclip.c:769-773`). In the diff:
- `c_code/xephyr-xclip.c:771` clears `g_clip.ctrl_dn` when a host `XI_RawKeyRelease` detail matches `g_keys.ctrl_l` or `g_keys.ctrl_r`.
- `c_code/xephyr-xclip.c:773` clears `g_clip.shift_dn` when a host `XI_RawKeyRelease` detail matches `g_keys.shift_l` or `g_keys.shift_r`.
No other place in the diff or file computes, filters, or resets either flag.

3. `c_code/xephyr-xclip.c` already provides the integer flags `g_clip.ctrl_dn` and `g_clip.shift_dn` (lines 107-108, documented as zero for up and one for down), the host keycodes `g_keys.ctrl_l`, `g_keys.ctrl_r`, `g_keys.shift_l`, and `g_keys.shift_r` initialized in `initialize_host_x_connection()` (lines 261-264), the `XI_RawKeyRelease` event mask registration (line 249), and the `XI_RawKeyRelease` branch itself (lines 769-773). No separate helper, named boolean constant, or test fixture exists in the repository (`c_code/qubsd_xclip.c` has no XI2 or modifier tracking, and `usr/local/libexec/qubsd/staged/qb-test` is an unrelated shell script exercising `life_generate_rtctx`). Searched: full `git ls-tree` of `pr14`, `c_code/xephyr-xclip.c`, `c_code/qubsd_xclip.c`, `c_code/xephyr-xclip-spec.md`, `docs/Conventions.md`, `usr/local/libexec/qubsd/staged/qb-test`, `git grep` across `c_code/` for `ctrl_dn`, `shift_dn`, `XI_RawKey`, `Xkb`, `XQueryKeymap`, `g_keys`, `g_clip`, `KeyRelease`, and `test`, plus `git log` of `c_code/` (commits `605900a` and `7f33a8b`) and merged PR history (`1acc8f4`, PR #11).

4. None: there are no hunks, branches, or tests to delete, and no tests exist in the diff or repository that exercise a guard instead of a behaviour.

5. No operators, tunable defaults, CLI arguments, or existing tests change beyond fixing the latched modifier state so key release restores the zero state originally written in commit `605900a` (`c_code/xephyr_xclip.c:726-730`) and required by `c_code/xephyr-xclip-spec.md`. Releasing one left/right Ctrl or Shift key while the opposite-side key remains held clears the shared boolean flag (failing closed, matching the existing single-flag `Clip` struct without adding state beyond the bug). On the author's commit-subject question, the prefix on commit `286891d54e1e81392872bb0bddd7c9bd98072251` should not be removed: `docs/Conventions.md` specifies shell conventions only and sets no commit-subject rule, no maintainer comment asks to drop prefixes, `style_check.py --kind commit-msg` passes with zero failures and zero warnings at 51 characters (within the repository p90 of 58), and replacing an already-open signed commit only to drop the component prefix would force-push an unchanged tree for no functional gain.

BLOCKING: none

NON-BLOCKING:
- Commit subject prefix on `286891d54e1e81392872bb0bddd7c9bd98072251` | Keep the existing signed commit as is rather than amending and force-pushing an open, unreviewed PR with an identical tree, since `docs/Conventions.md` has no commit-message rule and `style_check.py` reports zero warnings.

CHOICE: n/a
VERDICT: ship
