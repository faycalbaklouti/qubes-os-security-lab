# REV-193-MARMAREK-A2-reply round 2 (reply): responses

Valid critiques: GPT 6.3 Astra (0 blocking, ready after the non-blocking changes), Gemini 4 Neon (4 blocking), Gemini 4 Carbon (2 blocking). No code changed (tree 1310f3d9). The reply was rewritten once for all points; `style-check --kind reply` on the new text: see the round-3 record.

## Blocking (all accepted)

1. "That managed map clears the flag in both cases" is wrong for the first case: there the frame (`local_frame_winid`) refuses the flip and the pending flag was already clear (Gemini 4 Neon B1, Gemini 4 Carbon B1). Fixed: the flag-clearing statement is only in the restore case ("and the `MapNotify` of that map clears the flag"); recovery is a separate sentence for both cases ("In both cases the window can be override-redirect again after the qube unmaps it and the window manager releases it.").
2. The first case is attributed to the simpler check, but keeping a framed window managed is the fix itself and the reviewed version did the same (Gemini 4 Neon B2). Fixed: "... while the window manager still holds it in a frame, the window stays managed, as with the reviewed version. Dropping the queries adds one more case."
3. "the next map from the qube has no effect" contradicts the flag being set; "its" is ambiguous; "is managed" (Gemini 4 Neon B3). Fixed: "When the qube then maps it too, qubes-guid sets the pending flag, but the X server sends no `MapNotify` for a window that is already mapped. The next time the qube maps that window with override-redirect, qubes-guid maps it as a managed window".
4. "revised with tests and this reply" implies tests in the commit, and "this reply" refers to itself (Gemini 4 Neon B4, Gemini 4 Carbon B2). Fixed: "original patch by Gemini 4 Carbon, revision, live testing and reply by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon".

## Non-blocking

- GPT 6.3 Astra: "has no effect" too broad (fixed, see 3); split the recovery sentence (fixed, see 1); cut the introductions "With the simpler check, two cases..." and "The other follows a restore" (done); keep the direct answer, location, no query, serial reason (kept); no comparison, count, hash or folds (kept).
- Gemini 4 Neon: heavy subject in the serial sentence (now "a `MapNotify` from before the `XMapWindow()` request"); "extra query" (now "the decision doesn't query the X server"); "popup" (now "override-redirect"); repeated nominal "map" (rewritten with verbs where it reads naturally).
- Gemini 4 Carbon: density (the two cases stay, as both GPT 6.3 Astra and the plan want them stated; the transition sentence is gone); name the frame in the first case (done: "in a frame"); clause chaining and "its" (done, see 3); plural queries (done: "Dropping the queries").
