# RESPONSES, round 4 (the comment text), EXP-U57-comment-7690500383-edit

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (all valid, no blocking points, each "ready after the non-blocking changes"); the Fable 5.2 slot failed again (empty answer, not counted). Round result: clean (3 valid critiques, 0 blocking points).

All points below are wording; none found a wrong number or claim. They are applied in the round-5 text, and round 5 checks that text, because the text that is posted must be a reviewed round's bytes (precedent: EXP-U35-F07 ran round 5 after a clean round 4). The round-4 bytes stay in `comment-r4.md`.

## GPT 6.3 Astra
- N1 ("brought it near chance" has no clear antecedent): accepted: "With `xenpm set-cpufreq-cppc desired:35`, both receivers were near chance, which is 32 of 64 bits, in all but one run." I kept "near chance" with an explicit subject instead of "about half the bits correctly": 25 of 64 isn't about half, and the 42/64 run isn't near chance, hence "in all but one run".
- N2 (long sentence; say what the table counts): accepted: "The two qubes cooperated across separate cores, so this is a covert channel. In each run a sender qube sent a 64-bit payload at 5 bits/s to a receiver qube. Bits decoded out of 64 in each run:". The table keeps its three rows and both receivers.
- N3 (the `hdc=no` boot doesn't log the HDC state): accepted: "The cross-core frequency channel stayed open on an Intel Xeon E-2386G with the boot option that turns HDC off, and with the HWP performance preset." The frequency fold keeps the note on HDC logging.
- N4 (split the detection sentence): accepted: "The observing qube distinguished both AVX2 and OpenSSL SHA-512 bursts from idle time in all 20 windows of each test. It saw activity, not register contents."
- N5 (say that both lock-hardening comparisons use the fastest runs): accepted: "... took 2515.9 ns per call at best, against 2485.1 and 2514.9 ns on the two stock boots" and "Under `performance`, its fastest four-thread run took 2.7 to 2.9% longer than the fastest run on either stock boot." (631.4 ns against 615.0 and 613.9 ns in the cost fold.)
- N6 (the AMD limit belongs next to the AMD default): accepted: it ends the Xen version paragraph; the hybrid-CPU limit and the leaf 0x1F source fact keep their own paragraph.
- N7 (keep conditions, folds and the record link): kept.
- N8 (shorten the disclosure): accepted: "150 ms receiver by Gemini 4 Neon". The line has 35 words and style-check gives no S6 warning now. The models come from the four round summaries: round 1 GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (the Fable slot's actual model, a plan review); rounds 2 to 4 GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; the empty Fable-slot answers are left out.
- N9 (`PROOF_URL`, thread check): unchanged; both are conditions in the queue item.

## Gemini 4 Neon
- N1 ("built from the first record's source" and "the record" have no referent in the comment): accepted: the provenance clause is gone from the frequency fold (the disclosure names the receiver's author), and the fold says "the measurement record says how the option was checked".
- N2 (the "it" antecedent): accepted, as GPT N1.
- N3 (the setup sentence puts the dom0 loops "between two PVH test qubes"): accepted: "... `smt=off` and KSM off in dom0. The cross-qube tests ran between two PVH test qubes."
- N4 (four threads with the default HWP request; name the statistic): accepted: "With four threads and the default HWP request, lock hardening stayed within the range of the stock boots." (627.5 ns against 618.6 and 627.7 ns), and the fastest-run wording of GPT N5.
- N5 ("both Xen versions" points two paragraphs back): accepted: "In Xen 4.19.6 and 4.22, `detect_extended_topology()` reads leaf 0xB, not 0x1F."
- N6 (repeated "cooperating"; the PKRU sentence needs its link to the detection): accepted: "cooperated" appears once, and the PKRU sentences now follow the detection lines: "PKRU state was enabled in XCR0 in all 18 runs with eager FPU off, so the signal isn't limited to guests without PKRU. Xen restores PKRU at a switch in that case, but not the AVX registers." The sentence names what the logs show (PKRU in XCR0), not CR4.PKE.
- N7 (check the disclosure against the records): accepted, as GPT N8.

## Gemini 4 Carbon
- N1 (disclosure over 35 words): accepted, as GPT N8.
- N2 ("first record's" possessive and referent in the frequency fold): accepted, as Neon N1.
- N3 (light verb and length in the lock sentence; four threads with the default HWP request): accepted, as GPT N5 and Neon N4: "In a one-thread dom0 `sched_yield` loop with the default HWP request, lock hardening (`spec-ctrl=lock-harden`) took 2515.9 ns per call at best, against 2485.1 and 2514.9 ns on the two stock boots." (31 words, "lock hardening" as subject).
- N4 ("It distinguished" after two qube noun phrases; 36-word setup sentence): accepted, as GPT N4 and Neon N3.
- N5 (decisions and publish-time gates): no change.

## Fable 5.2 slot
- Empty answer (1 byte at 05:33:22): not a review.
