# Responses, round 1 (plan), qubes-issues#11394 (critic: Gemini 4 Neon; GPT 6.3 Astra failed)

BLOCKING
1. Proof page omits the per-step model list. Rejected. The brief for this lane says the pipeline writes the 'Models used for each step' table into the proof page from the queue item's `models` field before the pre-judge, and points the body's proof links at that commit; lanes must not write it themselves. The item carries the full per-step record.
2. Fold not verbatim, duplicates Actual, no after-fix output. Accepted. The fold quotes the lines exactly as the log has them (the tqdm prefix included, no invented `$` line), from the shipped 2.2.1 run, plus the P1 lines of the run with the fix, so it shows before and after. Actual keeps only the error in words and two lines; the narration about RPM tests in Additional information becomes one sentence.

NON-BLOCKING
- Cause over-specified: accepted. The loop takes any line containing `Pages:`, so the title line is enough, whatever the order. The fix is called "a one-line change", not "one-word".
- Lead with backticks and rarity filler: accepted for the lead (plain quotes). The rarity clause goes.
- Starting state and file name: accepted; step 1 runs in an app qube on any PDF, one file name throughout. The proof page already says that the exiftool step was checked separately; the body says the live run used a prepared PDF with the same title.
- Release line: accepted; main goes with the cause permalink.
- Disclosure semicolon: Accepted in substance: the disclosure is one sentence without a semicolon.
- Citations: accepted. The plan's pointer-to-PR argument doesn't apply here (no PR), so the evidence is the template and the short human bug reports (#11298, #11251).
