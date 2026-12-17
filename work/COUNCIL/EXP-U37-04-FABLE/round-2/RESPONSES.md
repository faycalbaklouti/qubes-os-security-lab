# Responses to council EXP-U37-04-FABLE, round 2 (mail, cut-only and reader test)

Written 17 Dec 2026 by lane SG-D1-EXP-U37-04-FACTS (Claude Opus 5.5). Result of the round: clean (cut pass and reader by GPT 6.3 Astra, 15 cuts applied, lead restated, 0 open reader points). This was the round the brief asked for, so no round 3 runs.

## Cuts (GPT 6.3 Astra)

All 15 cuts are accepted as applied by the script: each one shortens wording and keeps the claim. None removed a security ground, the description of the two runs, the fix direction, the tested change or the disclosure. The cut "I didn't test printers." is covered by the remaining sentence that the printer case wasn't run.

## Reader (GPT 6.3 Astra)

- The reader restated what goes wrong and kept the two runs apart in answer 1 ("keyboard input on a full development installation and root access on a separately provisioned test template").
- Answer 6, sentences the reader would skip. Deleted, because none holds a required fact: "The links are at the end.", "That is a Qubes bug, tracked separately." and "The choice is yours." Kept, because the AI disclosure always stays: the `Models used:` line and "Written with AI assistance.".
- Answer 5 questions (which printers lose auto-attach, fit with #1481, how close the development install is to production, demonstrated input versus demonstrated root): the text already answers what the evidence allows. It names the printer cost, names confirm-once from #1481 as the other option, says the second run used `make dev-all` from main, and keeps input and root apart. Nothing was added.

## Final text

`SG-D1-EXP-U37-04-FACTS/mail.txt` is the cut text with the three sentences above removed, the prose rewrapped at 72 columns where the cuts left short lines, and one correction in the `Models used:` line: "text review by GPT 6.3 Astra and Gemini 4 Neon" became "plan review by GPT 6.3 Astra and Gemini 4 Neon, text review by GPT 6.3 Astra", because Gemini 4 Neon reviewed the plan (round 1) and GPT 6.3 Astra the text (round 2). A whitespace-normalized comparison confirms that nothing else differs from the cut text. style-check `--kind mail`: 0 failures, 2 warnings, both on lines that stay as they are (a semicolon inside a quoted log line, and the one-line model disclosure).
