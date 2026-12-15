# Facts for the text of QubesOS/qubes-gui-daemon#201 (code kept, commit messages reworded, 15 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final tree (`6ec1c6d2`, the same as the PR head), the published proof of 13 Dec and the stacking test of 15 Dec. Nothing here is taken from the body now on the PR. The thread had no comment and no review (GitHub snapshot of 2026-12-15T11:00:23Z).

Places: V visible, F fold, P proof folder only, X drop; reasons S symptom, C cause, W why this fix, T verification, L limit, R reference.
`PROOF_URL` stands for the earlier proof, published at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/dff2dc43ef22e1e41af797f2f3702dfa9b8ccb81/proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/README.md. `PROOF2_URL` stands for the stacking test, `proofs/QubesOS__qubes-gui-daemon__201-stacking/` once the judge has published it (in this lane `proof-for-publish/QubesOS__qubes-gui-daemon__201-stacking/`).

## The change as it is now

- Two commits (ids in `push.md`), tree `6ec1c6d21e4030be79a64b3b4a2a2d4c894bf5a3`, parent `4d8c2519ec7037d4cf7199404505418d343e401d`. The tree is the PR head's; only the commit messages changed. Commit 2's old subject had 63 characters, which the commit-message check fails.
- Commit 1, "Recognize xfce4-screensaver as a screensaver by default": adds `xfce4-screensaver` to the default list of screensaver names and to the `--help` text (the man page is generated from it).
- Commit 2, "Keep qube popups below the lock screen when they are mapped": `restack_windows()` looks for a screensaver in the whole stack and moves the window down only when it is above it; `handle_map()` restacks before mapping and raises only when no screensaver was found.
- Diff against `main`: `gui-daemon/xside.c`, 18 insertions, 16 deletions (13 comment lines).
- Title: "Keep qube popups below the lock screen [bug:mid]" or the current title with the tag; kind `bug` (keyboard input stays with the locker; the cross-family check SEC-KIND-XFAM kept `[bug:mid]` on 14 Dec).

## Facts

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | On Qubes OS 4.3 a qube's popup windows (menus, tooltips, its own notification bubbles) can be drawn above the lock screen. | V [S] | QubesOS/qubes-issues#10465; `PROOF_URL` |
| 2 | Who: anyone who locks the screen while a qube maps override-redirect windows; seen more with animated screensavers, as in the report. Notifications through the default notification proxy are drawn by dom0 and did not show through (0 of 1306 frames). | V [S], one sentence | `PROOF_URL`, "Result" |
| 3 | Cause 1: the default screensaver name list has only `xscreensaver`, and R4.3 locks with xfce4-screensaver, so qubes-guid doesn't treat its windows as a screensaver. | V [C] | `gui-daemon/xside.c`, `parse_cmdline()` |
| 4 | Cause 2: `restack_windows()` stops its search at the qube's window. A popup that is already below the screensaver (moved there at an earlier map, or created before the screen was locked; unmapping doesn't change the stacking order) is then raised above the lock screen by `handle_map()`. | V [C] | `xside.c` on `main`; marmarek on #10465: the guard is "a hack that tries to moves them below, but that's reactive" |
| 5 | The fix keeps that guard and makes it hold: search the whole stack, raise only when no screensaver is found, and restack before mapping so a new popup isn't shown above the lock screen while the stacking order is queried. | V [W] | the diff |
| 6 | Result on the lock screen (earlier proof, Qubes OS 4.3.2 in a nested lab, qubes-gui-daemon 4.3.20 with the two commits as RPMs, the whole screen captured at 41-50 frames per second for 60 s): popup frames with the stock package 19 of 2841 (blank saver) and 150 of 2473 (animated saver); with the first commit only 5 of 2501 and 89 of 2635; with both commits 0 of 3030 and 0 of 2769; unlocked control 76/226, 73/213, 82/244. One stock frame as a picture. | V [T], table of 3 rows and one screenshot | `PROOF_URL` |
| 7 | The functions the PR changes in the stacking path (`restack_windows()`, `handle_map()`, `should_keep_on_top()`) are byte-identical in 4.3.20 (0542143) and `main` (4d8c2519); the 17 `xside.c` commits in between touch clipboard and border code. | F (one sentence V if the text says where it was tested) | `git diff v4.3.20 origin/main -- gui-daemon/xside.c`, function comparison in the lane notes |
| 8 | Stacking test on `main` (15 Dec, Qubes OS 4.3.2 on real hardware): with packages built from `main` the popup is above a window with xfce4-screensaver's class in every sample in which it is mapped (32,581 of 32,581); with the PR branch in none (0 of 30,235); with `main` reinstalled again in all (29,408 of 29,408). | V [T], one sentence + the table below | `PROOF2_URL` |
| 9 | Regression checks (earlier proof): unlocked, the popup is still drawn above other windows, including a qube window under it; qube windows and notifications work; locking with a qube window open hides it; unlocking works. | V one sentence; traces F | `PROOF_URL` |
| 10 | Build: `make all BACKEND_VMM=xen` with `-Werror` on each commit, 12 compiler calls, 0 warnings; the generated man page in the built package reads "default: xscreensaver, xfce4-screensaver"; `black` and the Python tests pass. | F | `build/` in `PROOF2_URL`; man page read from the built qubes-gui-daemon RPM |
| 11 | Overlap: QubesOS/qubes-gui-daemon#194 (another contributor) adds `kscreenlocker_greet` to the same default list (text conflict on two lines), and our #193 changes the code next to the same `XMapWindow()` call (merges cleanly, tested). Whichever lands later needs a small rebase. | V [R], one sentence | test merges in the lane notes |
| 12 | Not tested: real hardware with the real lock screen (the earlier run was nested), xscreensaver (not installed on R4.3), sys-gui. | V [L], one sentence | — |
| 13 | Issue line in the PR text: `Related to QubesOS/qubes-issues#10465` (the reporter's setup isn't confirmed, so not `Fixes`). | V [R] | — |

## Stacking test on main (15 Dec 2026)

Source: `PROOF2_URL`, `logs/t201x.log`. A nested X server in dom0 with `shmoverride.so` preloaded; a full-screen override-redirect window with the class of xfce4-screensaver's lock window stands in for the lock screen; `qubes-guid` for a throwaway qube runs on it with the arguments `qvm-start-daemon` uses; the qube maps one 480x160 popup for 50 ms every 100 ms; the stacking order is read for 20 s per build.

| Build installed in dom0 | samples | popup mapped | popup above the screensaver window | Place |
|---|---|---|---|---|
| `main` 4d8c2519 | 66,326 | 32,581 | 32,581 | V |
| `main` with `--screensaver-name xfce4-screensaver` | 61,632 | 30,068 | 14,922 | V or F (it shows why commit 2 is needed: commit 1 alone is the name) |
| PR branch | 61,482 | 30,235 | 0 | V |
| `main` again | 59,990 | 29,408 | 29,408 | V |

- Why the second row is about half: with the name given, the first map moves the popup below the screensaver window; at the next map the popup is already below it, the search stops at the popup, and `handle_map()` raises it again. [C] for cause 2, F.
- The real lock screen wasn't used in this run (a stand-in window); the earlier proof (`PROOF_URL`) covers the real xfce4-screensaver lock screen with qubes-gui-daemon 4.3.20, whose stacking functions are the same as on `main` (fact 7). [L] if the text says where it was tested.
- No screenshots in this run: the popup is shown for 50 ms at a time, so the counts come from the stacking order. X for the PR text.

## Models (for the `Models used:` line; from the attribution record and the lane records)

- finding: none (the problem was reported by a person, QubesOS/qubes-issues#10465; attribution record)
- verification: Claude Opus 5.5 (lane IF9, 13 Dec; the stacking test in this lane, 15 Dec)
- patch: Claude Opus 5.5 (both commits, 13 Dec; the reworded messages in this lane)
- review: GPT 6.3 Astra and Gemini 4 Neon (council RESUBMIT-gui-daemon-w2b-201); Gemini 4 Carbon was asked in each round and timed out
- text: the prose step (the body on the PR now is by Claude Opus 5.5)
