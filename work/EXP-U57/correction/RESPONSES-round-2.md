# RESPONSES, round 2 (the comment text), EXP-U57-comment-7690500383-edit

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (valid), Gemini 4 Neon (valid), the Fable 5.2 slot (failed, empty answer, not counted), Gemini 4 Carbon (replacement critic started by the tool, valid). Round result: blocking (3 valid critiques, 7 blocking points). Every change below is in the round-3 text (`comment-r3.md`); the folds are regenerated verbatim from the published folder (`folds.json`).

## GPT 6.3 Astra
- B1 (lock hardening "no larger than between boots" is false; four threads under `performance` is slower than both stock boots): accepted. The row now gives the one-thread figure with both stock boots and calls it "about as large as the variation between the stock boots", and adds "With four threads under `performance`, lock hardening was 2.7 to 2.9% slower than both stock boots." The proof README had the same overstatement; its summary bullet and verdict row now say the same as the comment.
- B2 (the logs show XCR0, not CR4.PKE): accepted. The text now says "with PKRU state enabled in XCR0 (`XCR0=0x2e7`), where Xen restores PKRU at a switch but not the AVX registers". That is the property Xen acts on: `handle_xsetbv()` sets `nonlazy_xstate_used` from the guest's XCR0 (`xstate.c:978-979`), and the restore is `i387.c:222-237`. The CR4.PKE wording is gone from the comment and the README.
- B3 ("HDC on and off" overstates what the b2 logs show): accepted. The text says "on stock boots and with `cpufreq=hwp:hdc=no`", and the frequency fold says that Xen logs the HDC state only with `loglvl=all`, which that boot didn't have, and points to the record, which explains the check (no warning for the option; the first record's boot with the same option and `loglvl=all` printed `HDC supported, disabled`).
- N1 (which observation led to the earlier conclusion): accepted in current-state form, now through the frequency table (both receivers, three settings) and "With only the second receiver, `performance` looks like it closes the channel." No reference to an earlier text (D2.9).
- N2 (split the `desired:35` sentence; no recommendation): accepted; two sentences, and the text recommends no frequency setting.
- N3 (name the actors): accepted: "The frequency test needs two cooperating qubes on different cores, so it shows a covert channel. The FPU test saw AVX activity in another qube on the same core without its cooperation, but not what its registers held."
- N4 (dangling "Forced off"): accepted: "With eager FPU off, the observing qube told AVX2 bursts ... in all 20 windows, and it did the same for OpenSSL SHA-512."
- N5 (`hdc=no` range needs its conditions): accepted: "At stock HWP settings, the sleeping receiver still decoded 63 or 64 of 64 bits in six runs." The other receiver's 64 and 59 and the turbo-off runs are in the fold.
- N6 (recommendation phrased as a decision): accepted: "so such a default would only fit R4.3".
- N7 (say why the old E-core reasoning no longer applies): partly accepted. The text states the source fact ("In the source, Xen 4.19.6 and 4.22 read only CPUID leaf 0xB for the topology") and that nothing was measured. It doesn't name the shared-L3 result or the nested listing, because the regenerated comment no longer contains them (D2.9: regenerate, don't append); the README explains why the nested listing shows nothing, and GitHub keeps the edit history.
- N8 (per-call wording; the cost fold's summary): accepted: "the lowest time with lock hardening was 2515.9 ns per call"; the fold summary says "per-call times".
- N9 (in-place edit, permalink, disclosure from records): accepted; the disclosure is filled in from the final council records, and the queue item asks the judge to check it against them.

## Gemini 4 Neon
- B1 (lock-hardening row omits the four-thread slowdown): accepted, as GPT B1.
- B2 (disclosure pre-filled; "first measurements" has no meaning in a replacement comment): accepted. The reviewer list is written from the council records once the last round has run, and the step is named for what the comment uses from the first record: "nested boots by Gemini 4 Neon".
- N1 (`hdc=no` row conditions; b2 caveat in the fold): accepted, as GPT B3 and N5.
- N2 ("re-check record" leaks revision history): accepted: "[The measurement record](PROOF_URL)". The queue item keeps the judge's checks (permalink substitution, no reply or quote before the edit).
- N3 (dangling modifier, ambiguous "another" and "it"): accepted: the FPU row names eager FPU in each sentence ("With eager FPU on, the default on this CPU, no read in 18 runs showed AVX state in use."; "Turning eager FPU off saved no measurable time."), and the actors sentence is rewritten as in GPT N3.
- N4 (topic progression; PKU sentence placement; limitations paragraph): accepted: the PKRU sentence is in the FPU row, the Xen 4.19.6 and 4.22 sentences stay together, and the two untested-hardware sentences have their own paragraph.
- N5 (heavy subject in the lock row): accepted: "In a one-thread dom0 `sched_yield` loop, the lowest time with lock hardening was ...".
- N6 (dense `desired:35` sentence; run count for the averaging receiver): accepted, as GPT N2; "in both of its runs" added.
- N7 (prescriptive R4.3 wording): accepted, as GPT N6.
- N8 (fold intro punctuation; PVH guests are reported on the HVM line; add the shared-core AVX trial): accepted: the fold intros have no comma splices or semicolons, the FPU fold greps `Support for HVM VMs`, and the cost fold adds the `SHARE` lines that back "saved no measurable time".

## Fable 5.2 slot
- Empty answer (1 byte at 04:55:13): not a review; nothing to answer.

## Gemini 4 Carbon
- B1 (lock-hardening row omits the four-thread slowdown): accepted, as GPT B1.
- B2 (the stock baseline behind "still decoded" and "stayed open" isn't visible, and after the in-place edit nothing else in the thread shows it): accepted. The frequency result is now one 3-row table (D1.3): stock (EPP 128), `performance` and `desired:35`, each for both receivers, with run counts (stock: 63 or 64 in 18 runs and 59 to 64 in 4 runs). The `hdc=no` boot is stated in one sentence below it ("The runs on stock boots and with `cpufreq=hwp:hdc=no` gave the same picture"), and the fold lists every run with its boot.
- N1 (describe the 150 ms receiver by what it does): accepted: "Receiver that keeps its core busy through a 150 ms window per bit". Its source: the first record's `hwp_rx.c` sleeps 25 ms at both ends of a 200 ms slot and spins in between.
- N2 ("re-check record"; drop the nested AMD clause, which isn't in this lane's record): accepted: "[The measurement record](PROOF_URL)", and the nested-boot clause is gone; the AMD limit stays ("I don't have an AMD machine, so I couldn't measure the signal or its cost on AMD").
- N3 (disclosure must name the round-2 replacement critic): accepted; the closing line is written from the round summaries and names Gemini 4 Carbon.
- N4 (dangling "Forced off"; split phrasal "told ... from"): accepted: "With `spec-ctrl=eager-fpu=0`, the observing qube distinguished AVX2 bursts in the other qube from idle time in all 20 windows".
- N5 (`desired:35` sentence): accepted; the numbers are in the table.
- N6 (heavy subject in the lock row): accepted: "With `spec-ctrl=lock-harden`, a one-thread dom0 `sched_yield` loop took at least 2515.9 ns per call".
- N7 (modals and contracted auxiliaries; the "guests with CR4.PKE=0" term shift): accepted: "would only fit R4.3", "couldn't measure", "didn't save measurable time", "None of the tests read memory contents or keys", "I didn't test other `desired` values"; CR4.PKE is gone (GPT B2).
