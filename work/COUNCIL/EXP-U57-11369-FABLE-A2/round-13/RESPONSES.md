# Responses to council round 13 (texts, final), EXP-U57-11369-FABLE-A2

Author: Claude Opus 5.5 (lane EXP-U57-11369-FABLE-A2, the moved lane EXP-U57-11369-FABLE; rounds 1 to 12 are in COUNCIL/EXP-U57-11369-FABLE/). All three critics gave valid reviews, none blocking: RESULT clean. The round judged texts/comment.md (sha256 f5124fb0b15ae63f08bb9f58aa7ca74204b8a2a26a0b24bb5a97289100536379) and texts/reply.md (38d7b99ad37025f0593855bf0c6bb25bf62ac0e7fe3c86c01d97220237fd0fd0). Every point is answered below. None changes the text, so these bytes are the ones queued, and round 13 is the last round.

Critics of this round, checked against both disclosure lines: GPT 6.3 Astra (actual gpt-6.3-astra), Gemini 4 Neon (actual gemini/gemini-4-neon), Gemini 4 Carbon (actual gemini/gemini-4-carbon). All three are named in both lines, so the lines stay as they are.

## GPT 6.3 Astra (ready, 12 non-blocking points)

1. Comment: keep the corrected result first and the in-place replacement. Kept.
2. Comment: keep both receiver columns, the pooled boots, the chance baseline and the outlier. Kept.
3. Comment: keep the hardware, release, package, SMT and KSM settings, the cooperation requirement and the untested cases. Kept.
4. Comment: keep the line between the forced setting, the default and the source-derived conclusions. Kept.
5. Comment: keep both stock boots, the uptime qualification and the comparison without lock hardening. Kept.
6. Comment: keep the three folds; substitute PROOF_URL before posting. Kept. The publisher substitutes PROOF_URL, the only byte change the queue item allows.
7. Reply: keep the opening; "have a test" fits because the reader offered to run one. Kept.
8. Reply: keep the rationale, the microcode distinction and the limit on regular operating systems. Kept.
9. Reply: "My comment above describes two such leaks." repeats the earlier reference and makes the text its own subject; optional "I saw two examples on the Xeon." Rejected. T6 is about a text naming itself ("This PR adds"); this sentence names the earlier comment, which the owner's steer asks the reply to sum up ("the wall of text basically says that multiple side channels were found for inter-qube communication"). "I saw two examples on the Xeon" would drop that link, and the frequency channel was measured across cores, the FPU one on one core, so "examples" would need its own antecedent. Gemini 4 Neon and Gemini 4 Carbon both name the sentence as the fix for the W7 and T2 antecedent and say it doesn't break T6.
10. Reply: keep the measured counts, the reader's CPU family and the release split. Kept.
11. Reply: keep the short subject, the U-series exception and the missing E-core measurement; optionally link Intel's 12th-gen game developer guide for the shared L2. The link isn't added. The page answered HTTP 403 with a bot challenge again when fetched at about 21:46Z (as at 13:3xZ and 16:59Z), so nobody here has read it. The sentence rests on the issue body on the same page ("all 4 E-cores per shared-L2 cluster") and is framed as an unmeasured risk.
12. Both disclosures: keep the single closing line with the added reviewer. Kept.

## Gemini 4 Neon (ready, 4 non-blocking points)

1. PROOF_URL and the disclosure lines: substitute the permalink and confirm that the round-13 critics match both lines. Confirmed above; the substitution is the publisher's.
2. The S6 warning on both disclosure lines and the INFO W3 note on "have a test": keep both. Kept; the lane notes and SUMMARY.md give the reason.
3. Comment: keep as written. Kept.
4. Reply: keep as written, including the round-13 bridge sentence and the short subject. Kept.

## Gemini 4 Carbon (ready, 11 points)

Every point says to keep a decision: the in-place replacement and the lead, the table and its limits, the setup and the boundary of what the probes read, the FPU results apart from the source-derived defaults, the lock-hardening bounds, the folds, the reply's opening, its second paragraph with the bridge sentence, paragraphs 3 and 4, the D0 checks, and the two trade-offs (one long disclosure sentence; visible caveats). Kept. Its one action, substituting PROOF_URL with the README's commit permalink and no other byte change, is the publisher's.

## Checks

style-check `--kind comment` and `--kind reply`, `--repo QubesOS/qubes-issues`: comment.md 0 failures, 1 warning (S6 on the disclosure line); reply.md 0 failures, 1 warning (S6 on the disclosure line) and the INFO W3 note answered in point 7. The three folds of comment.md are byte-identical to their commands' output in the proof folder, re-run at about 21:41Z.
