# Responses to council round 10 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. All three critics gave valid reviews with "BLOCKING: none" and "ready", so the round is clean. Five of the non-blocking points change a fact's precision or scope, so I applied them. Round 11 judges the result, because the posted bytes must be the last round's inputs.

Visible words: comment 633 before, 664 after; reply 437 before, 444 after. The comment grew because of one new qualifying sentence on the four-thread result (Neon 3) and the explicit PKRU scope (Neon 2).

## GPT 6.3 Astra (ready)

1. Comment: "This CPU switches eagerly by default" gives the CPU a decision that is Xen's. Accepted (Neon 1 too): "Xen switches eagerly by default on this CPU, so I turned that off with `spec-ctrl=eager-fpu=0`." The README attributes it to `should_use_eager_fpu()` in Xen.
2. Comment: keep the frequency result, table, receivers, boot split, outlier and limits. Kept.
3. Comment: keep the setup, forced lazy switching, passive result, PKRU condition, both senders, the eager control and the release distinctions. Kept.
4. Comment: keep both stock baselines, the uptime difference, the four-thread `performance` result and the ordinary-use checks. Kept, with Neon 3's qualification added.
5. Reply: "I measured two such leaks" leaves cooperation and passive observation to the reader. Accepted in the clock sentence (Neon 4 and Carbon 1 asked for the same): "In one, the load on one core changes the clock of another core, and I tested it only between two cooperating qubes." I kept both mechanism sentences instead of replacing them, because they are the answer to the microcode question. The passive FPU result is in the next paragraph ("A qube could also tell when another qube on that core was running AVX2 or OpenSSL SHA-512 work and when it was idle").
6. Reply: "Your laptop also has E-cores. E-cores come in clusters that share an L2 cache." repeats what the reader told us. Accepted: "The E-cores in your laptop share an L2 cache within each cluster." The conditional risk, the two chips without Hyper-Threading and "I haven't measured anything on E-cores yet" stay.
7. Reply: keep the laptop answer, apology, correction link, microcode sentence, `smt=off` rationale, the limit on regular systems, both rates with their sender condition, the passive result and the Xen defaults. Kept.
8. Both texts: keep the in-place edit, the separate reply, the folds, links and disclosures; substitute PROOF_URL. Kept; the publisher substitutes PROOF_URL.

## Gemini 4 Neon (ready)

1. Comment: "This CPU switches eagerly by default". Accepted, as Astra 1.
2. Comment: "This held with PKRU state enabled ..." reads as limited to the passive runs, though Fold L shows `xcr0=0x2e7` in all 18 lazy-FPU runs. Accepted. The sentence now comes after the covert results and names its scope: "In all 18 runs with lazy switching, the observing qube had PKRU state enabled in its XCR0." Fold L: 18 lines, the 4 passive and 14 covert runs of b1 and b4. This also clears the W7 INFO note on "This".
3. Comment: the four-thread `performance` result of 2.7 to 2.9% may partly be boot variance, since b1 (`eager-fpu=0`, no lock hardening) was 1.7 to 1.9% slower than both stock boots in the same test. Accepted, because it limits a cost figure that maintainers would otherwise read as lock hardening's: "But without lock hardening, the boot with `spec-ctrl=eager-fpu=0` was also 1.7 to 1.9% slower than both in that test." Fold C: b1 hwpperf yield_4t min 625.5 against 615.0 and 613.9; b1's Other line has no LOCK_HARDEN. CLAIMS.md row 25a.
4. Reply: the clock sentence omits that only cooperating qubes were tested. Accepted, as Astra 5.

## Gemini 4 Carbon (ready)

1. Reply: say that the clock test ran only between two cooperating qubes. Accepted, as Astra 5.

## Checks after the changes

style-check `--kind comment` and `--kind reply` (`--repo QubesOS/qubes-issues`) on both files: 0 failures, one warning each, S6 on the disclosure line. On the comment, the new sentence first had an eight-word subject (S2 INFO), fixed by fronting "without lock hardening". CLAIMS.md rows 14, 16 and 25a (comment) and 5, 12 and 14 (reply) quote the new sentences.
