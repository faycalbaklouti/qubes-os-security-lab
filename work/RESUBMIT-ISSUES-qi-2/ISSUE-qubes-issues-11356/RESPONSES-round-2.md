# Responses to council round 2, RESUBMIT-ISSUES-qi-2-11356 (revision by Claude Opus 5.5 on the draft by Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 1, Gemini 4 Neon 2, Gemini 4 Carbon 2). Every point is answered below; "accepted" changes are in the round-3 body.

## GPT 6.3 Astra

- B1 "any X client in dom0 can change them" isn't shown: accepted. The sentence is gone with the two background sentences around it. The steps show the `xprop` commands, so the Brief summary no longer repeats "I set them with `xprop`" (Neon B2 asks the same).
- NB1 the xfwm4 4.18 desktop-count result: removed from the body (Carbon B2: no page the body links has its log). The Brief summary keeps one present-tense limit instead: "I don't know of a window manager that leaves these two root-window properties in this state on its own." Both proof READMEs list "a real window manager producing this state" under "Not covered".
- NB2 order of pause and writes: accepted. "I paused the other qubes' GUI daemons before changing the properties and resumed them after restoring both values." Log lines 18-27.
- NB3 the warning names no consequence: accepted. "Use a test machine. The commands change properties of the whole dom0 display, and other qubes' windows may disappear too." "may", because the other daemons were paused in the run.
- NB4 split the Actual sentence: accepted. "The GUI daemon exits with status 1. It writes this to standard error:"
- NB5 title, tag, headings and release line: kept. `R4.3` with the package NVR follows templates.md.
- NB6 fold, links, no screenshots: kept.
- NB7 S6 on the model line: recorded in the lane notes.

## Gemini 4 Neon

- B1 "While the values were wrong, I paused ..." contradicts the log, "the values" has no antecedent, "saw them" is ambiguous: accepted. The new sentence gives the order from the log (pause, writes, restore, resume) and names the properties; the next sentence says "those daemons".
- B2 Xvfb result and past-tense run narration in the Brief summary: accepted. Both sentences are gone; the summary has two present-tense sentences. The past-tense account of the run is in Additional information.
- NB1 "Both values" anaphora and subject shifts: gone with the rewrite; the second sentence refers back with "these two root-window properties".
- NB2 steps 3 and 4 have no verb, restore syntax: accepted. "Set the work area list to one desktop: ..." and "Set the current desktop to the third desktop: ...", and "`xprop -set` takes the numbers separated by commas, without spaces." (step 2 prints them with spaces, log line 13; the restore at line 24 uses none).
- NB3 where stderr and the exit status come from: accepted. "The script started the test qube's GUI daemon in the foreground (`-f`), which shows its exit status and standard error." Log line 12.
- NB4 "the shipped 4.3.20" and the repeated noun phrase: accepted. "with the shipped package" (the release line gives the NVR), and "those daemons" in the next sentence.
- NB5 the warning's practical risk: accepted (Astra NB3).

## Gemini 4 Carbon

- B1 steps 3 and 4 typed one at a time don't reproduce, because the daemon re-reads the work area only on a `_NET_WORKAREA` change: rejected, with evidence. In qubes-gui-daemon v4.3.20, `process_xevent_propertynotify()` (gui-daemon/xside.c lines 2607-2611) calls `update_work_area()` for every new value of any property on the root window and doesn't check the atom, and `main` selects `PropertyChangeMask` on the root window (line 716). `update_work_area()` reads `_NET_CURRENT_DESKTOP` (line 479) and then `_NET_WORKAREA` at long offset `current_desktop * desktop_coordinates_size` (lines 508-511). So step 4 alone makes the daemon read `_NET_WORKAREA` at long offset 8 of a 4-item property, which is the `Value: 0x8` in the error. The live before-run of QubesOS/qubes-gui-daemon#196 shows the same order with a pause between the commands: `_NET_WORKAREA` was set to one entry before `qubes-guid` started, a screenshot was taken, then `_NET_CURRENT_DESKTOP` was set to 2 on its own and `qubes-guid` exited with `BadValue`, `X_GetProperty`, `Value: 0x8` (tracker 552ea19c `proofs/QubesOS__qubes-gui-daemon__196/trace-1-before.txt`, lines 1-5 and the gdmain run). The steps keep the order of the published run, and the fold now says "The script ran steps 3 and 4 right after each other."
- B2 the xfwm4 4.18 four-to-one claim isn't on a linked page: accepted; removed (see Astra NB1).
- NB1 decisions to keep: kept.
- NB2 cut the X11 background sentences: accepted (Astra B1).
- NB3 parallel steps, the warning, restore formatting: accepted (Neon NB2, Astra NB3). The restore order isn't given: after the exit, either order is safe, because the restored 16-item list covers desktop 2.
- NB4 the foreground `-f`: accepted (Neon NB3).
- NB5 "The output above", the repeated release string, `main`: accepted in part. "The output above" and "4.3.20" are gone. `main` isn't named: QubesOS/qubes-gui-daemon#196 shows it, and the issue doesn't repeat the PR's test.

## Checker on the round-3 body

style-check --kind issue: 0 failures, 1 warning (S6 on the model line, the fixed-format record). INFO W7 on "It writes this to standard error": its antecedent is the subject of the previous sentence. INFO S2 on "The [proof folder](...)": the subject is three words plus its link. INFO S3 on "aren't paused" and W3 on "has the setup notes": kept, both are plain.

Visible words (checker): 340 in round 3.
