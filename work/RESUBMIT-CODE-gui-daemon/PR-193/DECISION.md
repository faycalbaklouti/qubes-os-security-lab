# QubesOS/qubes-gui-daemon#193: decision

Decision: rewrite. The code on the PR is not what I would write under the rules of 14 Dec.

## State of the PR, read on 14 Dec 2026 19:51 UTC

- Open, one commit `63761e0a605a` on `main` `4d8c2519ec70` (`main` has not moved).
- `git diff --shortstat` against the base: 2 files changed, 123 insertions(+), 7 deletions(-), all non-test code in `gui-daemon/xside.c` and `xside.h`.
- No review, no inline comment and no issue comment by anyone. The linked issue QubesOS/qubes-issues#11351 has no comment; a maintainer labelled it `security`, `P: major`, `needs diagnosis`, `pr submitted`, `affects-4.3`.
- No judge-queue item, held item or other lane covers a revision of this PR (checked `JUDGE-QUEUE/{items,claimed,done,held}` and `docs/submissions.md`).

## Why the code does not stay

1. Size. 130 changed lines for one missing condition. The PR text itself says a part "can be dropped if a smaller diff is preferred", so the patch carries hunks its author did not need (C0.1, C3.1).
2. Four mechanisms for one state. The patch decides "the window manager has this window" in four ways: `XGetWindowAttributes()` in `handle_map()`, a new `map_request_pending` flag with an X request serial, the existing `local_frame_winid`, and `XQueryTree()` in a new helper (CG1, CG2, C1.3).
3. New machinery. `window_parent_is_root()` has one caller. `map_vm_window()` wraps `XMapWindow()` at three call sites to feed the serial logic, and the serial comparison depends on `XNextRequest()` counting XCB requests (C3.2).
4. The patch adds 52 comment lines that tell the story of the report instead of saying why a line is there (C2.4, C3.6).
5. The commit has the `Co-authored-by: sisyphus-dev-ai` trailer and the subject prefix `gui-daemon:`; the repository uses `xside:` for this file (C5.1, C5.3).

## What the problem needs

Symptom: a qube gets qubes-guid to set `override_redirect` on a window that the window manager holds in a frame. qubes-guid then moves the window itself, relative to the frame, and the window covers the title bar with the qube name and the frame borders.

Cause: `handle_map()` and `validate_override_redirect()` take qubes-guid's own `is_mapped` flag as proof that the window manager has released the window. That is wrong in two cases: xfwm4 keeps the frame of a minimized window, and a `MSG_UNMAP` right after `MSG_MAP` unmaps nothing, so the window manager frames the window afterwards.

Owner: `handle_map()` is the one place that gives an existing window the flag, so the rule "a window in a window manager's frame is not override-redirect" is checked there, with the X server's answer taken after the flag is applied. `process_xevent_reparent()` is where qubes-guid learns that the window manager framed a window, so the same check runs there. Places this patch changes: one new function, `clear_override_redirect_if_framed()`, and one call in each of those two functions.

Existing code used: the transition of Marek's 678d5bd (unmap a mapped window, change the attribute, map it again, so the window manager notices). `moveresize_vm_window()` itself can't be called, because it moves the window before it changes the attribute. `validate_override_redirect()` keeps deciding what a qube may ask for; it can't make this decision, because it also runs before the window exists and has no current answer about the frame.

Sibling handling: `handle_create()` runs before any frame can exist. `handle_configure_from_vm()` can only clear the flag. `handle_dock()` clears the flag of an unmapped window before docking.

Why not the frame qubes-guid already tracks (`local_frame_winid`): it is as old as the last `ReparentNotify` that qubes-guid has processed. In the lab run a build that only cleared the flag on `ReparentNotify` left 27 of 105 race tries framed with the flag, and handled the qube's move before the clear in 60 of 63 windows.

## Must keep working

- A normal window is framed by the window manager and shows the qube name and colour.
- A real override-redirect window (menu, tooltip) still maps as one, with the border qubes-guid draws.
- A window the qube unmapped, and the window manager released, can still be mapped again as override-redirect.
- The override-redirect protection for very large windows still clears the flag.
- Tray icons still dock.
- Minimise and restore from dom0 still work.
- `xfwm4 --replace` keeps windows framed.

## Left out, on purpose

- The pending-MapRequest serial tracking of the PR head.
- Sending the ICCCM synthetic `UnmapNotify` on `MSG_UNMAP`, so the window manager also releases a minimised window: a behaviour change beyond this bug. Tracker note only.
- `_NET_FRAME_EXTENTS` stays on a window after xfwm4 releases it, and `moveresize_vm_window()` keeps subtracting it for a later override-redirect map: present on `main`, not part of this bug. Tracker note only.

## Size

`git diff --shortstat origin/main`: PR head 2 files changed, 123 insertions(+), 7 deletions(-); revision 1 file changed, 40 insertions(+) (39 after round 3; one line more in round 5, where the comment and the log line were made true for a failed query too). More than 30 lines (C3.1) because the check needs the server's answer (query, free, compare), the clear needs the unmap and map around the attribute change for a window that is already mapped, and both call sites share that code; about a third of the lines are comments and the log message. The shape round (council round 7) on the final tree: ship from GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, no removal.

## Who wrote what

The code on the PR today was written on 9 Dec by Gemini 4 Carbon (attribution record `RESUBMIT-ATTRIB/attribution.json`, entry for this PR), which the rule of 14 Dec no longer allows for submitted code. In this lane Claude Fable 5.2 wrote the decision and the round-1 plan. Fable 5.2 then became unavailable (out of credit at 15:03 and 16:07 UTC, and its retry route declined the turn at 16:08 UTC), and the refusal fallback, Claude Opus 5.5, wrote two revisions (the second is commit ca2ef6a) and ran them in the lab. After the lane resumed at 19:17 UTC, Claude Fable 5.2 read that work, wrote the patch again from `main` (tree e074fc7495aff5950df191c9421f20607a97df1c), its commit message, the round-3 responses and the final plan, and ran the lab passes on that tree. After council round 4, Claude Fable 5.2 changed one comment and the log line (tree 3988cdb76f59a7fd2f37bc78f1fe9ce98bd23288, 21:52 UTC) and later reworded the message (commit 39ccffe8455b35fe33454af29314c75eae08a7dc, same tree), and ran the full lab run and the must-keep rerun on that tree. A Gemini model wrote only internal notes during the 15:04-15:10 UTC availability fallback (notes/gemini-internal/); nothing submitted comes from them.
