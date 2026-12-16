# REV-193-MARMAREK-A2-reply round 3 (reply): responses

Result: incomplete. GPT 6.3 Astra answered (0 blocking, ready after the non-blocking changes). Gemini 4 Neon returned only its opening line and no review (292 bytes), Gemini 4 Carbon an empty file; neither is counted. Round 4 runs the same kind on the revised text with fewer context files. No code changed (tree 1310f3d9).

## GPT 6.3 Astra (all non-blocking)

- Opening and placement: kept.
- The serial sentence stresses where the field is, not why it stays: accepted. Now "I kept the request serial, so that a `MapNotify` from before the last `XMapWindow()` request can't clear the pending flag." ("last", because the serial is taken at every map of a window without override-redirect; it is not "an older `MapNotify`", which round 1 found ambiguous.)
- Immediate remap: two timing clauses: accepted. Now "As with the reviewed version, an immediate remap with override-redirect stays managed while the window manager still holds the window in a frame."
- Restore case generalizes beyond xfwm4: accepted. Now "xfwm4 maps the window again"; the restore case was measured with xfwm4 only (the i3 runs cover the race).
- Recovery sentence combines the visible result and the internal transition: accepted in part. Now "So the next remap of that window with override-redirect comes up as a managed window, and its `MapNotify` clears the flag." It says "comes up as a managed window", not "stays managed": the qube has unmapped the window and the window manager has released it before that remap. The release condition stays its own sentence for both cases.
- Scope and presentation: kept (plain paragraphs, no question, hash, counts, links or folds; the disclosure as is).
