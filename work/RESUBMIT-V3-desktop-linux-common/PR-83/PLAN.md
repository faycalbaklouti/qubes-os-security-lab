# Plan: revision of QubesOS/qubes-desktop-linux-common#83 (lane RESUBMIT-V3-desktop-linux-common)

Problem: when an unnamed disposable is created, the qubesd appmenus extension asks the GUI qube for a menu update.
qubesd waits for that call before the disposable starts. More updates follow (menu-items copied from the disposable
template, preloaded disposable used), and none of them does anything, because qvm-appmenus makes no menus for a
DispVM with auto_cleanup set. The open head (9428ee94) adds a helper called from five handlers (19 non-test lines)
and a 97-line event-replay test harness, with the test and fix in one commit.

## Options

A. Keep the head's code: five handlers each decide not to schedule an update. This spreads one decision over five
   places, misses callers it doesn't guard (queued updates replayed when the GUI qube starts), and needs the harness.
B. One early return at the top of `update_appmenus(vm)`, the only function that asks the GUI qube, before `vm.guivm`
   is read, with the condition qvm-appmenus uses. Then one unit test in `TC_00_Appmenus` with the `TestVM` stand-in.
   3 + 18 lines, every caller covered, `create_on_disk()` untouched (no conflict with #81).
C. Make `qubes.UpdateAppMenusFor` in the GUI qube exit early: qubesd still waits for the qrexec call.

## Maintainers' preference, with evidence

B. The repository guide's Avoid list has "New helper functions next to an existing one that could take a parameter",
and marmarek's "better extend `_is_old_path`, instead of adding separate function" (#59). marmarek also named "the
amount of duplication" in our core-admin#999 (Matrix, 14 Dec). `update_appmenus()` already holds the other per-qube
"don't ask" checks (no GUI qube, GUI qube not running).

## Council

This is the same plan that lane RESUBMIT-CODE-desktop-linux-common-w2 put to two plan rounds on 15 Dec
(COUNCIL/RESUBMIT-CODE-dlc-w2-83: round 1 GPT 6.3 Astra, 2 blocking points answered with extra live checks; round 2
GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, clean). That lane's transcript wasn't found, so this lane rewrote the
code and tests itself (Claude Opus 5.5) instead of reusing them. Patch round 1 and shape round 2 ran here
(COUNCIL/RESUBMIT-V3-desktop-linux-common-PR-83).

Chosen: B.
