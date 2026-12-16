# RESPONSES: RESUBMIT-V3-gui-agent-windows-PR-15-body, round 1 (prose, cut-only)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). The writer gate found Fable unavailable, so prose_writer also ran on Claude Opus 5.5. Cut and reader: GPT 6.3 Astra.

The final body is `cut-body-r1.md`, byte for byte. I restored no fact and changed no word after the cut.

## Cuts (12, all accepted)
1. Symptom sentence shortened: accepted. It still says seamless mode, an in-guest resolution change and blank windows in dom0.
2. "At that moment" dropped: accepted.
3. "Resizes from dom0 are unaffected.": accepted. It has the same meaning.
4. Two capture sentences merged: accepted.
5. Globals sentence rewritten: accepted. It still names `SetVideoMode()` as the only writer, and that the size goes stale after an in-guest change.
6. Shrink/grow sentence: accepted. It keeps both effects. The semicolon is the cut's choice (style-check WARN S6, answered below).
7. "Capture start is the only place..." merged: accepted. The ownership claim stays.
8. Full-screen window and same-framebuffer sentences merged: accepted. The design reason stays.
9. DELETE "`SetVideoMode()` still saves the mode ... same values as before": accepted, not restored. It describes no change in behaviour, and the diff shows the registry write.
10. DELETE the `NUM_PAGES` sentence: accepted, not restored. It is a refactor with no behaviour change, and the diff shows it.
11. Seamless-mode behaviour sentence rewritten: accepted. It still holds the behaviour change beyond the bug.
12. DELETE "I only ran a shrink, not a grow.": accepted, not restored. The testing fold still says a grow past the host size wasn't tested, and that is where untested scope belongs.

## Reader points
- Verdict "lead restated", 0 blocking: no action. The lead says what the user sees.
- Answer 6 quotes "The GUI daemon logs `xcb_shm_attach_fd failed` and `BadAccess`.": kept. The testing fold's "logged both errors" refers to it, and it is the symptom a user can find in the GUI daemon log. Deleting it would leave the fold pointing at nothing.
- Answer 6 quotes the disclosure: kept. The disclosure sentence always stays.
- Answer 5 (grow, a resize loop, dom0 resizes, full-screen mode, Windows refusing the host size): the fold already lists the grow and fullscreen as untested. The live run shows no loop: the agent returned to 1024x768 once. Windows refusing the host size wasn't run, and adding it would mean adding a case that has no evidence. No change.
- Answer 7 (wants to see windows render after both kinds of change): the screenshot pair shows the shrink. The grow is listed as untested. No change.

## style-check --kind pr-body (0 FAIL, 6 WARN)
- T1 line 1 "In seamless mode,": the condition names the mode the bug needs. The cut round chose this order.
- W5 "seamless" (lines 1 and 7): "seamless mode" is the Qubes name of the mode, not praise.
- S6 line 3 semicolon: left as the cut wrote it. It joins the two sides of one effect.
- S6 line 43, long sentence and semicolon: the disclosure has to be one sentence.
