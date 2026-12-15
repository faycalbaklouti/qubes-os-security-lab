# Responses to council round 3, RESUBMIT-ISSUES-qi-2-11356

Result of the round: clean (GPT 6.3 Astra and Gemini 4 Neon "ready after the non-blocking changes"; 0 blocking points). Gemini 4 Carbon timed out after 900 s and is not counted for this round (it reviewed this issue in rounds 1 and 2). Both critics confirm that the round-2 rejection was right: the steps as printed reproduce the exit when typed one at a time (xside.c v4.3.20 lines 716, 2608-2612 and 508-511; the before-trace of QubesOS/qubes-gui-daemon#196).

Plan decision 14 changes a text after a clean round only for a factual error or an incomplete model line. Both critics found the same error in the evidence sentence: "which shows its exit status and standard error" says that foreground mode shows the exit status, but the script captured standard error and printed the exit status itself (proof README: `... ; echo "qubes-guid exit status: $?"`). The round-4 body fixes that paragraph and nothing else (Claude Opus 5.5 made the edit), and round 4 checks it.

## GPT 6.3 Astra

- NB1 steps 3 and 4 reproduce when typed one at a time: confirmed; the steps stay.
- NB2 the `-f` sentence blurs who printed what: accepted. "The script ran the test qube's GUI daemon in the foreground (`-f`), captured its standard error and printed its exit status." This is the critic's wording, with the test qube named.
- NB3 delete "I expect those daemons to exit too when they aren't paused, but I didn't test that.": kept. It is the one untested item (description-quality D6 row 5), and it tells a maintainer what the pause in the run hides; the warning in the steps says only "may".
- NB4 end the visible error at `Value: 0x8`: kept. The block is the error as the daemon prints it, six lines, and the serial numbers show it is one failed request.
- NB5-NB8 title, release, summary, fold, disclosure: kept.

## Gemini 4 Neon

- NB1 the `-f` sentence (S4, W7): accepted (see GPT NB2). The sentence is in the past tense and has no relative pronoun.
- NB2 the script ran the whole reproduction, so the subjects shouldn't flip: accepted. "I ran the steps from a script, ..." and "It paused the other qubes' GUI daemons ..." (the script, as in log lines 12-27 and the proof README). The untested expectation stays in the first person.
- NB3 "these two root-window properties": kept. It tells the reader that both values are root-window properties, which the `xprop -root` steps use.
- NB4 tighter Additional information: done as far as NB1 and NB2 go; nothing else is cut.
- Confirmations (steps reproduce, fold matches log lines 11-38 after the stated renames, model line): noted. The line range in RESPONSES-round-2.md is 2608-2612, as the critic says (2607 is blank); FACTS.md is corrected.

## Checker on the round-4 body

style-check --kind issue: 0 failures, 1 warning (S6 on the model line). INFO W7 on "It" in lines 26 and 41: each refers to the subject of the previous sentence (the daemon, the script).
