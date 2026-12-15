# Responses to council round 9 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. All three critics gave valid reviews. GPT 6.3 Astra blocks on one point; Gemini 4 Neon and Gemini 4 Carbon say "ready", with non-blocking points. Every point is answered below. Round 10 judges the revised texts.

Visible words: comment 639 before, 633 after; reply 399 before, 437 after. The reply grew for two reasons. The blocking point's fix says what this issue asks instead of claiming the channels involve no CPU defect. And one new sentence answers @ryrona2's question about regular operating systems (Astra 2).

## GPT 6.3 Astra (1 blocking)

1. Blocking. Reply: "neither channel in my comment comes from a CPU bug" claims a cause that the record doesn't establish: it shows the two mechanisms, not that no hardware defect is involved. Accepted. The microcode sentence now says what the issue asks, and makes no claim about defects: "Microcode updates are the better fix for CPU bugs, but this issue asks whether Xen can limit what qubes learn from the CPU resources they share. I measured two such leaks." The two mechanism sentences follow. This also matches the owner's steer ("even though microcode fixes are preferable for actual issues").
2. Reply: @ryrona2's question "Wouldn't this affect regular operating systems too?" was left unanswered. Accepted, as a statement of what was tested and nothing more: "I tested only qubes under Xen, not processes on a regular operating system." CLAIMS.md row 5a (README setup).
3. Reply: leave the 200 bit/s example to the comment. Rejected. The owner's steer names both rates ("20 bits per second with 100% reliability and 200 bits per second at 95% reliability"), and the reply gives the measured figures for both: 64 of 64 in four runs, then 60 and 62 of 64 with a sender that stays busy during each 0 bit.
4. Comment: keep the frequency result first, the table, the receiver distinction, the boot split, the outlier and the limits. Kept.
5. Comment: keep the setup, forced lazy switching, passive result, PKRU condition, sender distinction, eager control, release defaults and the AMD and hybrid limits. Kept.
6. Comment: keep both stock baselines and the separate four-thread `performance` result. Kept.
7. Both texts: keep the in-place replacement, the separate reply, the links, the three folds and the disclosures; substitute PROOF_URL before posting. Kept; the publisher substitutes PROOF_URL (queue condition 5).
8. Reply: keep the laptop answer, the `smt=off` rationale, the E-core examples, the missing measurements and a conditional shared-cache risk. Kept ("probably another risk area", "I haven't measured anything on E-cores yet").

## Gemini 4 Neon (ready)

1. Reply: the documentation sentence had no connective to the opening stance. Accepted. It now comes first, and the stance follows with "So": "The Qubes OS documentation says Qubes OS can't prevent all leaks between qubes. So I'd wall off CPU features that qubes share when they're risky for side channels, for the same reason Qubes OS keeps `smt=off` by default."
2. Reply: "on 12th-gen Intel" is broader than the README's "12th-gen hybrid Core models". Accepted: "on 12th-gen hybrid Intel Core CPUs".
3. Reply: the disclosure didn't credit the source reading behind the Xen claims. Accepted: "re-check and source reading by Claude Opus 5.5, a source check by Claude Fable 5.2" are now in the reply's line, as in the comment's.
4. Comment: the passive-window sentence ran 32 words and repeated "windows". Accepted: "An observing qube then classified all 20 windows of each run correctly as busy or idle, for AVX2 loops and for OpenSSL SHA-512." Fold L: decoded=20/20 and false_positives=0 in all four passive runs.

## Gemini 4 Carbon (ready)

1. Comment: in the one-thread lock-hardening sentence, "it" stands behind "the default HWP request", and the four-thread sentences leave lock hardening implicit. Accepted: "took 1.2% longer with lock hardening than on a fresh stock boot" and "the fastest lock-hardened run fell between the two stock boots".
2. Comment: "I tried no other value" leaves "value" to point back into the option. Accepted: "I tried no other fixed level", which picks up "a fixed `desired:35`" in the sentence before.
3. Comment disclosure: the comma right after "Gemini 4 Neon," blurred where Claude Opus 5.5's group starts. Accepted. Claude Opus 5.5's group comes first now, so no internal comma follows a model name: "re-check, source reading and this text by Claude Opus 5.5, first measurements and their number check by Gemini 4 Neon, plan by Claude Fable 5.2 and Claude Opus 5.5, a source check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon".
4. Reply: the FPU paragraph repeats the comment; trim the passive-observer sentence if tightening. Rejected. That sentence is the non-cooperative result, the side channel in the Data leaks page's type 2. It's why the FPU item matters beyond a cooperative covert channel, which Qubes OS says it can't prevent. The owner's steer asks for the FPU example, and the reply keeps it to one paragraph.

## Checks after the changes

style-check `--kind comment` and `--kind reply` (`--repo QubesOS/qubes-issues`) on both files: 0 failures, one warning each, S6 on the disclosure line. CLAIMS.md rows 8, 15, 23 and 25 (comment) and 4, 5, 5a, 6 and 11 (reply) quote the new sentences.
