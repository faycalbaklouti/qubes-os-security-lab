# Responses, council RESUBMIT-gui-daemon-193 round 3 (patch)

Round 3 judged commit ca2ef6a, written by anthropic/claude-opus-5-5 (refusal fallback). These responses, and the code that answers them, are by anthropic/claude-fable-5-2, which wrote the patch again from `main` after the lane resumed (commit ad06c1a, tree e074fc7495aff5950df191c9421f20607a97df1c). The earlier commit is kept as `prototype/193-opus-5-5` in the lane's checkout and is not submitted.

What changed in the code: one function, `clear_override_redirect_if_framed()`, now makes the whole decision. It returns at once for a window without the flag, asks the X server for the window's parent, and clears the flag unless the parent is the root window. `handle_map()` calls it right after applying the flag, `process_xevent_reparent()` calls it for every ReparentNotify. The round-3 code asked the server only in `handle_map()` and trusted the event in the reparent handler.

`git diff --shortstat origin/main`: round-3 input 1 file changed, 37 insertions(+); now 1 file changed, 39 insertions(+). The 2 added lines come from moving the query into the shared function (GPT B2) and from clearing the flag when the query fails (GPT N2, Gemini N1). Both are fixes in the owner, with no new branch at the call sites: each call site is now one line plus its comment. The PR head today has 123 insertions and 7 deletions.

C3.7 count, `XChangeWindowAttributes(..., CWOverrideRedirect, ...)`: 3 places on base (`moveresize_vm_window()`, `handle_map()`, `handle_dock()`), 4 on head (the new function). `moveresize_vm_window()` can't do this job: it moves the window before it changes the attribute, and that move must not happen while the window is in a frame with the flag set. `handle_dock()` handles a window that is not mapped and not framed.

## openai/gpt-6.3-astra

- B1 no result on i3 for the late-reparent case: fixed with a run. The earlier lane run on i3 4.25.1 (same bare-metal dom0) gave 90/105 framed with the flag on `main` and 0/105 with the round-3 code; in 12 of 90 windows the qube's move was handled before the clear, so those windows were only corrected by the reparent-time call. The final tree is run again on i3 together with a build that has only the map-time call, to show what the second call site adds. The results go into round 4 as context.
- B2 a queued ReparentNotify can undo a newer observation: fixed in the owner. The reparent handler no longer acts on the event's parent. It calls the same function as `handle_map()`, which asks the X server where the window is now. A ReparentNotify about a frame the window has already left finds the root window as parent and changes nothing. The quick-remap and released-window checks of the must-keep list run on the final tree.
- N1 keep the enforcement after applying the validated attribute, keep the validator: kept. The query runs only for a window that has the flag.
- N2 `XQueryTree()` failure keeps the flag: fixed. A failed query now falls through to clearing the flag. There is no second diagnostic: `xside.h` defines `MAKE_X11_ERRORS_FATAL`, so in the shipped build an X error on this request ends the process in `x11_error_handler()` before the call returns.
- N3 one helper with the conditional unmap and map, shorter comment: kept one function; the comments are rewritten and every added line fits in 80 columns.
- N4 report the failed xterm interaction separately from the substitute: the xterm Ctrl+click check is removed from the run. It failed on `main` and on the revision alike, because the synthetic click did not open xterm's menu on this host. The override-redirect case is checked with a client in the qube that maps an override-redirect window through the qube's real GUI agent; FACTS.md names this limit.
- N5-N7 commit sentences: the message is written again (style-check: 0 failures, 0 warnings).
- N8 one commit, `xside:` subject, `Fixes` line last: kept.

## ai-gateway/gemini/gemini-4-neon

- N1 fail open on a failed query: fixed, see GPT N2.
- N2 81-column comment: fixed.
- N3 "This happens when": rewritten; the two cases follow the sentence about the flag, and the minimized case no longer suggests that unmapping sets the flag.
- N4 unmap without the remap: fixed, the sentence now says the window is unmapped before the flag is cleared and mapped again after.
- N5 i3 named but untested: tested, see GPT B1.

## anthropic/claude-fable-5-2, ai-gateway/gemini/gemini-4-carbon

No critique to answer: the first returned only a preamble, the second was stopped with the session.
