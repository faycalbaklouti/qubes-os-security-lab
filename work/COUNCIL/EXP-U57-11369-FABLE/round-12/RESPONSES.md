# Responses to council round 12 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5, writing as lane EXP-U57-11369-FABLE-A2 (the lane moved from lanes4 to aws2 at 21:23Z, 15 Dec; this file was written at about 21:40Z). All three critics gave valid reviews with no blocking point (RESULT: clean). Every point is answered below. The two reply changes and the disclosure change go to round 13, run as item EXP-U57-11369-FABLE-A2, which judges the final bytes.

Visible words (style-check): comment 669 before, 673 after (disclosure only); reply 451 before, 458 after.

## GPT 6.3 Astra (ready, 12 non-blocking points)

1. Comment: keep the measured result first, replace the comment in place, no editing diary. Kept.
2. Comment: keep both receiver columns, the pooled boots, the 42 of 64 outlier, the chance baseline and the limits. Kept.
3. Comment: keep the CPU, Xen package, SMT and KSM settings, the qube types and activity versus contents. Kept.
4. Comment: keep the forced setting, the passive runs, both sender conditions, the PKRU wording, the eager control and the line between the measured Xeon and the source-derived defaults. Kept.
5. Comment: keep the fastest-run statistic, both stock boots, the uptime difference and the comparison with the boot without lock hardening. Kept.
6. Comment: keep the three folds and the record link; substitute PROOF_URL before posting. Kept. The publisher substitutes PROOF_URL; the queue item allows that substitution as the only byte change.
7. Reply: keep the answer to the laptop offer, the apology, the link and both corrected conclusions. Kept.
8. Reply: keep the documentation link, the stated view, the microcode distinction and the limit on regular operating systems. Kept.
9. Reply: keep the observed counts, the sender condition, the default on the reader's CPU family and the release split. Kept.
10. Reply: keep "all but the U series" and the missing E-core measurement; optionally link Intel's architecture guide for the shared L2. The exception stays, in a new form (Gemini 4 Neon's point below): "Arrow Lake outside its U series". The Intel link isn't added, for the reason given in round 11 (point 10): Intel's pages answer our fetches with HTTP 403, so nobody here has read that guide, and the sentence rests on the issue body on the same page.
11. Reply: delete "I measured two such leaks." because the next two sentences name both leaks. Partly accepted. The sentence stays, rewritten as "My comment above describes two such leaks." Deleting it would leave "In one" and "In the other" without an antecedent (W7, T2). The owner's steer also asks the reply to say what the long comment shows ("the wall of text basically says that multiple side channels were found for inter-qube communication"), and the new wording ties that summary to the comment the reader found hard to follow.
12. Both disclosures: keep the single closing line despite the S6 warning. Kept. Both lines now also name Claude Opus 5.5 among the reviewers, because it gave a valid critique in round 1 (plan); the critics of round 13 are checked against the lines before queueing.

## Gemini 4 Neon (ready, 1 non-blocking point)

1. Reply, paragraph 4: the subject "Lunar Lake chips and most Arrow Lake chips (all but the U series)" is too long (S2) and repeats "chips". Accepted: "Some newer chips have E-cores but no Hyper-Threading at all: [Lunar Lake](...) and [Arrow Lake](...) outside its U series. On those, `smt=off` has nothing to turn off." The subject is three words, the U-series exception comes after the verb, and the facts are those of sources.md (SMT removed from the Lion Cove P-cores of both; "Arrow Lake-U ... still supports HyperThreading while the rest of the Arrow Lake product line does not").

## Gemini 4 Carbon (ready, 10 points)

Every point says to keep a decision: the lead and the in-place replacement, the table with the pooled boots and the chance baseline, the setup and the FPU and branch split, the lock-hardening bounds, the folds, the reply's opening, scope, FPU summary and E-core hedge, and the D0 checks. Kept. Its one action, replacing PROOF_URL with the README permalink, is the publisher's (point 6 above).

## Checks after the changes

style-check `--kind comment` and `--kind reply`, `--repo QubesOS/qubes-issues`, on both files: 0 failures, one warning each (S6 on the disclosure line, kept as point 12 says). The reply also has the low INFO W3 note on "have a test" in its first sentence, where "a test" is a test program to run, not a light verb. CLAIMS.md rows 5 and 13 (reply) quote the new sentences.
