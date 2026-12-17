# Plan: rebase QubesOS/qubes-gui-daemon#201 onto `main` after #193 (17 Dec 2026)

Author: Claude Opus 5.5 (writer lane REBASE-GUI-DAEMON-201-20261217; Fable unavailable at start, family.note).

## Problem

marmarek merged #193 at 13:55 UTC as a fast-forward (`main` cd07eadd, tree 04b30a80). It makes `handle_map()` call the new `map_vm_window()` instead of `XMapWindow()`, and #201's second commit moves the override-redirect restack to just before that call, so GitHub marks #201 as conflicting (`mergeable_state: dirty`). Commit 1 and the rest of commit 2 apply cleanly; the conflict is that one hunk.

## Options

- A. Keep `main`'s `map_vm_window()` call and put #201's restack-and-raise block right before it (the PR's design, reviewed and tested; only the conflicting line changes).
- B. Move the restack-and-raise into `map_vm_window()`, for override-redirect windows.
- C. Take the PR's side of the hunk (a bare `XMapWindow()`).

## Trade-offs

- A: the diff against `main` keeps the PR's shape (1 file, 18+ 16-). For an override-redirect window `map_vm_window()` is exactly `XMapWindow()`, and managed windows keep #193's tracking. The earlier runs tested the original tree; the rebased branch gets its own run.
- B: the only other caller, `moveresize_vm_window()`, maps again only after `validate_override_redirect()` forced a window off override-redirect (`handle_configure_from_vm()` passes the current flag, so it can only go from 1 to 0). The restack would never run there. It also mixes stacking into #193's MapRequest helper, which was just merged as reviewed. Beyond the conflict (C3.3, C6.3).
- C: windows mapped through MSG_MAP would no longer set `map_request_pending`, so `validate_override_redirect()` could again change override-redirect of a window the window manager may still frame: QubesOS/qubes-issues#11351 again.

## Invariants, checked on the rebased tree

#193:
1. Every map of a VM window goes through `map_vm_window()`: 2 call sites on `main`, 2 on the branch, no bare `XMapWindow()` of a VM window.
2. The recorded serial is the one of that `XMapWindow()`: the restack calls run before `map_vm_window()` and only for override-redirect windows, for which it records nothing.
3. `validate_override_redirect()`, `process_xevent_mapnotify()` and `handle_unmap()` are unchanged.

#201:

4. Default list `xscreensaver` and `xfce4-screensaver`, and the `--help` text (commit 1, unchanged; `MAX_SCREENSAVER_NAMES` is 10).
5. `restack_windows()` searches the whole stack and restacks only a window above the bottom-most keep-on-top window.
6. An override-redirect window is restacked, or raised when no screensaver is found, before it is mapped; the restack after the map is gone (one stacking check per override-redirect map).
7. `do_shm_update()` and `XFlush()` still run after the map (the order of fba5824).

Both: 8. `restack_windows()` searches only the root's children, on `main` and on the branch; a window it doesn't find is left as it is. The run records the popup's parent in each arm.

## What the maintainers would prefer

A. It's the smallest resolution, and `map_vm_window()` stays the one place that records map requests (`map_request_pending = true`: 1 place on `main`, 1 on the branch; C3.7). marmarek merged #193 as written in that PR, and a rebase shouldn't rework it (C3.5).

## Commits and tests

The same two commits with the same messages (neither names `XMapWindow()` or #193), author dates kept. The repository has no C test harness, so there is no test commit (C4.1; C4.7 has nothing to separate). Each commit builds with the Makefile's `-Werror`; `qubes-guid` is also built with ASan and UBSan (not shipped). The Python tests and black run unchanged.

## End-to-end proof

perf3bm: bare-metal Qubes OS 4.3.2, KSM off, the real Xorg display, under LOCK and LOCK.display. RPMs from the spec of `main` cd07eadd and of the branch go into dom0 one after the other; stock 4.3.20 comes back at the end, `rpm -V` clean, SWAP.log START and END.

1. #201 on the real xfce4-screensaver lock screen (`loginctl lock-session`, `unlock-session`): a qube maps the same 480x160 override-redirect popup every 100 ms for 50 ms, so all maps after the first are remaps. The stacking order of `:0` is sampled against the lock window, and full-screen frames are counted for the popup's colour, with the default blank saver and the animated floaters saver, plus an unlocked control. Arms: `main`, commit 1 alone, branch, `main` again. Frames with the popup are kept; a visually checked full-screen pair (`main` and branch, locked) goes into the Testing fold.
2. #193: its withdraw check and override-redirect reproducer on `main` and on the branch, and its must-keep list (13 checks) on the branch, with run 7 (tree 04b30a80 = `main`, same host and boot) as `main`'s baseline. Each arm logs the hash of the running `qubes-guid`.

## Text

The body says "This overlaps with #193 ..." and that both runs used the PR's original tree; neither stays true. After the shape review, the body is written again from a new fact list (D2.9): no #193 sentence (#194 stays), a new Testing fold with this run, and a disclosure that names the rebase's writer and its cross-family reviewer. The title stays.

## Choice

A, after round 1 (GPT 6.3 Astra chose A; its three blocking points about the test plan and invariant 8 are accepted and folded in above, RESPONSES.md).
