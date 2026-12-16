# QubesOS/qubes-gui-daemon#201: decision

Decision: keep the design, write the code again in this lane, reword two comments that over-claimed, and give both commits new messages. Kind `pr-revision` (commits change; the machine code doesn't). Written by Claude Opus 5.5 in this lane, 16 Dec 2026.

## Thread state

Open, head `deb2196a9b7acc65a1bc32ed3274e8e094440f5d` (two commits on `main` 4d8c2519), no comment, no review, no label (snapshot 2026-12-16T06:16:18Z). Nobody asked for a change, so no reply.

## Why keep the design

- It answers a user report, QubesOS/qubes-issues#10465, where marmarek describes the current behaviour as "a hack that tries to moves them below, but that's reactive".
- Owner: `restack_windows()` decides where an override-redirect window goes relative to keep-on-top windows, `handle_map()` is its only caller, and `parse_cmdline()` sets the default list. Nothing else in the diff computes the same thing (C3.7: no new repeated expression; `should_keep_on_top()` is reused).
- Each hunk is needed. Without the whole-stack search a popup that is already below the locker is raised above it when it is mapped again. With the whole-stack search the window can be below its goal, so the `assert()` becomes a condition. Restacking before `XMapWindow()` keeps a new popup from being drawn above the locker during the `XQueryTree()` round trip. The `--help` text is the man page's source (`gui-daemon/Makefile`, help2man).
- 34 changed non-test lines, 4 above the C3.1 mark: 13 comment lines, 6 move the existing raise before `XMapWindow()`, 6 add the default name and its `--help` text, 9 drop the `break` and turn the `assert()` into a condition.
- Two independent causes, two commits (#187).

## What changed in this lane

- Every line written again (the PR's code came from lane IF9, Claude Opus 5.5 by its SUMMARY.md, with no readable transcript). Commit 1's tree is the PR's commit 1 tree (`96fa6d7a`).
- Two comments in commit 2 reworded after the plan council: the comment in `handle_map()` promised the popup "never shows up above a screensaver, not even for a moment"; it now says it "isn't shown above a screensaver while the stacking order is queried". The search comment now gives the reason (unmapping keeps the stacking order). Same line count; `.text` of the built `qubes-guid` is identical to the PR head's (`binary-compare.txt`), so the earlier runs apply. After the patch round one more comment line was reworded (the return value of `restack_windows()`), again with the same `.text`. Final tree `ad887d7d2464b44082eb40e3e6312a4f45a7b07f`.
- Commit messages: commit 2's subject had 63 characters (checker limit 60); both now say "qube" for the user-facing thing and end with the bare `QubesOS/qubes-issues#10465`.

## Kind

`[bug:mid]`, kept by the 14 Dec cross-family kind check (SEC-KIND-SWEEP-20261214, held: refused the retitle to `sec`). The tests showed a popup above the locker; they didn't test input.

## Size

`git diff --shortstat` against `main`: PR head 1 file, 18 insertions, 16 deletions; revision the same.

## Overlap

QubesOS/qubes-gui-daemon#194 (Janik Besendorf) adds `kscreenlocker_greet` to the same default list, and our #193 changes the code around the same `XMapWindow()` call in `handle_map()`. These changes overlap with #193 and #194.
