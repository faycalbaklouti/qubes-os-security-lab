# RESUBMIT-PROSE-doc-1788, round 4 (prose): answers

Author: Claude Opus 5.5, lane RESUBMIT-PROSE-doc, session 2, 15 Dec 2026. Critics: GPT 6.3 Astra (ready), Gemini 4 Neon (ready), Gemini 4 Carbon (ready, as the spare). Claude Fable 5.2 returned an empty answer after 405 s, so it isn't counted and isn't named as a reviewer. Result: clean, 3 valid critiques, 0 blocking points. The actual models match the configured ones for all three (`SUMMARY.md`).

This was the last regular round, and the text it judged (`round-4/inputs/body.md`, sha256 `a9f6393d902c7827d3ce466b0a24b3cd797fdc117e64ec977bdfc56dcaf0d09e`) is the text that goes out, byte for byte. Nothing was changed after it.

## GPT 6.3 Astra

Every point is "keep": the title and tag, the symptom first with `private.img` and the five output lines, the security grounds with the QSB-122 attacker form, the cause and the temporary-space cost, the exit status given to the step 8 pipeline ("Round 2's blocker is resolved"), the 53 of 56, 0 of 56 and 40 of 40 figures ("The supplied records support ..."), the GNU tar limit, the eight folds, the r4.3 sentence and both trailer lines. Nothing to answer beyond that.

## Gemini 4 Neon

| Point | Answer |
|---|---|
| Optional (W7): "They extracted modified data in 53 of 56 runs." The sentence before it has two plural nouns, and "backups" is nearer | Not changed. "They" picks up the object of the main clause before it, "the commands from the page"; backups don't extract anything, so the reading the critic raises isn't open, and the critic says context keeps the meaning clear. A change now would need a fifth round, and the process allows four. |
| Optional (W7): "Both steps now decrypt to a temporary file and pass it on only if scrypt succeeds." "it" points to the file, not its contents | Not changed. Passing on the file is what the commands do: step 6 runs `gzip -d < "$tmp"` and step 8 `cat "$tmp"`, both shown in the first fold and in the diff. Same reason as above for not opening another round. |

## Gemini 4 Carbon

Every point is "keep as is": the title, the opening and the one excerpt, the unlabelled security grounds with the `qvm-backup-restore` contrast, the cause, fix and cost paragraph, the verification paragraph with the exit status scoped to the pipeline, the eight folds (its line ranges checked against the published logs at `f54a159d`, "zero lab identifiers"), and the D0 audit with `style-check` at 0 failures. Nothing to answer beyond that.

## Reviewer list in the model line

The valid critics of this round are GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, all already named. The line stays: "review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5".

## Checker on the final text

`style-check --kind pr-body --repo QubesOS/qubes-doc --title "Emergency restore v4: extract only verified parts [sec:low]" --all-linguistics`: 0 failures, 2 warnings (S2 on the attacker subject, kept in the form of QSB-122 as rounds 2 to 4 asked; S6 on the `Models used:` line, which has the prescribed one-line form). 351 visible words, 57,044 characters.
