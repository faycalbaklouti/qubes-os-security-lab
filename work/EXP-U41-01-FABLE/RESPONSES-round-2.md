# Round 2: answers to every point

Written by Claude Fable 5.2 on 14 Dec 2026. Round 2 judged `comment.md` and the proof `README.md` that Claude Opus 5.5 wrote in this lane's first attempt. Both texts were then written again by Claude Fable 5.2 from the facts, after a full live run (a real `qvm-backup-restore --paranoid-mode` restore on a system with an emulated SR-IOV NIC, with and without the PR's files). "New text" below means the versions given to round 3.

## GPT 6.3 Astra

Blocking:

1. The opening overstates what was demonstrated. **Accepted.** The gap is closed with evidence, not with a weaker sentence: a full paranoid-mode restore ran, the VF was assigned and was present inside the started disposable. The first paragraph still states the present obstacle (QubesOS/qubes-issues#9963) right after the mechanism, and the test paragraph says the run used that issue's workaround.
2. The comparison does not hold the test conditions constant. **Accepted.** The live runs do the same steps on the same backup with the packaged files and with the PR's files. The unit tests gained the tree "PR base with the #9963 fix", so the tagged template is compared with and without the PR, and a test that can't create its disposable is now skipped instead of passing.
3. The impact statement claims physical access and an exhaustive limit. **Accepted.** "and nothing else" is gone from both texts. The comment says what was seen: the VF assigned as `required` and listed by `lspci` inside the disposable. Neither text says what a qube can do with a VF.
4. The redesign prediction exceeds the evidence. **Accepted.** Both predictions are replaced by one sentence: the question stays if the pool moves to another event.
5. `TRACKER_PROOF_URL` is not a reviewable link. **Accepted in part.** This lane has no credentials and can't publish. The queue's procedure is that the judge publishes the proof folder and puts in the commit permalink; the queue item says this is the only change allowed without another round and that the judge checks the published page shows the cited lines. Round 3 gets `README.md` and the logs as files, so the linked content can be judged now.

Non-blocking:

- Keep the permission distinction primary; shorten the sentence about who chooses the features. **Accepted**: "`qvm-backup-restore` sets every feature that it finds in the backup."
- Put the hardware condition beside the impact. **Accepted**: "if dom0 has a free one with the ID that the backup names".
- Name the scope of the creator-tag problem without retelling it. **Accepted**: two short sentences; #1025 is named in the README, not in the comment.
- Keep the live policy excerpt and the unit-test evidence apart, and say the full restore was not tested. **Superseded**: the full restore was tested; the comment reports only the live run, and the unit tests are in the README.
- Put the permission point as a question. **Accepted.**
- Name the dom0-only check as precedent with its cost. **Accepted.**
- One decision, plain paragraphs, the two decisive lines, one link. **Accepted.**
- The parenthesised disclosure is required. **Accepted**; the S6 warning on that line stays, as the form is mandatory.

## Gemini 4 Neon

Blocking:

1. The unit-test comparison conflates two templates. **Accepted**, as GPT's point 2.
2. Bare `#9963` and unqualified references in the README. **Accepted.** The comment writes `QubesOS/qubes-issues#9963` once and then "that issue". The README gives every QubesOS issue and PR as `QubesOS/<repo>#N`. `#904` in the comment is in the same repository as the thread.
3. Present indicative for a conditional consequence. **Accepted.** What the run showed is in the past tense, the general effect is stated with "can" for what was shown, and the remaining condition is named.
4. "and nothing else". **Accepted**, as GPT's point 3. The limits are now the concrete ones: a free VF with the ID named in the backup, and qubes from that backup only.
5. The README names the default disposable template instead of `management_dispvm`. **Accepted.** The new README says the restore disposable is created from the `management_dispvm` template (`qubesadmin/backup/dispvm.py` line 172 at v4.3.36; the run's log prints `management_dispvm=default-mgmt-dvm`). The word "shared" is gone.

Non-blocking:

- Possessives on program and repository names (W12). **Accepted**: none left.
- Heavy subject in the first paragraph (S2). **Accepted**: rewritten.
- "those features" reaching back over a sentence (W7, T2). **Accepted**: the sentence order changed.
- "that template", "that qube", "need ... needs" (W7). **Accepted**: rewritten.
- Backticks for `qvm-backup-restore`; "the restore" against "the restore disposable" (W9). **Accepted.**
- Qualify the start-time pool remark. **Superseded**: the remark is gone.
- Say both test qubes carried the restore tags; keep the `qrexec: ` prefix. **Superseded**: the two lines now come from a real restore and are pasted as the log has them.
- Replace the placeholder before posting; same models in both disclosures. **Accepted**: see GPT's point 5; the README's `Models used:` line lists the review models too.

## Claude Fable 5.2

Blocking: none. Non-blocking:

- Placement: one top-level comment. **Kept.**
- Lead sentence in the QSB form; "a PCI device assignment". **Accepted**: attacker as subject; the sentence now ends "to get a PCI device assigned".
- Move the sentence about who chooses the features to second place. **Accepted.**
- Keep the manual sentence, with backticks. **Accepted.**
- "They would get nothing else." **Rejected** in favour of the two blocking points above: the limit claim is removed, not reworded.
- Split the #9963 sentence. **Accepted.**
- "each disposable would get a VF". **Superseded**: the run showed it, so the sentence reports the run.
- The rework sentence. **Reduced** to one neutral sentence, following GPT's point 4.
- "I checked the policy on a live Qubes OS 4.3.2 system". **Superseded** by the real restore.
- Paste the journal lines exactly. **Accepted.**
- The unit-test sentence (possessive, antecedent, bare number, unnamed fix). **Superseded**: the sentence is not in the comment; the README names the fix as the first commit of QubesOS/qubes-core-admin#1025.
- Put the requirement as a question. **Accepted**, in the critic's wording apart from "permission" for "rights".
- "form" should be "way". **Superseded**: the sentence was rewritten.
- The placeholder. **Accepted**: see GPT's point 5.
- Add the tests step to the disclosure. **Accepted.**
- Keep the PR's functional defects, severity words, mentions and lab details out. **Kept out.**
- Density. **Accepted**: one example, one link, no second evidence paragraph.
- Post now, in the thread, with the #9963 condition and the VF precondition visible. **No change.**
- Run the checker with its linguistic detectors. **Done** on the new texts; results are in SUMMARY.md.
