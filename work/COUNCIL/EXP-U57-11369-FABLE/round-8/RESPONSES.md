# Responses to council round 8 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. Round 8 re-ran round 7 on the same files. GPT 6.3 Astra and Gemini 4 Neon gave valid reviews, both with "BLOCKING: none" and "ready after the non-blocking changes", so the round is clean. Gemini 4 Carbon timed out after 900 s and counts as not done.

I applied the points below in texts/ unless the answer gives a reason. Round 9 judges the revised texts, because the posted bytes must be the last round's inputs. Visible words: comment 632 before, 639 after; reply 374 before, 399 after. The reply grew because four long sentences became short ones, because of the default-HWP qualifier (Neon 3), and because it now says what `smt=off` doesn't stop instead of "doesn't separate them" (Astra 8).

## GPT 6.3 Astra (no blocking point)

1. Comment: name `cpufreq=hwp:verbose,hdc=no` instead of `cpufreq=hwp:hdc=no`. Rejected. The visible text names the option the issue proposes, and `verbose` only adds log output. Fold F says "Boot `b2` had `cpufreq=hwp:verbose,hdc=no`", and the README explains why that boot printed no HDC line (a debug message, no `loglvl=all`). The sentence now also gives the boot split (Neon 4).
2. Comment: "This held with PKRU state enabled in the observing qube's XCR0" (W7). Rejected. W7 allows "This" when the antecedent is the previous main clause, as here. The sentence is there to say the result held with PKRU state enabled, which corrects the issue body's `CR4.PKE=0` condition. "The observing qube had PKRU state enabled in XCR0 throughout" would leave the reader to infer that.
3. Comment: split the four-thread sentence. Accepted: "With four threads and the default HWP request, the fastest run fell between the two stock boots. Under the `performance` preset, it took 2.7 to 2.9% longer than both." Fold C: 627.5 between 618.6 and 627.7; 631.4 against 615.0 and 613.9.
4. PROOF_URL: no change in the text. The publisher replaces it with the README permalink (queue condition 5). The comment has no edit history.
5. Reply: split the correction sentence at the colon. Accepted, keeping the present tense for behaviour (S4): "I corrected [my comment above](...). The HWP `performance` preset doesn't close the CPU clock channel after all. With the default HWP request, I also can't separate the lock-hardening cost I gave from differences between boots." The qualifier is Neon 3.
6. Reply: "neither channel in my comment needs one" has two possible antecedents. Accepted, as Neon 1: "neither channel in my comment comes from a CPU bug."
7. Reply: split the sentence on eager defaults, Xen 4.22 and scope. Accepted: "Xen 4.19.6 in R4.3 also switches eagerly by default on 12th-gen Intel. Xen 4.22, on the development branch, has no lazy mode. So the FPU item is about R4.3 on AMD and some other CPUs." README source table: "family-6 models the list doesn't name, such as this Xeon and the 12th-gen hybrid Core models, get eager FPU".
8. Reply: the E-core sentence. The split is accepted. "Worth investigating" is rejected: the account owner's steer calls the shared L2 "another risk area", and "probably" marks it as an inference with its reason in the same sentence (W4). New text: "E-cores come in clusters that share an L2 cache. `smt=off` doesn't stop two qubes from running on one cluster at the same time, so that shared cache is probably another risk area." sources.md records that the L2 fact rests on the issue body, because no independent page could be fetched on 15 Dec.
9. Disclosures: kept in the parenthesised form. The S6 long-sentence warning on each line is the required attribution. Credited reviewers, checked against completed reviews: GPT 6.3 Astra (rounds 1 to 6 and 8), Gemini 4 Neon (rounds 1 to 5 and 8), Gemini 4 Carbon (rounds 2 to 4).

## Gemini 4 Neon (no blocking point)

1. Reply: "needs one" (W7). Accepted, as Astra 6.
2. Reply: the documentation sentence followed the two channel sentences without a link. Accepted. It now comes right after the opening sentence, so it reads as part of the reason, before the microcode sentence and the two channels. The owner's steer has the same order.
3. Reply: "I can't separate the lock-hardening cost I gave from differences between boots" could read as contradicting the edited comment's 2.7 to 2.9% four-thread result under `performance`. Accepted: "With the default HWP request, I also can't separate the lock-hardening cost I gave from differences between boots." The cost I gave (1.2% with one thread, 1.4% with four) was measured with the default request: the original comment says "default HWP `EPP=128` caused clock dips in 3 of 5 clean-stock runs".
4. Comment: "Each row pools stock boots" implies two stock boots for the busy receiver, which ran on s0 and b2 only. Accepted: "Each row pools the stock boots (two for the sleeping receiver, one for the busy one) and one boot with `cpufreq=hwp:hdc=no`, which made no consistent difference." Fold F: the `-d` runs are on s0, b5 and b2, the `-f` runs on s0 and b2.
5. Comment: split the eager-on count from the cost. Accepted: "With eager switching on, no read showed AVX state in use, out of 7.95 billion in 18 runs. Turning eager switching off saved no measurable time."
6. Comment disclosure: three semicolons, a nested clause, and "first version of this comment". Accepted. The line now lists only the steps behind the current text, comma-separated like the reply's: "first measurements and their number check by Gemini 4 Neon, re-check, source reading and this text by Claude Opus 5.5, plan by Claude Fable 5.2 and Claude Opus 5.5, a source check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon". The first version was Gemini 4 Neon's text on the old body, which the edit replaces; GitHub's edit history keeps it. Claude Opus 5.5's review of the round-1 plan is covered by "plan by ... Claude Opus 5.5". With the Gemini group down to one phrase, commas are no longer ambiguous, which was round 6's reason for semicolons.

## Gemini 4 Carbon

Timed out after 900 s, no answer. Not done.

## Checks after the changes

style-check `--kind comment` and `--kind reply` (`--repo QubesOS/qubes-issues`) on both files: 0 failures, and one warning each, S6 on the disclosure line. The three semicolon warnings on the comment's disclosure line are gone. CLAIMS.md rows 6 (comment) and 2, 5, 11 and 12 (reply) now quote the new sentences.
