# Responses, council RESUBMIT-gui-daemon-193 round 2 (patch)

Author of the patch and of these responses: anthropic/claude-opus-5-5 (refusal fallback for anthropic/claude-fable-5-2). The fable-5-2 critic returned only a preamble without the required sections, so it is not a critique; gemini-4-carbon replaced it.

`git diff --shortstat origin/main`: round-2 input 1 file changed, 26 insertions(+); after this round 1 file changed, 37 insertions(+). The growth is the parent check in `handle_map()` (GPT B1), which the live run shows is needed (below). The validator hunk and the forward declaration are gone.

Live evidence, bare-metal Qubes OS 4.3.2 dom0, xfwm4 4.18.0, KSM off (t193e.log). Race tries: never-mapped window, `MSG_MAP`, `MSG_UNMAP`, 0-10 ms, `MSG_MAP` with override-redirect and `MSG_CONFIGURE` to 0,0 in the same write; 15 tries per delay, 7 delays.

| Build | Minimized case, framed with the flag | Race, framed with the flag | Flag cleared before the qube's move was handled |
|---|---|---|---|
| `main` | 5/5 | 90/105 | - |
| reparent-time clear only (the round-2 B.2, no validator rule) | 5/5 | 27/105 | 3 of 63 windows |
| this revision | 0/5 | 0/105 | 95 of 95 windows |
| `main` again | 5/5 | 90/105 | - |

## openai/gpt-6.3-astra

- B1 correction instead of prevention: fixed in the owner of the decision. `handle_map()` now asks the X server for the window's parent right after setting the flag and before any move, raise or map, and clears the flag if the window is in a frame. xfwm4 frames under a server grab and skips override-redirect windows (`clientFrame()`: `myDisplayGrabServer()`, `XGetWindowAttributes()`, `if (attr.override_redirect) goto out;`), so after the flag lands it can no longer frame the window, and a frame made before is seen by the query. `handle_map()` already does an `XQueryTree()` round trip for every override-redirect map (`restack_windows()`). The table shows the difference: with the reparent-time clear alone the qube's move was handled first in 60 of 63 windows; with the check, never. The reparent-time clear stays for window managers that frame without a grab: i3's `manage_window()` checks the flag and reparents after many round trips, without a grab.
- B2 test of prevention and normal use: fixed with the run above (prevention as the order in qubes-guid's log) and the must-keep list on `main` and the revision; the full-screen screenshots are in the proof folder.
- B3 commit claims: fixed, the message now names both mechanisms and their limit (i3).
- N1 keep the rule in the validator: rejected. The validator decides from qubes-guid's own state; whether the window is in a frame must be answered by the X server after the flag lands, which only `handle_map()` can do. The validator stays unchanged.
- N2 reparent handler calls the full validator, log accuracy: fixed, the clear is guarded on `local_frame_winid && override_redirect`, and the log line names the frame condition only.
- N3 duplicated attribute reset: fixed with one helper, `clear_override_redirect()`, used by both new call sites. `handle_dock()` is left as is (unmapped window, not part of this bug). C3.7 count, `XChangeWindowAttributes(... CWOverrideRedirect ...)`: 3 places on base (`moveresize_vm_window()`, `handle_map()`, `handle_dock()`), 4 on head (the helper); `moveresize_vm_window()` can't be reused because its move must not happen on a framed window.
- N4 comment wording and line width: fixed.
- N5-N8 commit sentences: fixed (style-check: 0 warnings).
- N9, N10: kept.

## ai-gateway/gemini/gemini-4-neon

- B1 unguarded reparent check, validator call, forward declaration: fixed, guarded directly; no validator call; no forward declaration.
- B2, B3 commit paragraphs: fixed.
- N1 remote window id in the log: fixed.
- N2 "a malicious qube", "unmap+map": fixed.

## ai-gateway/gemini/gemini-4-carbon

- N1 line width, comment wording, `same-stmt` warning: the long validator call is gone; comments rewritten; the C3.7 note is above and in the lane notes.
- N2-N6 commit opening, sentence 1-5: fixed in the rewritten message.
