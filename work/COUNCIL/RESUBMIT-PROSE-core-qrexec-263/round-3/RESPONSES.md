# Round 3 (prose): answers to every point

Council item RESUBMIT-PROSE-core-qrexec-263, round 3, kind prose, artifact `body.md` with sha256 `c8ee3b2b...` (kept as `rounds/round-3-body.md`). Result: clean, three valid critiques, no blocking point. Verdicts: Claude Opus 5.5 and GPT 6.3 Astra "ready after the non-blocking changes", Gemini 4 Neon "ready". Claude Fable 5.2 wrote the round 3 text. Claude Opus 5.5 wrote these answers and the revision. The writer gate moved this lane to Opus 5.5 on 15 Dec 2026 at 10:04 UTC because Fable 5.2 and Fable 5.1 didn't answer. The revision is the artifact of round 4 (`rounds/round-4-body.md`), run with `--author anthropic/claude-opus-5-5`.

Why a fourth round after a clean one: Opus point 1 is a "no" on D6 row 9 (a claim that the linked page doesn't show), and D6 says never to post with a known "no". Fixing it changes the text, so the text goes through one more round. The other accepted points change wording only.

## Claude Opus 5.5 (verdict: ready after the non-blocking changes)

1. The `deny` limit has no evidence on the linked page. Accepted, and fixed with a link instead of a cut. The PR's earlier record has the log at the same tracker commit `d0b48fd4`: `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/logs/limits-official/limits.txt`. Its case L1 runs the official `qubes-core-qrexec` 4.3.15-1.fc41 (the "before" packages of this record too) with a `deny` rule for the RemoteVM the caller names. The result is "Request refused", "denied by policy" and "(no transport call)". The limit is about the official packages, and the change doesn't touch policy evaluation, so the earlier record's log is the right evidence; this record's README already links that record. The same log also shows case L2 (a RemoteVM behind another relay isn't reached), which backs "One relay qube must serve both ...". The sentence now reads "A `deny` rule for the RemoteVM the caller names still stops the call ([log](...))." That isn't a tautology, because it says what the bug leaves intact: the policy check of the named RemoteVM. The link answers 200 to a logged-out reader. The log uses the earlier record's qube names, but it is a linked page, not part of the body. I didn't add the limit to the proof page's "Not covered" list: the tracker is read-only for this lane, and the direct link makes that unnecessary.
2. The verification paragraph is too long; merge the two live-result sentences and the unit and `main` sentences. Accepted. One sentence replaces the two live-result ones: "With the patched packages, each call reached the RemoteVM dom0 resolved: the file copies, the redirected calls and a call by UUID." The subject comes first and the list after the colon; the merged form you proposed had a long list as subject, and the checker flagged it (S2). The `main` part is its own paragraph, as Gemini asks: "On `main` (4.4) I ran only container tests: the unit tests pass in a Fedora 41 container, and lint is clean. Both new tests fail without the parser change." The `release4.3` sentence and the link follow. That gives eight sentences in two paragraphs instead of nine in one. I kept "The other calls I tested gave the same results before and after." because it is the only visible regression result.
3. "misdelivery". Accepted: "Reinstalling the official packages brought the old results back."
4. "enough" has no complement, and "side" drifts from "system". Accepted, with the attacker as subject (D4.1): "On the calling system, the compromised qube needs only the stock `ask` rule for file copies." In the form you proposed, "it" would have pointed two sentences back.
5. The UUID sentence chains three propositions. Accepted: "The relay looks RemoteVMs up by name, and a request or a policy can give the target as `uuid:...`. So a call that names a RemoteVM by its UUID now works too."
6. "the requested target" is the code's term. Accepted, together with GPT point 1: "For every call to a RemoteVM, `AllowResolution.execute()` gives the transport RPC the target the caller asks for (`@default` when it names none), not the one the policy resolves." "Transport RPC" is the issue's own term ("the transport RPC receives `@default` as the target"). The transport string left the sentence, so it names two identifiers (W11).
7. "dom0 logged the RemoteVM picked in the prompt" is narrower than the log. Accepted: "For a file copy, dom0 logged the call as allowed to the RemoteVM picked in the prompt, but the file reached the RemoteVM the caller named." Source: the policy daemon line `qubes.Filecopy+: rvtest-work -> rvtest-vault-remote: allowed to rvtest-drop-remote` in `logs/live/1-official/G1-filecopy-named-remotevm.txt`.
8. The comment "(same five rules as the rerun kit)" in fold 1. Accepted in your second form. The published files stay as they are: the tracker is read-only for this lane, and the folds show the published files unchanged (all 27 folded files have the sha256 of the files at tracker commit `d0b48fd4`). The fold note now says: "The comment "same five rules as the rerun kit" in both files counts the five rules that `kit/repro-setup.sh` writes." I checked that `kit/repro-setup.sh` writes exactly five rules (three for the calling qube, two for "the other system") and that all five are in both policies. On D6 row 8: "rerun kit" is the published reproducer in `kit/` and the proof page's section "Rerun it", not one of our internal tools, and the note now says which file it means.
9. Add the rendered `+uuidredir` line to the note. Partly accepted. The note now names the rule, "one more rule, for the same redirect by UUID (`+uuidredir`)", so a reader finds it in `kit/policy.in` without comparing the two blocks. I didn't paste a rendered line, because no published file has it with the `rvtest` names. The UUID it would carry is in the folded `uuid-target.txt` logs (`allowed to uuid:2d0db064-...`).

CHOICE (keep "finding of the redirect case by Gemini 4 Carbon"): agreed, kept.

## GPT 6.3 Astra (verdict: ready after the non-blocking changes)

1. Say that the requested target is `@default` when none was named, and drop the transport string. Accepted (Opus point 6).
2. Put the observation first instead of the fragment "Shown on Qubes OS 4.3.2 with the official packages:". Accepted in substance. The fragment is gone. The grounds now say "I reproduced this with the official packages on Qubes OS 4.3.2. For a file copy, dom0 logged the call as allowed to the RemoteVM picked in the prompt, but the file reached the RemoteVM the caller named." Your one-sentence form lost the word that says the effect was shown, so the checker failed the grounds ("missing: what was shown"). The two sentences keep that slot as a full clause; joined by a colon they were 36 words, and the checker warned S6.
3. Merge the two live-result sentences. Accepted (Opus point 2).
4. "The fix doesn't cherry-pick cleanly onto `release4.3`. The [test record] includes the tested backport, logs and reproducer." Rejected. With the change as subject the checker warns T6 (the text as its own subject); it did on the first draft ("The commit doesn't cherry-pick cleanly"). The kept sentence states the same decision with the branch as subject: "`release4.3` needs its own form of the patch, because the changed line sits in different code there." The next sentence says the record has that patch.
5. Keep the qualified attribution and record the S6 warning as intentional. Agreed; the answer to the warning is in the lane notes.

CHOICE: agreed with the whole of it (option B, the symptom first, the `[...]` mark), and kept.

## Gemini 4 Neon (verdict: ready)

1. Split the UUID sentence. Accepted (Opus point 5).
2. State the `main` scope and its overall result before the result of the two new tests, maybe in a separate paragraph. Accepted: the last paragraph opens with the `main` sentence, then the new tests.
3. Past tense "the one dom0 chose" in a present-tense precondition. Accepted: "the one dom0 chooses".
4. Keep the model line, or merge verification and patch into one step to clear the checker warning. Kept as separate steps. The template in D2.1 names each step, and the model-line sources map each step to its record. The line changes for other reasons, which MODEL-LINE below records.

CHOICE: agreed, kept.

## MODEL-LINE

The line changes in two places, both from the records.

- `text by Claude Fable 5.2 and Claude Opus 5.5`: Fable 5.2 wrote rounds 1 to 3, and Opus 5.5 wrote the revision judged in round 4.
- `review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5`: the critics of the code council (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) and of this text. With Opus 5.5 as the author of round 4, council.py starts GPT 6.3 Astra, Gemini 4 Neon and Claude Fable 5.2, and runs Gemini 4 Carbon when one of them fails. Fable 5.2 gave no reply to a probe on aws2 between 10:33 and 10:40 UTC (deadline 420 s, exit 124), and the writer gate found it down at 10:14 UTC, so the line names Gemini 4 Carbon. After the round, `notes/make_sources.py` compares the review list with the critics that actually answered (the rows marked ok in each round's SUMMARY.md, with the model that answered) and stops on any difference.
- The S6 warning on the line is answered as before: the line is the required trailer, and "finding of the redirect case by" keeps marmarek's report out of the model's credit.

## Checker

`style-check --kind pr-body` on the round 4 body: 0 failures, 1 warning (S6 on the model line, answered above), 436 visible words. Before the last two edits it failed "security-grounds: missing: what was shown" (GPT point 2) and warned S6 on the joined grounds sentence; both are fixed. `render_md.py --check`: no error; the warnings are "code block has no language" on the log blocks, which are plain logs, as in the published `traces.md`.
