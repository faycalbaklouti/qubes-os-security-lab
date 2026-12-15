# PR-484 decision: rewrite

QubesOS/qubes-manager#484 "clipboard: enforce size limit and update metadata on dom0 copy [bug:mid]",
head `4d4202a404c1` on main `55a87fe7ae5d` (both unchanged on 15 Dec, `git ls-remote`).
Decision written by Claude Opus 5.5 (writer gate: Fable 5.2 unavailable, 15 Dec 11:55 UTC).

## What the maintainer asked (C6.1, C6.3)

marmarta, 2026-12-10T12:31:23Z (https://github.com/QubesOS/qubes-manager/pull/484#issuecomment-7586092125):
"Ok, that makes more sense, and yeah, I think we forgot this when adding support for images. Still, please do
write as a person, the AI-written stuff is hard to read ... But also, please do not use ctypes there, definitely
not a good idea. Not sure which makes for the cleanest and least over-engineered solution, but ctypes is not it."

In one sentence: fix the forgotten dom0 copy in the least over-engineered way, without ctypes, and write as a person.

- Asked for: no ctypes (done in head 4d4202a4 on 10 Dec); the cleanest, least over-engineered solution (not done:
  the head is 286 added lines); text a person can read (for the prose step).
- Not asked for: the empty-text refusal, the umask handling, the lock-file mode change, moving the dialogs after
  the unlock, the `.xevent` file, the two helpers, 193 test lines. All of it goes.

## Why the current code doesn't meet the rules

Baseline `style_check.py --kind shape` on tree 5b32d868 (logs/shape-baseline-4d4202a4.txt): 116 changed
non-test code lines, 121 test code lines, `prod-copy` once and `same-stmt` four times.

| Rule | What the head does |
|---|---|
| C3.1 smallest diff | +91/-24 in clipboard.py for two fixes that need about 15 lines |
| C3.2 no new machinery | `_write_metadata()` and `_write_clipboard_files()`, one caller each; a copy of qui-clipboard's 15-field writer |
| C3.3 nothing beyond the bug | refuses empty text, sets umask 0007, creates the lock 0660 instead of 0666, reorders every error path, writes `.xevent` |
| C3.7 one place per idea | the error message flow rewritten into an `error_msg` state machine next to the old one (checker: prod-copy, same-stmt) |
| C4.3 tests sized to the fix | 193 lines, mocks of `os.open` and `fcntl.flock`, a regex over the metadata text, a umask probe |
| clock | it writes `time.monotonic()` as the X event time; qubes-guid discards a paste whose metadata time is not older than the key press, so the fix rests on Xorg using the same clock |

## Owner note (C1.2)

1. Owner: `copy_text_to_qubes_clipboard()` in `qubesmanager/clipboard.py`, qubes-manager's only writer of the
   global clipboard (Log Viewer's button). The `.metadata` file is qubes-guid's: it writes it on every copy and
   paste, and `clipboard_holds_image()` trusts its `data_type` without checking that it matches `.bin`.
2. Existing code that does part of it: qubes-guid already handles a missing `.metadata` (`METADATA_NO_FILE`,
   "no other operation happened yet", in both the copy and the paste path, also on `release4.3`). The 256,000
   figure is `MAX_CLIPBOARD_BUFFER_SIZE` in qubes-guid, the agent and Simon Gaiser's desktop-linux-manager#361.
   qubes-manager has no metadata writer to reuse; qui-clipboard's `write_metadata()` is GTK code in another package.
3. Siblings: qui-clipboard's dom0 copy truncates `.image` and writes a full `.metadata` (fepitre, 3c27009);
   gtk_utils' `copy_to_global_clipboard()` (Global Config, updater) and the documented manual
   `echo -n dom0 > .source` method leave `.metadata` stale just like Log Viewer. qui-clipboard's reader ignores a
   `.metadata` older than the data file, qubes-guid's reader doesn't.
4. Places this patch will change: `copy_text_to_qubes_clipboard()` (size check before the lock, drop the stale
   `.metadata` under the lock), two module constants, one new test file, its line in `debian/install` and in
   `rpm_spec/qmgr.spec.in`.

## Duplication counts (C3.7)

Filled in after the code: see NOTES.md (`<expression>: N places on base, M on head`).

## Out of scope, tracker notes

- The reader-side fix in qubes-gui-daemon (ignore a `.metadata` older than `.source`) would cover all four
  writers. It is another repository and a new PR, so it is a tracker note (TRACKER-NOTES.md).
- gtk_utils' `copy_to_global_clipboard()` has the same gap; that is our desktop-linux-manager#365, not this PR.
- Upstream code shows the "Error while writing" dialog while it holds `appviewer.lock`, which stalls every
  qube's clipboard until the user clicks OK. It is on main and isn't this bug, so it is a tracker note.

## The rewrite

Recorded in PLAN.md after the council plan round.
