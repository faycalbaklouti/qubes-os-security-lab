# Responses to council round 11 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. All three critics gave valid reviews. GPT 6.3 Astra blocks on one point; Gemini 4 Neon and Gemini 4 Carbon say "ready". Round 12 judges the revised texts.

Visible words: comment 664 before, 669 after; reply 444 before, 451 after.

## GPT 6.3 Astra (1 blocking)

1. Blocking. Reply: "Arrow Lake and Lunar Lake chips have E-cores but no Hyper-Threading" is wrong for part of Arrow Lake: the critic names the Core Ultra 7 265U (12 cores, 14 threads, Hyper-Threading). Accepted, after checking. Wikipedia's Arrow Lake page, fetched again at about 16:59Z, says: "Arrow Lake-U uses refreshed Meteor Lake silicon fabricated on the Intel 3 node, and as such still supports HyperThreading while the rest of the Arrow Lake product line does not." Its table lists the 265U with 2 P-cores and 4 threads. Intel's own page answered our fetch with HTTP 403. New text: "[Lunar Lake](...) chips and most [Arrow Lake](...) chips (all but the U series) have E-cores but no Hyper-Threading, so `smt=off` has nothing to turn off there." The owner's steer says "some of those chips", and this keeps both examples with the exception named. sources.md has the quote.
2. Comment: keep the lead, the in-place replacement and no editing diary. Kept.
3. Comment: keep the table, receivers, pooled boots, outlier, chance baseline and limits. Kept.
4. Comment: keep the setup and FPU qualifications, and the line between measured Xeon behaviour and the source-derived defaults. Kept.
5. Comment: keep the comparison against the boot without lock hardening. Kept.
6. Comment: keep the folds; substitute PROOF_URL. Kept; the publisher substitutes it.
7. Reply: keep the laptop answer, apology, correction link and the two corrected conclusions. Kept.
8. Reply: keep the microcode distinction, the documented limit, the rationale, the cooperating clock test and the limit on regular systems. Kept.
9. Reply: keep the FPU facts with their sender condition. Kept.
10. Reply: link Intel's 12th-gen topology guide for the E-core L2 sentence. Not applied. Intel's pages answer our fetches with HTTP 403, so this lane can't check that guide's text, and a link nobody here has read shouldn't go into the text. The sentence rests on the issue body, which is on the same page ("all 4 E-cores per shared-L2 cluster"), and is framed as an unmeasured risk. sources.md now also records Wikipedia's "E-core L2 cache 4 MB (per cluster)" for Arrow Lake.
11. Both disclosures: keep despite the S6 warning. Kept.

## Gemini 4 Neon (ready)

1. Comment: "In all 18 runs with lazy switching, the observing qube had PKRU state enabled in its XCR0" can read as a condition for the leak, against the issue body's `CR4.PKE=0` assumption. Accepted, with a contrastive cue: "PKRU state didn't stop the signal: the observing qube had it enabled in its XCR0 in all 18 runs with lazy switching."
2. Reply: "So" makes walling off shared CPU features follow from the documentation's limit, which the critic reads as a limit of the firewall and software isolation. Rejected. The Data leaks page names side channels between qubes as its own leak type ("Malicious software trying to use side channels to, e.g., actively guess some key material used in another VM") and says "neither Qubes firewall nor an empty NetVM are guaranteed to protect against leaks of types 1 and 2". So the limit covers the CPU-level leaks the issue is about, and the owner's steer builds the argument on it ("Qubes OS documents that it can't prevent all leaks").

## Gemini 4 Carbon (ready)

Every point says to keep a decision (the lead, the table, the FPU and branch split, the variance bounds, the folds and in-place edit, the reply's scope, D0). The only action, substituting PROOF_URL, is the publisher's. No change.

## Checks after the changes

style-check `--kind comment` and `--kind reply` (`--repo QubesOS/qubes-issues`) on both files: 0 failures, one warning each, S6 on the disclosure line. CLAIMS.md row 16 (comment) and row 13 (reply) quote the new sentences; sources.md has the new Arrow Lake quotes.
