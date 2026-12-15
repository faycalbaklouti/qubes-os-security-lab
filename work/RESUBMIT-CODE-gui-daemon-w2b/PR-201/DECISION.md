# QubesOS/qubes-gui-daemon#201: keep the code, reword one commit subject

Decision: keep. The tree stays `6ec1c6d2`; only the commit messages change. The second commit's subject has 63 characters, which the commit-message checker fails (91.7% of this repository's human subjects have at most 60 characters, guide section 5).

## The PR as it is (head deb2196a, two commits)

`git diff --shortstat origin/main...pr201`: 1 file changed, 18 insertions(+), 16 deletions(-).
Nobody has commented on or reviewed it (GitHub snapshot of 2026-12-15T11:00:23Z).
The code and commit messages were written by Claude Opus 5.5 (RESUBMIT-ATTRIB), which is an allowed writer under the rule of 15 Dec.

| Commit | What it does |
|---|---|
| 2cd53ce8 "Recognize xfce4-screensaver as a screensaver by default" | adds `xfce4-screensaver` to the default list and to `--help` (the man page is generated from it) |
| deb2196a "Keep VM popups below the screensaver when they are mapped again" | `restack_windows()` searches the whole stack and moves the window only when it is above the locker; `handle_map()` restacks before mapping and raises only when no locker is found |

`style-check --kind shape`: WARN size (34 changed lines). `--kind commit-msg`: FAIL on deb2196a's subject (63 characters).

## Why keep

- It answers a user report: QubesOS/qubes-issues#10465. marmarek explained there that VM windows can appear above the locker because "we have a hack that tries to moves them below, but that's reactive and probably exactly the thing you observe". The PR fixes that hack, not a new mechanism.
- Owner: `restack_windows()` decides where an override-redirect window goes relative to keep-on-top windows, and `handle_map()` is its only caller. The default list is set in `parse_cmdline()`. Nothing else in the diff computes the same thing.
- Each hunk is needed. Without the full-stack search, a popup that is already below the locker is raised above it when it is mapped again. With the full search, the window can be below its goal, so the `assert()` becomes a condition. Restacking before `XMapWindow()` keeps a new popup from being drawn above the locker during the `XQueryTree()` round trip. The `--help` text is the man page's source.
- The size is 34 changed lines, 4 above the C3.1 mark: 13 are comment lines, 6 move the existing raise before `XMapWindow()`, 6 add the default name and its `--help` text, and 9 remove the `break` and turn the `assert()` into a condition.
- The two commits fix two independent causes (the list helps nothing for xscreensaver users; the restack fix helps both lockers), so they stay separate, as in QubesOS/qubes-gui-daemon#187.
- The kind stays `[bug:mid]`: the cross-family check SEC-KIND-XFAM (Claude Opus 5.5, 14 Dec) kept it, because keyboard input stays with the locker and no input capture was shown.

## The change

Commit 2's subject becomes "Keep qube popups below the lock screen when they are mapped" (59 characters), which covers first and later maps. Both commits end with the bare `QubesOS/qubes-issues#10465`, the repository's usual form, and say "qube" where they mean the user-facing thing. Both messages were reworded once more after round 2 of the council. New heads `cb42c0fe` and `ddaad4b7` (author dates kept); the tree is the same (`6ec1c6d2`), so the earlier proof still applies to the code.

The stacking test of 15 Dec on Qubes OS 4.3.2 on real hardware adds the `main` arms the earlier proof didn't have (`proof-for-publish/QubesOS__qubes-gui-daemon__201-stacking/`): with packages built from `main` a qube's popup is above a screensaver window in every mapped sample, with `main` and the name given in about half, with the PR branch in none, with `main` again in all.

## Overlap with other open PRs

QubesOS/qubes-gui-daemon#194 (Janik Besendorf) adds `kscreenlocker_greet` to the same default list, and our QubesOS/qubes-gui-daemon#193 changes the code around the same `XMapWindow()` call in `handle_map()`. Whichever lands later needs a small rebase; the PR already says so.
