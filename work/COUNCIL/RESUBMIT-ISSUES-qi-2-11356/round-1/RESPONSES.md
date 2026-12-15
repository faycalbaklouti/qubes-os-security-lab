# Responses to council round 1, RESUBMIT-ISSUES-qi-2-11356 (revision by Claude Opus 5.5 on the draft by Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 3, Gemini 4 Neon 3, Gemini 4 Carbon 3; Claude Opus 5.5 ended after 8 s with no answer). Every point is answered below; "accepted" changes are in the round-2 body. The previous session ran out before writing these responses, so the round-2 body answers round 1 directly.

## GPT 6.3 Astra

- B1 sentence 1 covers more than the demonstrated mismatch, and sentence 2 repeats the title: accepted. Both are replaced by one sentence that names the exact state in plain words: "A qube's windows disappear if the current desktop in dom0 points past the end of the work area list, because the GUI daemon for that qube exits."
- B2 a prediction in the summary: accepted. It moved next to the test limitation in Additional information: "While the values were wrong, I paused the GUI daemons of all other qubes, so only the test qube's daemon saw them. I expect the GUI daemons of other qubes on the same display to exit too, but I didn't test that."
- B3 "The record of the run has the full log and screen captures" misdescribes a README that only names its files: accepted. The fold links run11356.log directly at 1629f91 ("Full log: ..."), and Additional information links the proof folder at the same commit, which holds the setup notes, the screen captures and the log. The captures are not embedded: both show the lab name of the test qube in window title bars, and D6 row 8 allows no lab qube names in the text (checked on 14 Dec). The folder link makes them one click away.
- NB1 three clauses about the trigger: accepted. "I set them with `xprop`. xfwm4 4.18 didn't cause this when it went from four desktops to one." (QubesOS/qubes-gui-daemon#196, regression table: "xfwm4 4.18 switching 4 to 1 desktops, 5 rounds".) The guess about other window managers is gone.
- NB2 test display versus the reader's session: accepted, as a warning: "Use a test machine, because the commands change properties of the whole dom0 display." The steps add a first step to note the current values, and the text says to set them back afterwards, as the run did (run11356.log lines 25-27).
- NB3 the visible error with serial numbers: accepted in part. The six `ErrorHandler` lines stay (the run's verbatim error, D1.3), and the wrapper's exit-status line is gone from the visible block (Carbon B2). The full stderr stays in the fold.
- NB4 "It has the cause and before/after runs": accepted. "QubesOS/qubes-gui-daemon#196 is the proposed fix and explains the cause."
- NB5 "only the one of the test qube" and the excerpt sentences: accepted. "so only the test qube's daemon saw them"; the rename note moved into the fold.
- NB6 title, release, template, scope: kept. The release line now gives the full package name, `qubes-gui-daemon-4.3.20-1.fc41`, as in the other issues of this lane.
- NB7 model disclosure: checked against attribution.json and this round (see Carbon B1).

## Gemini 4 Neon

- B1 the link goes to a README that has neither the log nor the excerpt, and the pronouns "its part" and "It shows" are unclear: accepted, as GPT B3. The fold links the raw log, and the rename note names the excerpt: "Excerpt of the log linked below. I replaced the name of the test qube with `test-qube` and the capture folder with `/var/tmp/out/`."
- B2 "The run was on the real dom0 screen" right after the PR's runs, which were on Xephyr: accepted. Additional information now opens with the PR sentence, then "The output above is from the shipped 4.3.20 on the dom0 screen of Qubes OS 4.3.2.", which ties the run to the output under Actual.
- B3 sentence 2 restates the title: accepted (GPT B1).
- NB1 `qubes-guid exit status: 1` is the wrapper's echo: accepted (Carbon B2).
- NB2 the limitation in the summary: accepted in part. The summary keeps two short sentences on how the state arises ("I set them with `xprop`. xfwm4 4.18 didn't cause this ..."), because they tell a maintainer why the tag is `low`; the guess about other window managers is gone.
- NB3 "only the one of the test qube": accepted (GPT NB5).
- NB4 "The window stays": accepted. "The window stays open, and the GUI daemon keeps running."

## Gemini 4 Carbon

- B1 the review list omits Gemini 4 Carbon, a critic of this round: accepted. "review by Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon" (Claude Opus 5.5 from attribution.json, CJ-TR2a; the other three from this round). The text step now names Claude Opus 5.5 for this revision.
- B2 the wrapper's exit-status line shown as `qubes-guid` output: accepted. The line is gone from the visible block, and the sentence above it says "The GUI daemon exits with status 1, and its standard error shows this X error:". The exit status comes from the wrapper's report in the fold (proof README: `run11356.sh` runs `qubes-guid` and then `echo "qubes-guid exit status: $?"`).
- B3 overbroad opening, and "by hand" when a script set the values: accepted. The opening names the exact state (GPT B1), and "I set them with `xprop`" replaces "by hand". The summary also says that the window manager sets both values and that any X client in dom0 can change them.
- NB1 structure and length: kept structure A; the visible text is 319 words against 287 before, because of the warning and the restore step in Steps (NB3) and the expectation sentence (GPT B2).
- NB2 "of the" periphrases, `dom0's`, mixed daemon terms: accepted. "the test qube's daemon", "on the dom0 screen" (also in the fold summary), and "GUI daemon" in the prose, with `qubes-guid` only in the fold summary and the excerpt.
- NB3 the steps close every qube window on the display and leave the values wrong: accepted (GPT NB2).
- NB4 text attribution for the unchanged title: no change. The text step names the writers of the body that is posted (PLAN.md decision 12); the title is not part of this edit.

Visible words (style checker): 287 in round 1, 319 in round 2.
