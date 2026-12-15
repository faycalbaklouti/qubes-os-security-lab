# REV-193-MARMAREK-A2-reply round 1 (reply): responses

Valid critiques: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (4 blocking), Gemini 4 Carbon (1 blocking). No code changed (tree 1310f3d9, 2 files, 27 insertions, 5 deletions). The reply was rewritten once for all points below; `style-check --kind reply`: 0 failures, 0 warnings.

## Blocking (all accepted)

1. "Two cases now get a managed window where main gives a popup" is wrong for the quick case: on `main` the unmap-and-map-at-once sequence left the window unmapped on the root window (run A2-3, 10 of 10 on `main` and `main` again), and only the reuse case gave a popup (GPT 6.3 Astra B1, Gemini 4 Neon B1, Gemini 4 Carbon B1). Fixed: the reply no longer compares with `main`. It says "two cases get a managed window although the qube asks for override-redirect".
2. "The pending flag keeps the request serial" misstates the struct, where `map_request_serial` is its own field, and the serial is of a processed request (GPT 6.3 Astra B2, Gemini 4 Neon B4). Fixed: "I kept the request serial next to the pending flag, so that a `MapNotify` generated before the X server processed the `XMapWindow()` request can't clear the flag."
3. The restore case skips the step that matters: the flag survives a later unmap and release (Gemini 4 Neon B2). Fixed: "So the pending flag stays set after the qube unmaps the window again, and its next map with override-redirect is managed."
4. "In both cases the remap after that was a popup again (5 of 5 tries each)" overstates recovery for the quick case, narrates a run in past tense and adds an unlinked count (Gemini 4 Neon B3). Fixed, present tense and without the count: "That managed map clears the flag in both cases, and after the qube unmaps the window and the window manager releases it, a map with override-redirect gives a popup again." That is the condition both measurements had (unmap, 1.5 s, map with override-redirect).

## Non-blocking

- Keep the direct answer, the location, no extra query, no question, no hash (GPT 6.3 Astra): kept.
- Restore sentence wording, MSG_MAP in plain words (GPT 6.3 Astra, Gemini 4 Carbon, Gemini 4 Neon W1/W9): accepted; "the next map from the qube has no effect", no wire macro.
- "Such a map gives no MapNotify" leaves the link implicit (GPT 6.3 Astra, Gemini 4 Neon W7/T3): accepted; "the X server sends no `MapNotify`. So the pending flag stays set...".
- Backticks for identifiers, one verb for the qube's unmap (Gemini 4 Neon, Gemini 4 Carbon): accepted; `MapNotify` and `XMapWindow()` in backticks, "unmaps" throughout, at most two identifiers per sentence.
- Connect paragraph 2 to the trade-off (Gemini 4 Neon T2): accepted; it opens "With the simpler check, two cases get a managed window...".
- Heavy subject in the serial sentence (Gemini 4 Neon S2): accepted; first person, detail after the verb.
- Density (Gemini 4 Neon): partly accepted. The reply stays two paragraphs: the two costs are what he has to weigh, and the counts and traces are in the PR text.
- Disclosure over 35 words, semicolons (GPT 6.3 Astra, Gemini 4 Carbon): accepted; 31 words, no semicolons: "original patch by Gemini 4 Carbon, revised with tests and this reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon".
