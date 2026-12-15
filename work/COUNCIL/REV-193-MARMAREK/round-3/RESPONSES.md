# REV-193-MARMAREK round 3 (patch): responses

Result: incomplete. GPT 6.3 Astra answered (0 blocking, "ready after the non-blocking changes"). Gemini 4 Neon and Gemini 4 Carbon ended without an answer (empty files, exit 0 after 715 s and 663 s) and are not counted. The next round is the shape round on the tree that ships, so it needs two valid critiques from families other than Anthropic.

Diff size: before this round 2 files, 26 insertions, 5 deletions (commit 73d17a3b, tree 6b7e683a); after, 2 files, 27 insertions, 5 deletions (commit 756687c8, tree 1310f3d9). Only comments and the commit message changed. The extra line is the helper comment (point 2), which now takes four lines.

## GPT 6.3 Astra

N1. Keep the condition in `validate_override_redirect()`: kept.

N2. Helper comment "Remember the request until a MapNotify sent after it arrives": accepted, fixed in the comment above `map_vm_window()`. It now reads "The request stays pending until a MapNotify generated after the server processed it.", which says what the serial comparison in `process_xevent_mapnotify()` checks.

N3. Keep the two-caller helper, the frame tracking and zero initialization; leave out the parent query, the extra error handling and the reparent-time clearing: kept as it is.

N4. "But still force it off if window is getting too big" lacks an article: accepted in part. Now "But still force it off if the window is getting too big." The rest of that sentence keeps the comment's existing wording from `main`, so the diff stays small.

N5. Commit opening splits the objects from their qualifier: accepted. Now "A malicious VM can cover the frame borders of its own window and the title bar that shows the qube name." "VM" stays, as in the rest of the message and in the repository's commit messages.

N6. Two effects in one sentence, the second unconditional: accepted. Now two sentences: "If the VM unmaps the window before the window manager handles the MapRequest, XUnmapWindow() has no effect. The window manager can still frame and map the window later."

N7. The tracking rule had to be reconstructed: accepted. Now "For a window without override-redirect, qubes-guid treats the MapRequest of its XMapWindow() as pending until a MapNotify with that request's serial or a later one arrives." The sentence about queued notifications follows unchanged.

N8. Single commit, lowercase `xside:` subject, `Fixes` line last: kept. `style-check --kind commit-msg` on 756687c8: see the shape round's record.

N9. Disclose the redundant-map cost separately from immediate reuse: accepted for the PR text and the reply, with the live result of the "reuse" test.

N10. The live run was on tree 9eab5214, not the tree that ships: accepted. The revision passes (xfwm4 minimized, reuse and race tries, the must-keep list, and the i3 race) run again on RPMs built from 756687c8 (`rmfinal`, tree 1310f3d9) with the same kit (`t193n.sh`). Only results of that run are claimed for the final tree.

(Copied here from round-4/inputs/RESPONSES.md, where lane REV-193-MARMAREK gave it to round 4, by lane REV-193-MARMAREK-A2, Claude Opus 5.5, on 15 Dec after the lane moved; the text above is unchanged.)
