# RESPONSES, round 3 (the comment text), EXP-U57-comment-7690500383-edit

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (valid), Gemini 4 Neon (valid), the Fable 5.2 slot (failed again, empty answer, not counted), Gemini 4 Carbon (replacement critic, valid, "ready after the non-blocking changes"). Round result: blocking (3 valid critiques, 5 blocking points). Changes are in the round-4 text. After round 3's context was built, the proof README changed its receiver name only ("keeps its core busy through a 150 ms window"), to match the comment; no number changed.

## GPT 6.3 Astra
- B1 (the one-thread minimum holds for the default HWP request only; under `performance` lock hardening's minimum was 2510.3 ns): accepted. The sentence now starts "With the default HWP request, lock hardening (`spec-ctrl=lock-harden`) gave a fastest one-thread run of 2515.9 ns per call ..."; the four-thread comparison under `performance` stays.
- N1 ("looks like it closes" makes readers look back): accepted: "The busy receiver alone would have suggested that `performance` closes the channel."
- N2 (state the `hdc=no` result explicitly): accepted: "On that boot, with the default HWP request, the sleeping receiver decoded 63 or 64 bits in all six runs." The lead also answers the `hdc=no` question first (Neon B2).
- N3 (name the covert channel in the opening; move the passive observation into the FPU paragraph): accepted: the opening says "so this is a covert channel between cooperating qubes", and the FPU paragraph says "a qube on the same core detected AVX activity in the other qube without its cooperation ... it saw only activity, not what the registers held". The setup paragraph keeps only the environment and "None of the tests read memory contents or keys."
- N4 (PKRU sentence placement): accepted: "PKRU state was enabled in XCR0 in all 18 runs with eager FPU off. In that case Xen restores PKRU at a switch, but not the AVX registers." (18 = the seven b1 and eleven b4 runs, all `xcr0=0x2e7` in the FPU fold.)
- N5 ("reports as invalid" reads like a boot observation; "such a default"): accepted: "The Xen 4.22 parser rejects `spec-ctrl=eager-fpu=1`, so adding that option would only make sense for R4.3."
- N6 (topology claim scope): accepted: "In both Xen versions, `detect_extended_topology()` reads leaf 0xB, not 0x1F."
- N7, N8 (keep conditions, folds, link; in-place edit; disclosure from records without the empty review): accepted; the queue item's conditions cover the thread check and the permalink.

## Gemini 4 Neon
- B1 (one-thread lock claim without the HWP condition): accepted, as GPT B1.
- B2 (the lead answers the old comment, not the issue body, which asks about `cpufreq=hwp:hdc=no`; the `desired:35` outcome isn't interpreted): accepted. The text now opens "Disabling HDC doesn't close the cross-core frequency channel on an Intel Xeon E-2386G, and neither does the HWP performance preset.", names both options in the next sentence, and says "A fixed `xenpm set-cpufreq-cppc desired:35` brought it near chance."
- B3 ("also worked" implies an untested PKRU-off case): accepted, as GPT N4; the sentence states the condition of all 18 runs and makes no comparison.
- B4 (the disclosure shows internal stages, "plan review also" misleads, and the list must come from the finished records): accepted. The closing line is one list, "measurements, source reading and text by Claude Opus 5.5, review by <every model that gave a valid review in any round>", written after the last round from the round summaries. The empty Fable-slot answers are left out.
- N1 ("the signal or its cost" two paragraphs away): accepted: "so I couldn't measure the lazy-FPU signal or the cost of eager FPU on AMD."
- N2 ("stock (EPP 128)" collides with "stock boots"; pooling unclear; heavy subject): accepted: the table column is "HWP request" with rows "firmware default (EPP 128)", "`performance` preset" and "`desired:35`", and the next sentence says "The table pools the boots with the stock Xen command line and the boot with `cpufreq=hwp:hdc=no`." The fold intro uses the same terms.
- N3 ("passed bits" before the table): accepted: "In each run a cooperating sender qube on one core sent a 64-bit payload to a receiver qube on another core at 5 bits/s".
- N4 (unscoped cost sentence): accepted: "Turning eager FPU off didn't save measurable time in hypercall loops, qrexec calls, qube starts or AVX work on a shared core."
- N5 (PVH and the HVM line in the fold): accepted: the setup sentence says "between two PVH test qubes", and the FPU fold says "The test qubes were PVH, which Xen lists under HVM."
- N6 (the cost fold summary): accepted: "Cost: dom0 hypercall loops (per call), qrexec calls and 1 GiB transfers, qube starts, and AVX work on a shared core".

## Fable 5.2 slot
- Empty answer again (1 byte at 05:18:54): not a review.

## Gemini 4 Carbon (no blocking points)
- N1 (heavy subject; "stock" in two senses; pooling): accepted, as Neon N2.
- N2 ("also" implies a PKRU-off arm): accepted, as Neon B3.
- N3 (backticks on run labels in the fold intros): accepted: s0, b1, b2, b4, b5, dstock, fstock, covert-N, -int, SHARE are plain text now; only Xen options keep code format.
- N4 (one plain review clause; the 150 ms receiver's source; PROOF_URL): accepted: "measurements, source reading and text by Claude Opus 5.5, the 150 ms receiver built from source written by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5". The frequency fold also says the -f receiver was "built from the first record's source". PROOF_URL stays for the publisher (queue format), and the queue item's conditions require the substitution and a style-check on the resolved bytes.
