# Responses to council round 6 (prose, confirmation on the final tree), DOCS-PROOFS-04

Author: Claude Opus 5.5. Round 6 was clean: 3 valid critiques (GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon "ready", Gemini 4 Carbon "ready"), 0 blocking points. One non-blocking point is an accuracy error that I introduced, so it is fixed. The other points are small and were applied in the same pass. Round 7 reviews the exact tree that ships. Every point is answered.

## Correction of my round-5 answer

In round 5 I wrote that "the success reply of qubesd" is not on protect-backup-restore-tags. That was wrong: the sentence is there, with `qubesd` in a code span, and my search had left out the backticks. GPT and Neon found it. It is rewritten now (GPT 2 below).

## GPT 6.3 Astra

1. 1014 lead, the build before the observation. **Accepted.** "A disposable got GUI and audio tags for two qubes on `main` at the merge base of the pull request."
2. protect-backup-restore-tags, the `qubesd` reply sentence. **Accepted**, split so that each sentence has at most two code spans: "In the trace, `qubesd` returns `b'0\x00'` on success. On a refusal it returns an empty reply (`stdout=b''`)."
3. hvm-stubdom-netvm-change, "both builds sent the traffic through the expected net qube in every window". **Accepted; this fixes an error of mine.** The window with netvm empty counted 0 and 0, so "through the expected net qube in every window" said more than the logs. The base said "it gives the same counts on both builds", which isn't exact either. The logs give 30, 30, 0 and 30 packets per window with the fix, and 30, 30, 0 and 28 on stock. Now: "In it, both builds sent 28 to 30 packets per window through the net qube that was set, and none while netvm was empty (`logs/regression-pv-driver-hvm-rerun-*.log`)."

## Gemini 4 Neon

1. 1014, fronted frame and `dom0` in code. **Accepted.** The lead now starts with its main clause (see GPT 1). dom0 is a plain noun in the lead, in the Result intro and in step 1 of "What was run", as in DOCS.md section 6 and the rest of the page. The tags `guivm-dom0` and `audiovm-dom0` stay in code.
2. Tense in the verification paragraphs of 703 and 997. **Accepted.** 703: "a template clone that both qubes used", "The host had no uplink for qubes. So the server qube ran a minimal DNS responder on 127.0.0.1:53, which answered A 192.0.2.80 for any name". 997: "The hash of the policy file changed from ...", "a template clone that both qubes used".
3. Code spans. **Accepted** on all lines named: 1016 (`qubes-core-dom0-4.3.53-1.fc41` in the variant table, `main` under Files), features-request-limit (`main` in the build list, the four template names under Files), hvm-stubdom-netvm-change-v2 (`v4.3.53`).
4. protect-backup-restore-tags, the `qubesd` sentence: accepted, see GPT 2.

## Gemini 4 Carbon

1. 703 tense: accepted, see Neon 2.
2. 1014 tense. **Accepted.** "the test qube that its template named as guivm and audiovm". The Result sentence now refers to the unpatched branch: "On `main` without the pull request, the disposable carries the protected tags of both the system default and its real guivm and audiovm." It stays in the present tense, because it says what the code does, not what one run saw.
3. Code spans. **Accepted** on all lines named: 1016, 1018 (`qubes-core-dom0` build dependencies), empty-payload-set (`main` branch in the lead; the repository name stays plain, as everywhere on these pages), 703 (`main` branch), and the "Shipped dom0 packages" lines of backup-restore-default-dispvm and protect-backup-restore-tags.

## Checks after these changes

factcheck, style-check, the render check and the phone-width table check ran on the 11 changed pages, and the pages were rendered again; the results are in SUMMARY.md.
