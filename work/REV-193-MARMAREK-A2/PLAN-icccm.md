# REV-193-MARMAREK-A2 plan: the ICCCM withdraw marmarek asked for on QubesOS/qubes-gui-daemon#193

Problem: when a qube unmaps a window that the window manager minimized, qubes-guid only calls XUnmapWindow(), which changes nothing for an already unmapped window, so the window manager keeps the window in its frame (the interaction behind #193). marmarek (review comment 4946180773, 16 Dec 12:56 UTC): qubes-guid doesn't follow ICCCM 4.1.4 for the iconic -> withdrawn transition; "Can you add the missing SendEvent too? Better move it to a new `handle_unmap`, to not extend `handle_message` too much."

Asked for: (1) the synthetic UnmapNotify after the unmap, as ICCCM 4.1.4 requires; (2) the MSG_UNMAP handling in a new handle_unmap() instead of inline in handle_message().
Not asked for: changes to the other two XUnmapWindow() calls (the override-redirect flip in moveresize_vm_window(), the revert in process_xevent_mapnotify()); any change to the pending-flag logic; clearing map_request_pending on unmap.

## How to send the event
A. Replace XUnmapWindow() with XWithdrawWindow(g->display, vm_window->local_winid, g->screen). Xlib's function is the ICCCM 4.1.4 pair exactly (libX11 Withdraw.c: XUnmapWindow, then XSendEvent to the root window with SubstructureRedirectMask|SubstructureNotifyMask and an UnmapNotify {event = root, window = w, from_configure = False}). One line changed, no new struct in xside.c; the file already uses the sibling XIconifyWindow(g->display, local_winid, g->screen) for the Normal -> Iconic transition (handle_wmflags()).
B. Keep XUnmapWindow() and add an explicit XUnmapEvent plus XSendEvent(g->display, g->root_win, False, SubstructureNotifyMask|SubstructureRedirectMask, ...), as the file does for _NET_WM_STATE client messages. About eight lines; the fields are visible in the diff, but it reimplements an Xlib function.
Preference: A. The repository guide (section 2) says to copy the nearest idiom, and the nearest idiom for an ICCCM state change in this file is XIconifyWindow(); marmarek's review history prefers the smallest change that uses existing APIs (#362 "one-line fix", #484). A comment names ICCCM 4.1.4 and says that XWithdrawWindow() sends the synthetic UnmapNotify, so a reader doesn't have to know Xlib's internals.

## Where handle_unmap() goes and what it holds
A. The MSG_UNMAP body moved unchanged into handle_unmap(Ghandles *g, struct windowdata *vm_window), placed after handle_map() and before handle_dock(), with the file's "/* handle VM message: MSG_UNMAP */" comment style; handle_message() keeps CHECK_LEN(0, UNMAP) and calls it, like the MSG_MAP and MSG_DOCK cases.
B. Also check g->invisible or clear map_request_pending there. Not asked for; the pending flag is cleared by the MapNotify serial check and the invisible mode never mapped the window.
Preference: A (do what was asked, C6.3).

## Commits
A. Two commits after the existing one: "xside: move MSG_UNMAP handling to handle_unmap()" (a pure move, no behaviour change) and "xside: withdraw the window on MSG_UNMAP as ICCCM requires" (the one-line change plus its comment, with the spec reference and marmarek's rationale in the body). Each builds on its own.
B. One commit doing both. The reviewer then has to find the one changed line inside a moved block.
Preference: A. The guide: one logical change per commit, median one file; marmarek asked for clean, reviewable history (#178, #98). No test commit: the repository has no C test harness (guide section 3); the proof is the live run.

## Live test
Bare-metal Qubes OS 4.3.2 (perf3bm, else perf2bm; KSM off, real Xorg :0), RPMs built from the spec in the Fedora 41 container as before. Before (PR head e8336df4 / tree acc76afa) and after (the new tree): the qube minimizes its window (WINDOW_FLAG_MINIMIZE), then unmaps it (MSG_UNMAP); check in dom0 whether the window manager withdrew it (WM_STATE on the local window, the parent window, the taskbar / client list entry) and take whole-screen captures of :0; then the override-redirect reproducer of the earlier rounds (minimized case and race) and the normal-use list (map, minimize, restore, close, menus). Stock 4.3.20 restored with rpm -V clean, throwaway qube removed, lock released.

## Texts
PR body: written again from FACTS.md with prose_writer.py (the facts now include the withdraw), one cut-only prose round. Reply in his thread: what changed (handle_unmap() with XWithdrawWindow(), which sends the synthetic UnmapNotify) and what the live test showed (the window manager now withdraws a minimized window the qube unmaps; the override-redirect results unchanged), one proof link, the parenthesised disclosure. No question.

## Order
The judge checks the shape verdict for the tree, the style checks and the published proof, pushes the branch (two commits on top of e8336df4; a normal push, no history rewrite), sets the body, then posts the reply (in_reply_to 4946180773).

## Decision (after round 1, RESPONSES.md)
- Code: A, A, A as planned and as the critic agreed: XWithdrawWindow() in handle_unmap(), two commits. Written in this session (b267d96e, 6dc76f10 on c56d250f), then rebased onto the signed PR head e8336df4 as 6aed0d57 and 1ea9857f; tree 04b30a80 both times.
- Live test: main, PR head, new tree, PR head again ("reverted"), stock, all on perf3bm in one session (t193wd.sh); the reproducer and the must-keep list on the new tree.
- Texts: written after the run from the measured facts only; FACTS.md rewritten for the new tree.
- Order: the judge's; a normal push, because the branch extends the remote head.
