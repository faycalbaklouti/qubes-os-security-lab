# Plan: QubesOS/qubes-gui-daemon#201 (xfce4-screensaver popups), rework of 16 Dec 2026

Author: Claude Opus 5.5 (this lane's writer while Fable 5.2 is constrained).

## Problem

On Qubes OS 4.3, popups that a qube maps as override-redirect windows can show above the xfce4-screensaver lock screen (QubesOS/qubes-issues#10465, a user report; marmarek there: VM windows above the locker come from "a hack that tries to moves them below, but that's reactive"). Two causes: the default screensaver list has only `xscreensaver`, and `restack_windows()` stops its search at the qube's own window, so a popup that is already below the locker (from an earlier map) gets raised above it by `handle_map()`.

The PR (deb2196a, 2 commits, 18+ 16-) fixes both. Its code was written by Claude Opus 5.5 in lane IF9, whose transcript isn't on aws2, so every line was written again in this lane; the tree is identical (6ec1c6d2).

## Options

- A. Keep the code, new commit messages (commit 2's subject has 63 characters; the guide's p90 is 59-62 and the checker fails above 60; "VM" where the user-facing word is "qube").
- B. Only commit 1 (default name). Fixes about half of the samples on `main` (15 Dec stacking run: popup above the stand-in in 14,922 of 30,068 mapped samples with the name given).
- C. Move the raise logic elsewhere (for example into `should_keep_on_top()`). It decides only "is this a locker"; the stacking decision is `restack_windows()`'s, and `handle_map()` is its only caller.

## Trade-offs

- A is 34 changed lines, 4 above the C3.1 mark: 13 comment lines, 6 move the existing raise before `XMapWindow()` (so a new popup isn't drawn above the locker during the `XQueryTree()` round trip), 6 add the default name and its `--help` text (the man page's source), 9 drop the `break` and turn the `assert()` into a condition.
- B leaves the reported symptom.
- QubesOS/qubes-gui-daemon#194 (Janik Besendorf) adds `kscreenlocker_greet` to the same default list, and our #193 touches the code around the same `XMapWindow()` call: whichever lands later needs a small rebase.

## What the maintainers would prefer

A. It fixes the existing hack marmarek described, in its owner, and keeps the two independent causes in two commits (#187). The guide's commit style: unprefixed subjects are sentence case (13 of 13), and the issue line is a bare `QubesOS/qubes-issues#10465` (10 uses).

## Tests and commits

No C test harness, so no test commit. Each commit builds with -Werror (0 warnings, this lane). The tree equals the PR head, so the earlier proofs apply: frame captures of the real lock screen on 4.3.20 (stock 19/2841 and 150/2473 frames with the popup, both commits 0/3030 and 0/2769) and the 15 Dec stacking run on `main` with real hardware (main 32,581/32,581, PR 0/30,235, main again 29,408/29,408). No new run.

## Text

- First: popups from a qube can show above the lock screen on 4.3, and the two causes.
- Visible: two short paragraphs (cause 1 → commit 1, cause 2 → commit 2); the relation to #10465 (Related, not Fixes: notification bubbles drawn inside a qube aren't override-redirect with xfce4-notifyd, and the reporter's setup isn't confirmed); the overlap with #193 and #194 in one sentence.
- Bold Testing fold: the two runs, one decisive table, the screenshot link, untested scope (xscreensaver, sys-gui). Trace fold with the stacking counts.
- Kind `[bug:mid]` stays (SEC-KIND-XFAM kept it on 14 Dec: keyboard input stays with the locker, no input capture shown). Title becomes `Keep qube popups below the xfce4-screensaver lock screen [bug:mid]` ("qube" instead of "VM").

## Choice

A, after round 1 (GPT 6.3 Astra, choice A), with the two over-claiming comments reworded (same line count, identical machine code, tree c9ecae89).
